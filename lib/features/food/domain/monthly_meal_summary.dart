import 'food_models.dart';

class MonthlyMealSummary {
  MonthlyMealSummary(Iterable<PlannedMeal> confirmed, DateTime month) {
    final planned = confirmed.where(
      (meal) => meal.day.year == month.year && meal.day.month == month.month,
    );
    plannedCount = planned.length;
    plannedEntries = Set.unmodifiable(planned.map((meal) => meal.entryId));
    plannedMeals = List.unmodifiable(planned);
    final cooked = planned.where((meal) => meal.cookedAt != null);
    cookedCount = cooked.length;
    final counts = <String, int>{};
    for (final meal in cooked) {
      counts.update(meal.entryId, (count) => count + 1, ifAbsent: () => 1);
    }
    cookedByEntry = Map.unmodifiable(counts);
  }

  late final int plannedCount;
  late final Set<String> plannedEntries;
  late final List<PlannedMeal> plannedMeals;
  late final int cookedCount;
  late final Map<String, int> cookedByEntry;

  List<String> favoritePlannedNames(
    Set<String> favoriteIds,
    Map<String, FoodEntry> confirmedEntries,
  ) => [
    for (final id in plannedEntries)
      if (favoriteIds.contains(id))
        if (confirmedEntries[id] case final entry?) entry.name,
  ]..sort();

  List<MapEntry<String, int>> namedCookingFrequency(
    Map<String, FoodEntry> entries,
  ) =>
      [
        for (final row in cookedByEntry.entries)
          if (entries[row.key] case final entry?)
            MapEntry(entry.name, row.value),
      ]..sort((a, b) {
        final count = b.value.compareTo(a.value);
        return count != 0 ? count : a.key.compareTo(b.key);
      });
}
