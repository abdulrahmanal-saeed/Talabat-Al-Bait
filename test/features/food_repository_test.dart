import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/core/errors/app_failure.dart';
import 'package:talabatalbeit/features/food/data/food_api.dart';
import 'package:talabatalbeit/features/food/data/food_repository.dart';
import 'package:talabatalbeit/features/food/data/meal_shopping_list.dart';
import 'package:talabatalbeit/features/food/domain/food_models.dart';
import 'package:talabatalbeit/features/food/domain/monthly_meal_summary.dart';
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
  String? rejectEntry;

  @override
  Future<void> apply(
    String household,
    String operation,
    String action,
    FoodJson data,
  ) async {
    if (offline) throw const NetworkFailure();
    requests.add(operation);
    if (reject || data['id'] == rejectEntry) {
      throw const BackendFailure('food_rejected_invalid');
    }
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
  test(
    'meal report reads confirmed records, not queued or other-household meals',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final api = _FoodServer();
      final repo = FoodRepository(db, api, 'home', 'actor');
      final other = FoodRepository(db, null, 'other', 'actor');
      await other.schedule('food', DateTime(2027, 1, 1), 'Lunch');
      await repo.schedule('food', DateTime(2027, 1, 2), 'Lunch');
      expect(await repo.watchConfirmedMeals().first, isEmpty);
      expect(await repo.sync(), isTrue);
      expect((await repo.watchConfirmedMeals().first).single.day.day, 2);
      api.feed.add(
        const FoodChange(2, 'meal', 'done', {
          'id': 'done',
          'entry_id': 'food',
          'meal_day': '2027-01-31',
          'slot': 'Dinner',
          'cooked_at': '2027-02-01T12:00:00Z',
        }),
      );
      api.feed.add(
        const FoodChange(3, 'meal', 'previous', {
          'id': 'previous',
          'entry_id': 'food',
          'meal_day': '2026-12-31',
          'slot': 'Dinner',
          'cooked_at': '2027-01-01T12:00:00Z',
        }),
      );
      expect(await repo.sync(), isTrue);
      final report = MonthlyMealSummary(
        await repo.watchConfirmedMeals().first,
        DateTime(2027, 1),
      );
      expect(report.plannedCount, 2);
      expect(report.cookedCount, 1);
    },
  );

  test(
    'monthly favorites use only confirmed flags for this member and household',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final api = _FoodServer();
      final repo = FoodRepository(db, api, 'home', 'actor');
      final otherHouse = FoodRepository(db, null, 'other', 'actor');
      api.feed.addAll(const [
        FoodChange(1, 'preference', 'rice:actor', {
          'entry_id': 'rice',
          'user_id': 'actor',
          'favorite': true,
          'voted': false,
        }),
        FoodChange(2, 'preference', 'bread:actor', {
          'entry_id': 'bread',
          'user_id': 'actor',
          'favorite': false,
          'voted': true,
        }),
        FoodChange(3, 'preference', 'fish:other', {
          'entry_id': 'fish',
          'user_id': 'other',
          'favorite': true,
          'voted': false,
        }),
      ]);
      expect(await repo.sync(), isTrue);
      expect(await repo.watchConfirmedFavoriteIds().first, {'rice'});
      expect(await otherHouse.watchConfirmedFavoriteIds().first, isEmpty);
      await repo.setFavorite('rice', false);
      expect(await repo.watchConfirmedFavoriteIds().first, {'rice'});
    },
  );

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

  test('discarding a rejected create removes its dependents and drains unrelated changes', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final server = _FoodServer()..rejectEntry = _idea.id;
    final repo = FoodRepository(db, server, 'household', 'owner');
    await repo.save(_idea);
    await repo.schedule(_idea.id, DateTime(2026, 12, 14), 'lunch');
    await repo.save(_recipe);
    expect(await repo.sync(), isFalse);
    final blocked = await repo.watch().first;
    final rejected = blocked.rejectedOperation!;
    expect(blocked.pending, 3);
    final otherActor = FoodRepository(db, server, 'household', 'other');
    await expectLater(
      otherActor.discardRejected(rejected),
      throwsA(isA<StorageFailure>()),
    );
    await repo.discardRejected(rejected);
    final remaining = await repo.watch().first;
    expect(remaining.entries.keys, [_recipe.id]);
    expect(remaining.meals, isEmpty);
    expect(remaining.pending, 1);
    expect(await repo.sync(), isTrue);
    expect(await repo.sync(), isTrue);
    expect(server.applied, hasLength(1));
    expect((await repo.watch().first).pending, 0);
  });

  test('discard is not allowed after an acknowledgement was lost', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final server = _FoodServer()..loseAck = true;
    final repo = FoodRepository(db, server, 'household', 'owner');
    await repo.save(_idea);
    final id = (await db.select(db.outbox).getSingle()).opId;
    expect(await repo.sync(), isFalse);
    expect((await repo.watch().first).rejectedOperation, isNull);
    await expectLater(repo.discardRejected(id), throwsA(isA<StorageFailure>()));
    expect(await repo.sync(), isTrue);
    expect(server.requests, [id, id]);
    expect(server.applied, hasLength(1));
  });

  test(
    'a rejected command becomes non-discardable when retry loses its ack',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final server = _FoodServer()..reject = true;
      final repo = FoodRepository(db, server, 'household', 'owner');
      await repo.save(_idea);
      expect(await repo.sync(), isFalse);
      final operation = (await repo.watch().first).rejectedOperation!;
      server
        ..reject = false
        ..loseAck = true;
      expect(await repo.sync(retryFailed: true), isFalse);
      expect((await repo.watch().first).rejectedOperation, isNull);
      await expectLater(
        repo.discardRejected(operation),
        throwsA(isA<StorageFailure>()),
      );
      expect(await repo.sync(), isTrue);
      expect(server.requests, [operation, operation, operation]);
      expect(server.applied, hasLength(1));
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
