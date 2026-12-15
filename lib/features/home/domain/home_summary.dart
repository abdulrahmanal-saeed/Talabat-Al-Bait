import '../../food/domain/food_models.dart';
import '../../inventory/domain/inventory_records.dart';
import '../../market/data/market_models.dart';
import '../../tasks/task_repository.dart';

/// Pure calculations behind the Home dashboard. Everything here reads data
/// already on the device and never invents numbers. Dates are household-local
/// `YYYY-MM-DD` strings so they compare lexicographically.
typedef TaskCounts = ({int overdue, int dueToday});

TaskCounts taskCounts(Iterable<HouseholdTask> tasks, String today) {
  var overdue = 0;
  var dueToday = 0;
  for (final task in tasks) {
    final due = task.dueOn;
    if (task.completed || due == null) continue;
    final order = due.compareTo(today);
    if (order < 0) {
      overdue++;
    } else if (order == 0) {
      dueToday++;
    }
  }
  return (overdue: overdue, dueToday: dueToday);
}

typedef StockCounts = ({int out, int low, int expiringSoon, int expired});

/// Mirrors the inventory screen: expired batches do not count as stock.
StockCounts stockCounts(
  InventorySnapshot snapshot,
  String today, {
  int soonDays = 3,
}) {
  final limit = inventoryDate(
    DateTime.parse('${today}T00:00:00Z').add(Duration(days: soonDays)),
  );
  var out = 0;
  var low = 0;
  final soon = <String>{};
  final expired = <String>{};
  for (final item in snapshot.items) {
    var usable = 0;
    for (final batch in snapshot.batches) {
      if (batch.item != item.id || batch.quantity <= 0) continue;
      final expiry = batch.expiry;
      if (expiry != null && expiry.compareTo(today) < 0) {
        expired.add(item.id);
        continue;
      }
      usable += batch.quantity;
      if (expiry != null && expiry.compareTo(limit) <= 0) soon.add(item.id);
    }
    final threshold = item.lowStockThreshold;
    if (usable == 0) {
      out++;
    } else if (threshold != null && usable <= threshold) {
      low++;
    }
  }
  return (
    out: out,
    low: low,
    expiringSoon: soon.length,
    expired: expired.length,
  );
}

typedef TodayMeal = ({String slot, String name, bool cooked});

const _slotOrder = ['breakfast', 'lunch', 'dinner'];

List<TodayMeal> mealsForDay(FoodSnapshot snapshot, String today) {
  final meals = [
    for (final meal in snapshot.meals)
      if (inventoryDate(meal.day) == today &&
          snapshot.entries[meal.entryId] != null)
        (
          slot: meal.slot,
          name: snapshot.entries[meal.entryId]!.name,
          cooked: meal.cookedAt != null,
        ),
  ];
  int rank(String slot) {
    final index = _slotOrder.indexOf(slot);
    return index < 0 ? _slotOrder.length : index;
  }

  meals.sort((a, b) => rank(a.slot).compareTo(rank(b.slot)));
  return meals;
}

typedef ShoppingCounts = ({int pending, int urgent});

ShoppingCounts shoppingCounts(Iterable<ShoppingItem> items) {
  var pending = 0;
  var urgent = 0;
  for (final item in items) {
    if (item.status != ShoppingItemStatus.pending) continue;
    pending++;
    if (item.priority == ShoppingPriority.urgent) urgent++;
  }
  return (pending: pending, urgent: urgent);
}
