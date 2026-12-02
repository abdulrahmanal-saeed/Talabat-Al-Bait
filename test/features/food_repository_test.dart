import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/core/errors/app_failure.dart';
import 'package:talabatalbeit/features/food/data/food_api.dart';
import 'package:talabatalbeit/features/food/data/food_repository.dart';
import 'package:talabatalbeit/features/food/data/meal_shopping_list.dart';
import 'package:talabatalbeit/features/food/domain/food_models.dart';
import 'package:talabatalbeit/features/market/data/market_api.dart';
import 'package:talabatalbeit/features/market/data/market_models.dart';
import 'package:talabatalbeit/features/market/data/market_repository.dart';

class _FoodServer implements FoodApi {
  final applied = <String>{};
  final feed = <FoodChange>[];
  final requests = <String>[];
  bool offline = false;
  bool loseAck = false;
  bool invalidPage = false;
  bool reject = false;

  @override
  Future<void> apply(
    String household,
    String operation,
    String action,
    FoodJson data,
  ) async {
    if (offline) throw const NetworkFailure();
    requests.add(operation);
    if (reject) throw const BackendFailure('invalid_food');
    if (!applied.add(operation)) return;
    final id = data['id'] as String;
    final change = switch (action) {
      'entry.create' => FoodChange(feed.length + 1, 'entry', id, data),
      'meal.schedule' => FoodChange(feed.length + 1, 'meal', id, data),
      _ => throw StateError('Unexpected action: $action'),
    };
    feed.add(change);
    if (loseAck) {
      loseAck = false;
      throw const NetworkFailure();
    }
  }

  @override
  Future<List<FoodChange>> changes(String household, int after) async {
    if (offline) throw const NetworkFailure();
    final page = feed.where((change) => change.cursor > after).take(1).toList();
    return invalidPage && page.isNotEmpty ? [page.single, page.single] : page;
  }
}

class _ShoppingServer implements MarketApi {
  final lists = <ShoppingList>[];
  final items = <ShoppingItem>[];

  @override
  Future<String> createList(ShoppingList list) async {
    lists.add(list);
    return list.id;
  }

