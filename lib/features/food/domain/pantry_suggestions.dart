import '../../inventory/domain/inventory_records.dart';
import 'food_models.dart';

String _key(String name) =>
    name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

/// Only propose a saved recipe when every quantified ingredient has an
/// unambiguous name and unit match backed by enough synced, unexpired stock.
List<FoodEntry> pantrySuggestions(
  Iterable<FoodEntry> entries,
  InventorySnapshot inventory,
  String today,
) {
  if (!inventory.initialSyncComplete) return const [];
  final byName = <String, List<InventoryItem>>{};
  for (final item in inventory.items) {
    byName.putIfAbsent(_key(item.name), () => []).add(item);
  }
  final totals = <String, BigInt>{};
  for (final batch in inventory.batches) {
    if (batch.quantity <= 0 || (batch.expiry?.compareTo(today) ?? 0) < 0) {
      continue;
    }
    totals.update(
      batch.item,
      (q) => q + BigInt.from(batch.quantity),
      ifAbsent: () => BigInt.from(batch.quantity),
    );
  }
  bool covered(FoodIngredient ingredient) {
    final items = byName[_key(ingredient.name)];
    if (items == null || items.length != 1 || ingredient.amount <= 0) {
      return false;
    }
    final item = items.single;
    final stockUnit = switch (item.unit) {
      'piece' => IngredientUnit.unit,
      'g' => IngredientUnit.g,
      'kg' => IngredientUnit.kg,
      'ml' => IngredientUnit.ml,
      'l' => IngredientUnit.l,
      _ => null,
    };
    if (stockUnit == null || stockUnit.base != ingredient.unit.base) {
      return false;
    }
    return (totals[item.id] ?? BigInt.zero) * BigInt.from(stockUnit.factor) >=
        BigInt.from(ingredient.amount) * BigInt.from(10);
  }

  return [
    for (final entry in entries)
      if (entry.kind == FoodKind.recipe &&
          entry.ingredients.isNotEmpty &&
          combineMealIngredients([entry]).every(covered))
        entry,
  ];
}
