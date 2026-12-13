import '../../../core/money/money.dart';
import '../../../core/settings/digits.dart';
import 'food_models.dart';

String recipeShareText(
  FoodEntry entry,
  DigitStyle digits, {
  required String ingredientsTitle,
  required String stepsTitle,
  required String Function(IngredientUnit) unitLabel,
}) => [
  entry.name,
  if (entry.ingredients.isNotEmpty) ...[
    '',
    ingredientsTitle,
    for (final item in entry.ingredients)
      '${item.name} · ${formatDigits(Money.fromMinor(item.amount).toDecimalString(), digits)} ${unitLabel(item.unit)}',
  ],
  if (entry.steps case final String steps when steps.trim().isNotEmpty) ...[
    '',
    stepsTitle,
    steps,
  ],
].join('\n');
