import 'package:material_ui/material_ui.dart';

import '../../../core/ids.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/food_models.dart';
import 'food_starters.dart';

Future<FoodEntry?> showFoodEditor(
  BuildContext context,
  FoodKind kind, {
  FoodEntry? initial,
  bool copy = false,
}) => showModalBottomSheet<FoodEntry>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => _FoodEditor(kind: kind, initial: initial, copy: copy),
);

class _FoodEditor extends StatefulWidget {
  const _FoodEditor({
    required this.kind,
    required this.initial,
    required this.copy,
  });

  final FoodKind kind;
  final FoodEntry? initial;
  final bool copy;

  @override
  State<_FoodEditor> createState() => _FoodEditorState();
}

class _FoodEditorState extends State<_FoodEditor> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _category = TextEditingController(text: widget.initial?.category);
  late final _notes = TextEditingController(text: widget.initial?.notes);
  late final _steps = TextEditingController(text: widget.initial?.steps);
  late final _servings = TextEditingController(
    text: widget.initial?.servings?.toString(),
  );
  late final _prep = TextEditingController(
    text: widget.initial?.prepMinutes?.toString(),
  );
  late final _cook = TextEditingController(
    text: widget.initial?.cookMinutes?.toString(),
  );
  late final _ingredients = [...?widget.initial?.ingredients];
  String? _error;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _category,
      _notes,
      _steps,
      _servings,
      _prep,
      _cook,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _optional(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  void _save() {
    final l = AppLocalizations.of(context);
    final name = _optional(_name);
    if (name == null) {
      setState(
        () => _error = widget.kind == FoodKind.idea
            ? l.foodName
            : l.foodRecipeName,
      );
      return;
    }
    final numbers = [_servings, _prep, _cook]
        .map(
          (field) => _optional(field) == null
              ? null
              : int.tryParse(normalizeFoodNumber(field.text)) ?? -1,
        )
        .toList();
    final [servings, prep, cook] = numbers;
    if ((servings != null && (servings < 1 || servings > 100)) ||
        [
          prep,
          cook,
        ].any((value) => value != null && (value < 0 || value > 1440))) {
      setState(() => _error = l.foodBadNumbers);
      return;
    }
    Navigator.of(context).pop(
      FoodEntry(
        id: widget.copy ? newId() : widget.initial?.id ?? newId(),
        kind: widget.kind,
        name: name,
        category: _optional(_category),
        notes: _optional(_notes),
        ingredients: List.unmodifiable(_ingredients),
        steps: _optional(_steps),
        servings: servings,
        prepMinutes: prep,
        cookMinutes: cook,
      ),
    );
  }

  Future<void> _pickIngredient([int? index]) async {
    final ingredient = await showDialog<FoodIngredient>(
      context: context,
      builder: (context) => _IngredientDialog(
        initial: index == null ? null : _ingredients[index],
      ),
    );
    if (!mounted || ingredient == null) return;
    setState(() {
      if (index == null) {
        _ingredients.add(ingredient);
      } else {
        _ingredients[index] = ingredient;
      }
    });
  }

  Widget _field(
    TextEditingController controller,
    String label,
    int limit, {
    int lines = 1,
    bool numeric = false,
  }) => TextField(
    controller: controller,
    maxLength: limit,
    maxLines: lines,
    keyboardType: numeric ? TextInputType.number : null,
    decoration: InputDecoration(labelText: label, counterText: ''),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final recipe = widget.kind == FoodKind.recipe;
    final title = widget.initial != null && !widget.copy
        ? l.foodEdit
        : recipe
        ? l.foodNewRecipe
        : l.foodNewIdea;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                autofocus: !recipe && widget.initial == null,
                maxLength: 120,
                textInputAction: TextInputAction.done,
                onSubmitted: recipe ? null : (_) => _save(),
                decoration: InputDecoration(
                  labelText: recipe ? l.foodRecipeName : l.foodName,
                  counterText: '',
                ),
              ),
              ExpansionTile(
                initiallyExpanded: recipe,
                tilePadding: EdgeInsets.zero,
                title: Text(l.foodOptional),
                children: [
                  _field(_category, l.foodCategory, 60),
                  _field(_notes, l.marketNotes, 4000, lines: 2),
                  if (recipe) ...[
                    _field(_steps, l.foodSteps, 6000, lines: 3),
                    _field(_servings, l.foodServings, 3, numeric: true),
                    _field(_prep, l.foodPrepMinutes, 4, numeric: true),
                    _field(_cook, l.foodCookMinutes, 4, numeric: true),
                  ],
                  for (var i = 0; i < _ingredients.length; i++)
                    ListTile(
                      title: Text(_ingredients[i].name),
                      subtitle: Text(
                        '${_ingredients[i].amount / 100} ${foodUnitLabel(l, _ingredients[i].unit)}',
                      ),
                      onTap: () => _pickIngredient(i),
                      trailing: IconButton(
                        tooltip: l.foodRemoveIngredient,
                        icon: const Icon(Icons.close),
                        onPressed: () =>
                            setState(() => _ingredients.removeAt(i)),
                      ),
                    ),
                  if (_ingredients.length < 60)
                    TextButton.icon(
                      onPressed: _pickIngredient,
                      icon: const Icon(Icons.add),
                      label: Text(l.foodAddIngredient),
                    ),
                ],
              ),
              if (_error case final error?)
                Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              FilledButton(onPressed: _save, child: Text(l.marketSave)),
            ],
          ),
        ),
      ),
    );
  }
}

class _IngredientDialog extends StatefulWidget {
  const _IngredientDialog({this.initial});

  final FoodIngredient? initial;

  @override
  State<_IngredientDialog> createState() => _IngredientDialogState();
}

class _IngredientDialogState extends State<_IngredientDialog> {
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _amount = TextEditingController(
    text: (widget.initial == null ? 1 : widget.initial!.amount / 100)
        .toString(),
  );
  late var _unit = widget.initial?.unit ?? IngredientUnit.unit;
  bool _invalid = false;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    final amount = parseIngredientAmount(_amount.text);
    if (name.isEmpty || amount == null) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop(FoodIngredient(name, amount, _unit));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.foodAddIngredient),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: 120,
            decoration: InputDecoration(
              labelText: l.foodIngredientName,
              counterText: '',
            ),
          ),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: l.marketQuantity),
          ),
          DropdownButtonFormField<IngredientUnit>(
            initialValue: _unit,
            decoration: InputDecoration(labelText: l.foodUnit),
            items: [
              for (final unit in IngredientUnit.values)
                DropdownMenuItem(
                  value: unit,
                  child: Text(foodUnitLabel(l, unit)),
                ),
            ],
            onChanged: (value) => setState(() => _unit = value ?? _unit),
          ),
          if (_invalid) Text(l.foodBadIngredient),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.marketCancel),
        ),
        FilledButton(onPressed: _save, child: Text(l.marketSave)),
      ],
    );
  }
}
