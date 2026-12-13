import '../../inventory/domain/inventory_records.dart';
import 'food_models.dart';

typedef RecipeNeed = ({
  String name,
  IngredientUnit unit,
  BigInt requiredMilli,
  BigInt? availableMilli,
});

String _key(String name) =>
    name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

/// Use only recorded, nonexpired quantities. Ambiguity or incomplete stock
/// leaves availability unknown; it is not interpreted as missing stock.
List<RecipeNeed> recipeNeeds(
  FoodEntry recipe,
  InventorySnapshot inventory,
  String day,
) {
  return combinedRecipeNeeds([recipe], inventory, day);
}

/// Pool the required quantities first, so the same stock is used only once.
List<RecipeNeed> combinedRecipeNeeds(
  Iterable<FoodEntry> recipes,
  InventorySnapshot inventory,
  String usableThrough,
) {
  final byName = <String, List<InventoryItem>>{};
  for (final item in inventory.items) {
    byName.putIfAbsent(_key(item.name), () => []).add(item);
  }
  return [
    for (final ingredient in combineMealIngredients(recipes))
      (
        name: ingredient.name,
        unit: ingredient.unit,
        requiredMilli: BigInt.from(ingredient.amount) * BigInt.from(10),
        availableMilli: !inventory.initialSyncComplete
            ? null
            : _available(
                byName[_key(ingredient.name)] ?? const [],
                inventory,
                ingredient.unit,
                usableThrough,
              ),
      ),
  ];
}

BigInt? _available(
  List<InventoryItem> items,
  InventorySnapshot inventory,
  IngredientUnit unit,
  String day,
) {
  if (items.isEmpty) return BigInt.zero;
  if (items.length != 1) return null;
  final item = items.single;
  final converted = switch (item.unit) {
    'g' => IngredientUnit.g,
    'kg' => IngredientUnit.kg,
    'ml' => IngredientUnit.ml,
    'l' => IngredientUnit.l,
    'piece' => IngredientUnit.unit,
    _ => null,
  };
  if (converted?.base != unit) return null;
  var known = BigInt.zero;
  var unknown = false;
  for (final batch in inventory.batches) {
    if (batch.item != item.id || batch.quantity <= 0) continue;
    final expires = batch.expiry;
    if (expires == null) {
      unknown = true;
      continue;
    }
    if (expires.compareTo(day) < 0) continue;
    known += BigInt.from(batch.quantity) * BigInt.from(converted!.factor);
  }
  // An undated batch cannot be assumed usable or counted as definitively absent.
  return unknown ? null : known;
}

BigInt? missingMilli(RecipeNeed need) {
  final have = need.availableMilli;
  if (have == null) return null;
  final short = need.requiredMilli - have;
  return short > BigInt.zero ? short : BigInt.zero;
}

/// This deliberately prorates one confirmed historical receipt line. It does
/// not round the per-unit price first or assert the store sells a partial pack.
int? proratedMissingCost(
  BigInt missing,
  IngredientUnit base,
  Map<String, dynamic> line,
) {
  if (missing < BigInt.zero) return null;
  final rawPaid = line['paid_minor'];
  final paid = rawPaid is int
      ? BigInt.from(rawPaid)
      : BigInt.tryParse(rawPaid?.toString() ?? '');
  final count = parseThousandths(line['quantity']?.toString() ?? '');
  final pack = parseThousandths(line['package_size']?.toString() ?? '');
  final unit = switch (line['package_unit']) {
    'g' => IngredientUnit.g,
    'kg' => IngredientUnit.kg,
    'ml' => IngredientUnit.ml,
    'l' => IngredientUnit.l,
    'piece' => IngredientUnit.unit,
    _ => null,
  };
  if (paid == null ||
      paid.isNegative ||
      count == null ||
      count <= 0 ||
      pack == null ||
      pack <= 0 ||
      unit == null ||
      unit.base != base) {
    return null;
  }
  final denominator =
      BigInt.from(count) * BigInt.from(pack) * BigInt.from(unit.factor);
  final result =
      (paid * missing * BigInt.from(1000) + denominator ~/ BigInt.two) ~/
      denominator;
  return result.isValidInt ? result.toInt() : null;
}
