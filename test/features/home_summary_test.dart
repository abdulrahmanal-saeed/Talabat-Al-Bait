import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/food/domain/food_models.dart';
import 'package:talabatalbeit/features/home/domain/home_summary.dart';
import 'package:talabatalbeit/features/inventory/domain/inventory_records.dart';
import 'package:talabatalbeit/features/tasks/task_repository.dart';

void main() {
  test('tasks: overdue and due today ignore completed and undated', () {
    final counts = taskCounts([
      const HouseholdTask('1', 'a', 1, false, dueOn: '2026-12-13'),
      const HouseholdTask('2', 'b', 1, false, dueOn: '2026-12-14'),
      const HouseholdTask('3', 'c', 1, true, dueOn: '2026-12-10'),
      const HouseholdTask('4', 'd', 1, false),
      const HouseholdTask('5', 'e', 1, false, dueOn: '2026-12-20'),
    ], '2026-12-14');
    expect(counts, (overdue: 1, dueToday: 1));
  });

  test(
    'stock: out, low, expiring soon and expired match the inventory page',
    () {
      const snapshot = InventorySnapshot(
        [
          InventoryItem('rice', 'Rice', 'kg', lowStockThreshold: 2000),
          InventoryItem('milk', 'Milk', 'l'),
          InventoryItem('eggs', 'Eggs', 'piece'),
          InventoryItem('oil', 'Oil', 'l'),
        ],
        [
          InventoryBatch('b1', 'rice', 1500, null, 1),
          InventoryBatch('b2', 'milk', 1000, '2026-12-16', 1),
          InventoryBatch('b3', 'eggs', 6000, '2026-12-01', 1),
          InventoryBatch('b4', 'oil', 5000, '2027-01-30', 1),
        ],
        [],
      );
      final counts = stockCounts(snapshot, '2026-12-14');
      expect(counts.low, 1); // rice
      expect(counts.out, 1); // eggs: only an expired batch
      expect(counts.expiringSoon, 1); // milk, 2 days left
      expect(counts.expired, 1); // eggs
    },
  );

  test('meals: only today, with breakfast before dinner', () {
    final snapshot = FoodSnapshot(
      entries: {
        'e1': const FoodEntry(id: 'e1', kind: FoodKind.idea, name: 'Koshari'),
      },
      meals: [
        PlannedMeal(
          id: 'm1',
          entryId: 'e1',
          day: DateTime.utc(2026, 12, 14),
          slot: 'dinner',
        ),
        PlannedMeal(
          id: 'm2',
          entryId: 'e1',
          day: DateTime.utc(2026, 12, 14),
          slot: 'breakfast',
          cookedAt: DateTime.utc(2026, 12, 14, 6),
        ),
        PlannedMeal(
          id: 'm3',
          entryId: 'e1',
          day: DateTime.utc(2026, 12, 15),
          slot: 'lunch',
        ),
      ],
    );
    final meals = mealsForDay(snapshot, '2026-12-14');
    expect(meals.map((m) => m.slot), ['breakfast', 'dinner']);
    expect(meals.first.cooked, isTrue);
  });
}
