import '../../../core/ids.dart';
import '../../market/data/market_models.dart';
import '../../market/data/market_repository.dart';
import '../domain/food_models.dart';

Future<void> saveMealShoppingList({
  required MarketRepository market,
  required String household,
  required String actor,
  required String name,
  required List<FoodIngredient> ingredients,
}) async {
  if (ingredients.isEmpty) return;
  final now = DateTime.now().toUtc();
  final list = ShoppingList(
    id: newId(),
    householdId: household,
    name: name,
    createdBy: actor,
    createdAt: now,
    updatedAt: now,
  );
  await market.reuseList(list, [
    for (final ingredient in ingredients)
      ShoppingItem(
        id: newId(),
        householdId: household,
        listId: list.id,
        name: ingredient.name,
        quantity: ingredient.amount / 100,
        unit: ingredient.unit == IngredientUnit.unit
            ? null
            : ingredient.unit.name,
        requestedBy: actor,
        createdAt: now,
        updatedAt: now,
      ),
  ]);
}
