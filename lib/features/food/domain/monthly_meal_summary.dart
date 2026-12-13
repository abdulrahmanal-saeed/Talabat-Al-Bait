import 'food_models.dart';

class MonthlyMealSummary {
  MonthlyMealSummary(Iterable<PlannedMeal> confirmed, DateTime month) {
    final planned = confirmed.where(
      (meal) => meal.day.year == month.year && meal.day.month == month.month,
    );
    plannedCount = planned.length;
    cookedCount = planned.where((meal) => meal.cookedAt != null).length;
  }

  late final int plannedCount;
  late final int cookedCount;
}
