import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../market/data/market_providers.dart';
import '../data/food_providers.dart';
import '../data/food_repository.dart';
import '../data/meal_shopping_list.dart';
import '../domain/food_models.dart';
import 'food_starters.dart';
import 'meal_estimate_panel.dart';
import '../../../core/supabase/supabase_providers.dart';

class FoodPlanner extends ConsumerStatefulWidget {
  const FoodPlanner({super.key, required this.food, required this.repo});

  final FoodSnapshot food;
  final FoodRepository repo;

  @override
  ConsumerState<FoodPlanner> createState() => _FoodPlannerState();
}

class _FoodPlannerState extends ConsumerState<FoodPlanner> {
  DateTime _week = foodWeekStart(DateTime.now());
  bool _savingList = false;

  void _moveWeek(int days) =>
      setState(() => _week = _week.add(Duration(days: days)));

  Future<void> _write(Future<void> Function(FoodRepository) operation) async {
    final repo = widget.repo;
    if (ref.read(foodRepositoryProvider) != repo) return;
    try {
      await operation(repo);
      unawaited(repo.sync());
    } catch (_) {
      if (mounted) _snack(AppLocalizations.of(context).errorGeneric);
    }
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _schedule(DateTime day) async {
    final entries = widget.food.entries.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    if (entries.isEmpty) {
      _snack(AppLocalizations.of(context).foodNoMealsToPlan);
      return;
    }
    final draft = await showDialog<(String, String)>(
      context: context,
      builder: (_) => _MealDialog(entries: entries),
    );
    if (mounted && draft != null) {
      await _write((repo) => repo.schedule(draft.$1, day, draft.$2));
    }
  }

  Future<void> _makeShoppingList(List<PlannedMeal> meals) async {
    final l = AppLocalizations.of(context);
    final household = ref.read(householdIdProvider);
    final repo = widget.repo;
    if (household == null || household != repo.household) {
      _snack(l.foodShoppingNeedsHousehold);
      return;
    }
    final ingredients = combineMealIngredients([
      for (final meal in meals) ?widget.food.entries[meal.entryId],
    ]);
    if (ingredients.isEmpty) {
      _snack(l.foodShoppingNeedsIngredients);
      return;
    }
    if (ingredients.any((ingredient) => ingredient.amount > 9999999999)) {
      _snack(l.foodShoppingQuantityLimit);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.foodShoppingPreview),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final ingredient in ingredients)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(ingredient.name),
                subtitle: Text(
                  '${ingredient.amount / 100} ${foodUnitLabel(l, ingredient.unit)}',
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.marketCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.marketCreate),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        _savingList ||
        ref.read(foodRepositoryProvider) != repo ||
        ref.read(householdIdProvider) != household) {
      return;
    }
    setState(() => _savingList = true);
    try {
      await saveMealShoppingList(
        market: ref.read(marketRepositoryProvider),
        household: household,
        actor: repo.actor,
        name: l.foodShoppingName(foodCalendarDate(_week)),
        ingredients: ingredients,
      );
      if (mounted) _snack(l.foodShoppingSaved);
    } catch (_) {
      if (mounted) _snack(l.errorGeneric);
    } finally {
      if (mounted) setState(() => _savingList = false);
    }
  }

  void _estimate({PlannedMeal? meal, DateTime? week}) {
    final repo = widget.repo;
    if (ref.read(foodRepositoryProvider) != repo) return;
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => SafeArea(
          child: FractionallySizedBox(
            heightFactor: .85,
            child: ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 24),
              children: [
                MealEstimatePanel(
                  household: repo.household,
                  actor: repo.actor,
                  id: meal?.entryId ?? '',
                  planId: meal?.id,
                  week: week,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _history() {
    final history =
        widget.food.meals.where((meal) => meal.cookedAt != null).toList()
          ..sort((a, b) => b.cookedAt!.compareTo(a.cookedAt!));
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) {
          final l = AppLocalizations.of(context);
          final dates = MaterialLocalizations.of(context);
          return SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 24),
              children: [
                Text(
                  l.foodHistory,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (history.isEmpty) Text(l.foodHistoryEmpty),
                for (final meal in history)
                  if (widget.food.entries[meal.entryId] case final entry?)
                    ListTile(
                      title: Text(entry.name),
                      subtitle: Text(dates.formatMediumDate(meal.day)),
                      leading: const Icon(Icons.check_circle_outline),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final dates = MaterialLocalizations.of(context);
    final meals = widget.food.week(_week);
    final previous = widget.food.week(_week.subtract(const Duration(days: 7)));
    final days = [
      for (var index = 0; index < 7; index++) _week.add(Duration(days: index)),
    ];
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 24),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: l.foodPreviousWeek,
              onPressed: () => _moveWeek(-7),
              icon: const BackButtonIcon(),
            ),
            Expanded(
              child: Text(
                l.foodListRange(
                  dates.formatMediumDate(days.first),
                  dates.formatMediumDate(days.last),
                ),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: l.foodNextWeek,
              onPressed: () => _moveWeek(7),
              icon: Transform.flip(flipX: true, child: const BackButtonIcon()),
            ),
          ],
        ),
        Wrap(
          spacing: 6,
          children: [
            TextButton.icon(
              onPressed: _history,
              icon: const Icon(Icons.history),
              label: Text(l.foodHistory),
            ),
            if (previous.isNotEmpty)
              TextButton.icon(
                onPressed: () =>
                    _write((repo) => repo.reuseWeek(previous, _week, meals)),
                icon: const Icon(Icons.copy_outlined),
                label: Text(l.foodReuseWeek),
              ),
            if (meals.isNotEmpty && ref.watch(backendEnabledProvider))
              TextButton.icon(
                onPressed: () => _estimate(week: _week),
                icon: const Icon(Icons.calculate_outlined),
                label: Text(l.mealEstimateWeekOpen),
              ),
            if (meals.isNotEmpty)
              TextButton.icon(
                onPressed: _savingList ? null : () => _makeShoppingList(meals),
                icon: const Icon(Icons.shopping_basket_outlined),
                label: Text(l.foodShoppingList),
              ),
          ],
        ),
        if (meals.isEmpty) Text(l.foodPlannerEmpty),
        for (final day in days)
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  title: Text(dates.formatMediumDate(day)),
                  trailing: IconButton(
                    tooltip: l.foodSchedule,
                    icon: const Icon(Icons.add),
                    onPressed: () => _schedule(day),
                  ),
                ),
                for (final meal in meals.where((meal) => meal.day == day))
                  if (widget.food.entries[meal.entryId] case final entry?)
                    ListTile(
                      title: Text(entry.name),
                      subtitle: Text(_slotLabel(l, meal.slot)),
                      leading: meal.cookedAt == null
                          ? null
                          : Tooltip(
                              message: l.foodCooked,
                              child: const Icon(Icons.check_circle_outline),
                            ),
                      trailing: meal.cookedAt != null
                          ? null
                          : PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'estimate') {
                                  _estimate(meal: meal);
                                } else {
                                  unawaited(
                                    _write(
                                      (repo) => value == 'cook'
                                          ? repo.markCooked(meal.id)
                                          : repo.removeMeal(meal.id),
                                    ),
                                  );
                                }
                              },
                              itemBuilder: (_) => [
                                if (ref.read(backendEnabledProvider))
                                  PopupMenuItem(
                                    value: 'estimate',
                                    child: Text(l.mealEstimatePlanOpen),
                                  ),
                                PopupMenuItem(
                                  value: 'cook',
                                  child: Text(l.foodMarkCooked),
                                ),
                                PopupMenuItem(
                                  value: 'remove',
                                  child: Text(l.foodRemoveMeal),
                                ),
                              ],
                            ),
                    ),
              ],
            ),
          ),
      ],
    );
  }
}

