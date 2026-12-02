import '../../../l10n/app_localizations.dart';
import '../domain/food_models.dart';

List<FoodEntry> starterRecipes(AppLocalizations l) => [
  FoodEntry(
    id: 'starter-rice',
    kind: FoodKind.recipe,
    name: l.foodStarterRice,
    ingredients: [
      FoodIngredient(l.foodRice, 16000, IngredientUnit.g),
      FoodIngredient(l.foodWater, 30000, IngredientUnit.ml),
      FoodIngredient(l.foodOil, 1500, IngredientUnit.ml),
      FoodIngredient(l.foodLemon, 100, IngredientUnit.unit),
      FoodIngredient(l.foodParsley, 1000, IngredientUnit.g),
    ],
    steps: l.foodStarterRiceSteps,
    servings: 2,
    prepMinutes: 5,
    cookMinutes: 20,
  ),
  FoodEntry(
    id: 'starter-pasta',
    kind: FoodKind.recipe,
    name: l.foodStarterPasta,
    ingredients: [
      FoodIngredient(l.foodPasta, 18000, IngredientUnit.g),
      FoodIngredient(l.foodTomato, 30000, IngredientUnit.g),
      FoodIngredient(l.foodChickpeas, 16000, IngredientUnit.g),
      FoodIngredient(l.foodOil, 1500, IngredientUnit.ml),
    ],
    steps: l.foodStarterPastaSteps,
    servings: 2,
    prepMinutes: 10,
    cookMinutes: 15,
  ),
  FoodEntry(
    id: 'starter-yogurt',
    kind: FoodKind.recipe,
    name: l.foodStarterYogurt,
    ingredients: [
      FoodIngredient(l.foodYogurt, 25000, IngredientUnit.g),
      FoodIngredient(l.foodCucumber, 100, IngredientUnit.unit),
      FoodIngredient(l.foodMint, 500, IngredientUnit.g),
      FoodIngredient(l.foodLemon, 50, IngredientUnit.unit),
    ],
    steps: l.foodStarterYogurtSteps,
    servings: 2,
    prepMinutes: 8,
    cookMinutes: 0,
  ),
];

String foodUnitLabel(AppLocalizations l, IngredientUnit unit) => switch (unit) {
  IngredientUnit.unit => l.foodUnitPiece,
  IngredientUnit.g => l.foodUnitGram,
  IngredientUnit.kg => l.foodUnitKilo,
  IngredientUnit.ml => l.foodUnitMilliliter,
  IngredientUnit.l => l.foodUnitLiter,
};
