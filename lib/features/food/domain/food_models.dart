import 'dart:convert';

typedef FoodJson = Map<String, dynamic>;

enum FoodKind { idea, recipe }

enum IngredientUnit {
  unit(1),
  g(1),
  kg(1000),
  ml(1),
  l(1000);

  const IngredientUnit(this.factor);
  final int factor;

  IngredientUnit get base => switch (this) {
    kg => g,
    l => ml,
    _ => this,
  };
}

class FoodIngredient {
  const FoodIngredient(this.name, this.amount, this.unit);

  factory FoodIngredient.fromJson(FoodJson json) => FoodIngredient(
    json['name'] as String,
    json['amount'] as int,
    IngredientUnit.values.byName(json['unit'] as String),
  );

  final String name;

  /// Quantity in hundredths of the selected unit.
  final int amount;
  final IngredientUnit unit;

  FoodJson toJson() => {'name': name, 'amount': amount, 'unit': unit.name};
}

class FoodEntry {
  const FoodEntry({
    required this.id,
    required this.kind,
    required this.name,
    this.category,
    this.notes,
    this.ingredients = const [],
    this.steps,
    this.servings,
    this.prepMinutes,
    this.cookMinutes,
  });

  factory FoodEntry.fromJson(FoodJson json) => FoodEntry(
    id: json['id'] as String,
    kind: FoodKind.values.byName(json['kind'] as String),
    name: json['name'] as String,
    category: json['category'] as String?,
    notes: json['notes'] as String?,
    ingredients: [
      for (final ingredient in json['ingredients'] as List<dynamic>)
        FoodIngredient.fromJson(ingredient as FoodJson),
    ],
    steps: json['steps'] as String?,
    servings: json['servings'] as int?,
    prepMinutes: json['prep_minutes'] as int?,
    cookMinutes: json['cook_minutes'] as int?,
  );

  final String id;
  final FoodKind kind;
  final String name;
  final String? category;
  final String? notes;
  final List<FoodIngredient> ingredients;
  final String? steps;
  final int? servings;
  final int? prepMinutes;
  final int? cookMinutes;

  FoodJson toJson() => {
    'id': id,
    'kind': kind.name,
    'name': name,
    'category': category,
    'notes': notes,
    'ingredients': ingredients.map((i) => i.toJson()).toList(),
    'steps': steps,
    'servings': servings,
    'prep_minutes': prepMinutes,
    'cook_minutes': cookMinutes,
  };

  FoodJson patchSince(FoodEntry previous) {
    final before = previous.toJson();
    return {
      'id': id,
      for (final field in toJson().entries)
        if (field.key != 'kind' &&
            jsonEncode(before[field.key]) != jsonEncode(field.value))
          field.key: field.value,
    };
  }
}

class FoodPreference {
  const FoodPreference(this.entryId, this.userId, this.favorite, this.voted);

  factory FoodPreference.fromJson(FoodJson json) => FoodPreference(
    json['entry_id'] as String,
    json['user_id'] as String,
    json['favorite'] as bool,
    json['voted'] as bool,
  );

  final String entryId;
  final String userId;
  final bool favorite;
  final bool voted;
}

class PlannedMeal {
  const PlannedMeal({
    required this.id,
    required this.entryId,
    required this.day,
    required this.slot,
    this.cookedAt,
  });

  factory PlannedMeal.fromJson(FoodJson json) => PlannedMeal(
    id: json['id'] as String,
    entryId: json['entry_id'] as String,
    day: DateTime.parse('${json['meal_day']}T00:00:00Z'),
    slot: json['slot'] as String,
    cookedAt: switch (json['cooked_at']) {
      final String timestamp => DateTime.parse(timestamp),
      _ => null,
    },
  );

  final String id;
  final String entryId;
  final DateTime day;
  final String slot;
  final DateTime? cookedAt;
}

class FoodSnapshot {
  const FoodSnapshot({
    this.entries = const {},
    this.preferences = const [],
    this.meals = const [],
    this.pending = 0,
    this.syncFailed = false,
    this.rejectedOperation,
  });

  final Map<String, FoodEntry> entries;
  final List<FoodPreference> preferences;
  final List<PlannedMeal> meals;
  final int pending;
  final bool syncFailed;
  final String? rejectedOperation;

  bool favorite(String entryId, String actor) => preferences.any(
    (p) => p.entryId == entryId && p.userId == actor && p.favorite,
  );

  bool voted(String entryId, String actor) => preferences.any(
    (p) => p.entryId == entryId && p.userId == actor && p.voted,
  );

  int votes(String entryId) =>
      preferences.where((p) => p.entryId == entryId && p.voted).length;

  List<PlannedMeal> week(DateTime monday) => meals
      .where(
        (m) =>
            !m.day.isBefore(monday) &&
            m.day.isBefore(monday.add(const Duration(days: 7))),
      )
      .toList();
}

DateTime foodWeekStart(DateTime date) {
  final day = DateTime.utc(date.year, date.month, date.day);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

String foodCalendarDate(DateTime day) => day.toIso8601String().substring(0, 10);

String normalizeFoodNumber(String text) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  return text.trim().split('').map((character) {
    final digit = arabic.indexOf(character);
    if (digit >= 0) return '$digit';
    return character == '٫' || character == ',' ? '.' : character;
  }).join();
}

int? parseIngredientAmount(String text) {
  final clean = normalizeFoodNumber(text);
  if (!RegExp(r'^[0-9]{1,4}(\.[0-9]{1,2})?$').hasMatch(clean)) return null;
  final parts = clean.split('.');
  final decimals = parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0'));
  final scaled = int.parse(parts[0]) * 100 + decimals;
  return scaled > 0 ? scaled : null;
}

/// Combine compatible units without floating-point conversions.
List<FoodIngredient> combineMealIngredients(Iterable<FoodEntry> entries) {
  final totals = <(String, IngredientUnit), FoodIngredient>{};
  for (final entry in entries) {
    for (final ingredient in entry.ingredients) {
      final name = ingredient.name.trim().replaceAll(RegExp(r'\s+'), ' ');
      final unit = ingredient.unit.base;
      final key = (name.toLowerCase(), unit);
      final previous = totals[key];
      totals[key] = FoodIngredient(
        previous?.name ?? name,
        (previous?.amount ?? 0) + ingredient.amount * ingredient.unit.factor,
        unit,
      );
    }
  }
  return totals.values.toList();
}
