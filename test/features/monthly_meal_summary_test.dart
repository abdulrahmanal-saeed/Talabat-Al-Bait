import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/food/domain/food_models.dart';
import 'package:talabatalbeit/features/food/domain/monthly_meal_summary.dart';

void main() {
  test(
    'counts cooked confirmed occurrences by original entry and scheduled month',
    () {
      PlannedMeal occurrence(
        String id,
        String entry,
        int month, {
        bool cooked = true,
      }) => PlannedMeal(
        id: id,
        entryId: entry,
        day: DateTime.utc(2027, month, 4),
        slot: 'Lunch',
        cookedAt: cooked ? DateTime.utc(2027, 3, 1) : null,
      );
      final summary = MonthlyMealSummary([
        occurrence('1', 'rice', 1),
        occurrence('2', 'rice', 1),
        occurrence('3', 'tea', 1),
        occurrence('4', 'rice', 2),
        occurrence('5', 'not cooked', 1, cooked: false),
      ], DateTime(2027, 1));
      expect(summary.plannedCount, 4);
      expect(summary.cookedCount, 3);
      expect(summary.cookedByEntry, {'rice': 2, 'tea': 1});
      expect(
        summary.favoritePlannedNames(
          {'rice', 'other', 'unknown'},
          {
            'rice': const FoodEntry(
              id: 'rice',
              kind: FoodKind.recipe,
              name: 'Rice',
            ),
            'other': const FoodEntry(
              id: 'other',
              kind: FoodKind.idea,
              name: 'Outside the plan',
            ),
          },
        ),
        ['Rice'],
      );
      final rows = summary.namedCookingFrequency({
        'rice': const FoodEntry(
          id: 'rice',
          kind: FoodKind.recipe,
          name: 'Rice',
        ),
      });
      expect(rows.map((row) => (row.key, row.value)), [('Rice', 2)]);
    },
  );
}
