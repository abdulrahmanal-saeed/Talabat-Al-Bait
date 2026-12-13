import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/food/domain/food_models.dart';
import 'package:talabatalbeit/features/food/domain/meal_estimate.dart';
import 'package:talabatalbeit/features/inventory/domain/inventory_records.dart';

void main() {
  const meal = FoodEntry(
    id: 'rice',
    name: 'Rice bowl',
    kind: FoodKind.recipe,
    ingredients: [
      FoodIngredient('Rice', 50, IngredientUnit.kg),
      FoodIngredient('rice', 1000, IngredientUnit.g),
    ],
  );
  const item = InventoryItem('rice-item', 'Rice', 'kg');
  test('uses exact compatible stock and excludes dated-expired batches', () {
    final row = recipeNeeds(
      meal,
      const InventorySnapshot(
        [item],
        [
          InventoryBatch('good', 'rice-item', 200, '2026-12-14', 1),
          InventoryBatch('expired', 'rice-item', 900, '2026-12-13', 1),
        ],
        [],
        initialSyncComplete: true,
      ),
      '2026-12-14',
    ).single;
    expect(row.requiredMilli, BigInt.from(510000));
    expect(row.availableMilli, BigInt.from(200000));
    expect(missingMilli(row), BigInt.from(310000));
  });
  test(
    'does not infer shortage from undated, ambiguous or incomplete stock',
    () {
      expect(
        recipeNeeds(
          meal,
          const InventorySnapshot(
            [item],
            [InventoryBatch('unknown', 'rice-item', 200, null, 1)],
            [],
            initialSyncComplete: true,
          ),
          '2026-12-14',
        ).single.availableMilli,
        isNull,
      );
      expect(
        recipeNeeds(
          meal,
          const InventorySnapshot(
            [item, InventoryItem('another', 'rice', 'g')],
            [],
            [],
            initialSyncComplete: true,
          ),
          '2026-12-14',
        ).single.availableMilli,
        isNull,
      );
      expect(
        recipeNeeds(
          meal,
          const InventorySnapshot([], [], []),
          '2026-12-14',
        ).single.availableMilli,
        isNull,
      );
    },
  );
  test('prorates exact paid total without mixing dimensions', () {
    final receipt = {
      'paid_minor': 999,
      'quantity': '3.000',
      'package_size': '0.250',
      'package_unit': 'kg',
    };
    expect(
      proratedMissingCost(BigInt.from(310000), IngredientUnit.g, receipt),
      413,
    );
    expect(
      proratedMissingCost(BigInt.from(310000), IngredientUnit.ml, receipt),
      isNull,
    );
  });
}