  @override
  Future<void> insertItem(ShoppingItem item) async {
    items.add(item);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _idea = FoodEntry(id: 'rice', kind: FoodKind.idea, name: 'Rice bowl');
const _recipe = FoodEntry(
  id: 'salad',
  kind: FoodKind.recipe,
  name: 'Rice salad',
  servings: 2,
  ingredients: [
    FoodIngredient('Rice', 25000, IngredientUnit.g),
    FoodIngredient('Lemon', 100, IngredientUnit.unit),
  ],
);

void main() {
  test('supports Arabic quantities and separates mass, volume and count', () {
    expect(parseIngredientAmount('١٫٢٥'), 125);
    expect(parseIngredientAmount('0,05'), 5);
    for (final invalid in ['0', '-1', '1.001', '10000', '1e3']) {
      expect(parseIngredientAmount(invalid), isNull);
    }
    final ingredients = combineMealIngredients([
      _recipe,
      const FoodEntry(
        id: 'second',
        kind: FoodKind.recipe,
        name: 'Other meal',
        ingredients: [
          FoodIngredient(' rice ', 50, IngredientUnit.kg),
          FoodIngredient('Lemon', 25, IngredientUnit.l),
          FoodIngredient('Lemon', 35000, IngredientUnit.ml),
        ],
      ),
    ]);
    expect(ingredients.map((ingredient) => ingredient.toJson()), [
      {'name': 'Rice', 'amount': 75000, 'unit': 'g'},
      {'name': 'Lemon', 'amount': 100, 'unit': 'unit'},
      {'name': 'Lemon', 'amount': 60000, 'unit': 'ml'},
    ]);
  });

  test('offline recipe and plan survive restart and lost ack and reach a second household device', () async {
    final server = _FoodServer()..offline = true;
    final dir = await Directory.systemTemp.createTemp('food_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/food.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    var repo = FoodRepository(db, server, 'household', 'owner');
    await repo.save(_recipe);
    await repo.schedule(_recipe.id, DateTime.utc(2026, 12, 3), 'late dinner');
    expect(await repo.sync(), isFalse);
    final optimistic = await repo.watch().first;
    expect(optimistic.entries.keys.single, _recipe.id);
    expect(optimistic.pending, 2);
    final queued = await db.select(db.outbox).get();
    repo.dispose();
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    repo = FoodRepository(db, server, 'household', 'owner');
    final restarted = await repo.watch().first;
    expect(restarted.meals.single.slot, 'late dinner');
    expect(restarted.entries[_recipe.id]?.ingredients.first.amount, 25000);
    server
      ..offline = false
      ..loseAck = true;
    expect(await repo.sync(), isFalse);
    expect(await repo.sync(), isTrue);
    expect(server.requests.take(2), [queued.first.opId, queued.first.opId]);
    expect(server.applied.length, 2);
    expect((await repo.watch().first).pending, 0);

    final otherDb = AppDatabase(NativeDatabase.memory());
    addTearDown(otherDb.close);
    final other = FoodRepository(otherDb, server, 'household', 'member');
    expect(await other.sync(), isTrue);
    final shared = await other.watch().first;
    expect(shared.entries[_recipe.id]?.name, _recipe.name);
    expect(
      shared.week(foodWeekStart(DateTime.utc(2026, 12, 4))).single.day,
      DateTime.utc(2026, 12, 3),
    );
    expect((await otherDb.select(otherDb.syncCursors).getSingle()).cursor, '2');
  });

  test(
    'a rejected write waits for explicit retry and is retained locally',
    () async {
      final server = _FoodServer()..reject = true;
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = FoodRepository(db, server, 'household', 'owner');
      await repo.save(_idea);
      expect(await repo.sync(), isFalse);
      expect((await repo.watch().first).syncFailed, isTrue);
      server.reject = false;
      expect(await repo.sync(), isFalse);
      expect(server.requests, hasLength(1));
      expect(await repo.sync(retryFailed: true), isTrue);
      expect(server.requests.toSet(), hasLength(1));
      expect((await repo.watch().first).pending, 0);
    },
  );

  test('an interrupted change page neither persists records nor advances the cursor', () async {
    final server = _FoodServer()..invalidPage = true;
    await server.apply('household', 'fixture', 'entry.create', _idea.toJson());
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = FoodRepository(db, server, 'household', 'owner');
    expect(await repo.sync(), isFalse);
    expect((await repo.watch().first).entries, isEmpty);
    expect(await db.select(db.syncCursors).get(), isEmpty);
    server.invalidPage = false;
    expect(await repo.sync(), isTrue);
    expect((await repo.watch().first).entries[_idea.id]?.name, _idea.name);
  });

  test('the weekly plan saves one Market row per compatible ingredient without flushing Food jobs', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final food = FoodRepository(
      db,
      _FoodServer()..offline = true,
      'household',
      'owner',
    );
    await food.save(_recipe);
    final shopping = _ShoppingServer();
    final market = MarketRepository(db, shopping);
    await saveMealShoppingList(
      market: market,
      household: 'household',
      actor: 'owner',
      name: 'Meal shopping',
      ingredients: combineMealIngredients([_recipe, _recipe]),
    );
    final list = await market.watchLists('household').first;
    expect(list.single.name, 'Meal shopping');
    final items = await market.watchItems(list.single.id).first;
    expect(items.map((item) => (item.name, item.quantity)).toSet(), {
      ('Rice', 500.0),
      ('Lemon', 2.0),
    });
    expect(shopping.lists, hasLength(1));
    expect(shopping.items, hasLength(2));
    expect((await db.select(db.outbox).getSingle()).entity, 'food');
    expect(await market.pendingOpsCount(), 0);
  });
}