String _slotLabel(AppLocalizations l, String slot) => switch (slot) {
  'breakfast' => l.foodBreakfast,
  'lunch' => l.foodLunch,
  'dinner' => l.foodDinner,
  _ => slot,
};

class _MealDialog extends StatefulWidget {
  const _MealDialog({required this.entries});

  final List<FoodEntry> entries;

  @override
  State<_MealDialog> createState() => _MealDialogState();
}

class _MealDialogState extends State<_MealDialog> {
  late String _entry = widget.entries.first.id;
  String _slot = 'dinner';
  String _custom = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final slot = _slot == 'custom' ? _custom.trim() : _slot;
    return AlertDialog(
      title: Text(l.foodSchedule),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _entry,
            isExpanded: true,
            decoration: InputDecoration(labelText: l.foodMeal),
            items: [
              for (final entry in widget.entries)
                DropdownMenuItem(
                  value: entry.id,
                  child: Text(entry.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) => setState(() => _entry = value ?? _entry),
          ),
          DropdownButtonFormField<String>(
            initialValue: _slot,
            decoration: InputDecoration(labelText: l.foodMealSlot),
            items: [
              for (final key in ['breakfast', 'lunch', 'dinner'])
                DropdownMenuItem(value: key, child: Text(_slotLabel(l, key))),
              DropdownMenuItem(value: 'custom', child: Text(l.foodCustomSlot)),
            ],
            onChanged: (value) => setState(() => _slot = value ?? _slot),
          ),
          if (_slot == 'custom')
            TextField(
              maxLength: 60,
              onChanged: (value) => setState(() => _custom = value),
              decoration: InputDecoration(
                labelText: l.foodSlotName,
                counterText: '',
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.marketCancel),
        ),
        FilledButton(
          onPressed: slot.isEmpty
              ? null
              : () => Navigator.of(context).pop((_entry, slot)),
          child: Text(l.marketSave),
        ),
      ],
    );
  }
}
