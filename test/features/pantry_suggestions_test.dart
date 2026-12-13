import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/food/domain/food_models.dart';
import 'package:talabatalbeit/features/food/domain/pantry_suggestions.dart';
import 'package:talabatalbeit/features/inventory/domain/inventory_records.dart';

FoodEntry recipe(String id, List<FoodIngredient> ingredients) => FoodEntry(
  id: id,
  kind: FoodKind.recipe,
  name: id,
  ingredients: ingredients,
);

void main() {
  test(
    'combines ingredients, compatible units and nonexpired stock exactly',
    () {
      const stock = InventorySnapshot(
        [
          InventoryItem('rice', ' Basmati Rice ', 'kg'),
          InventoryItem('milk', 'حليب', 'l'),
          InventoryItem('eggs', 'Eggs', 'piece'),
        ],
        [
          InventoryBatch('1', 'rice', 100, '2027-02-02', 1),
          InventoryBatch('2', 'rice', 100, '2027-02-03', 1),
          InventoryBatch('3', 'rice', 100, '2027-02-01', 1),
          InventoryBatch('4', 'milk', 500, null, 1),
          InventoryBatch('5', 'eggs', 2000, null, 1),
        ],
        [],
        initialSyncComplete: true,
      );
      final recipes = [
        recipe('match', const [
          FoodIngredient('basmati   rice', 9500, IngredientUnit.g),
          FoodIngredient('BASMATI RICE', 10, IngredientUnit.kg),
          FoodIngredient('حليب', 50000, IngredientUnit.ml),
          FoodIngredient('eggs', 200, IngredientUnit.unit),
        ]),
        recipe('needs expired stock', const [
          FoodIngredient('Basmati Rice', 21, IngredientUnit.kg),
        ]),
        recipe('wrong dimension', const [
          FoodIngredient('حليب', 10, IngredientUnit.kg),
        ]),
        recipe('no exact name', const [
          FoodIngredient('Milk', 1, IngredientUnit.l),
        ]),
        recipe('no ingredients', const []),
      ];
      expect(
        pantrySuggestions(
          recipes,
          stock,
          '2027-02-02',
        ).map((entry) => entry.id),
        ['match'],
      );
      expect(pantrySuggestions(recipes, stock, '2027-02-03'), isEmpty);
    },
  );

  test('does not make suggestions for incomplete cache or ambiguous names', () {
    final entries = [
      recipe('test', const [FoodIngredient('Rice', 1, IngredientUnit.kg)]),
    ];
    expect(
      pantrySuggestions(
        entries,
        const InventorySnapshot([], [], []),
        '2027-02-02',
      ),
      isEmpty,
    );
    const ambiguous = InventorySnapshot(
      [InventoryItem('a', 'Rice', 'kg'), InventoryItem('b', ' rice ', 'kg')],
      [InventoryBatch('batch', 'a', 1000, null, 1)],
      [],
      initialSyncComplete: true,
    );
    expect(pantrySuggestions(entries, ambiguous, '2027-02-02'), isEmpty);
  });
}
