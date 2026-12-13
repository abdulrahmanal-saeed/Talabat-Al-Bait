import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/scoped_database.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/sharing/confirmed_text_share.dart';
import '../../../l10n/app_localizations.dart';
import '../data/food_providers.dart';
import '../data/food_repository.dart';
import '../domain/food_models.dart';
import '../domain/recipe_share.dart';
import 'food_editor.dart';
import 'food_planner.dart';
import 'food_starters.dart';
import 'pantry_suggestions_panel.dart';
import 'meal_estimate_panel.dart';

enum _FoodTab { ideas, recipes, planner }

class FoodPage extends ConsumerStatefulWidget {
  const FoodPage({super.key});

  @override
  ConsumerState<FoodPage> createState() => _FoodPageState();
}

class _FoodPageState extends ConsumerState<FoodPage> {
  final _search = TextEditingController();
  _FoodTab _tab = _FoodTab.ideas;
  bool _favorites = false;
  String? _category;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _edit(
    FoodRepository repo,
    FoodKind kind, {
    FoodEntry? entry,
    bool copy = false,
  }) async {
    final draft = await showFoodEditor(
      context,
      kind,
      initial: entry,
      copy: copy,
    );
    if (!mounted || draft == null || ref.read(foodRepositoryProvider) != repo) {
      return;
    }
    await _write(repo, () => repo.save(draft, previous: copy ? null : entry));
  }

  Future<void> _write(
    FoodRepository repo,
    Future<void> Function() operation,
  ) async {
    try {
      await operation();
      unawaited(repo.sync());
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).errorGeneric)),
      );
    }
  }

  Future<void> _discardRejected(FoodRepository repo, String id) async {
    final l = AppLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.foodDiscardRejected),
        content: Text(l.foodDiscardRejectedBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l.marketCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l.foodDiscardRejected),
          ),
        ],
      ),
    );
    if (!mounted ||
        discard != true ||
        ref.read(foodRepositoryProvider) != repo) {
      return;
    }
    await _write(repo, () => repo.discardRejected(id));
  }

  Future<void> _details(
    FoodRepository repo,
    FoodEntry entry, {
    bool starter = false,
  }) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        final l = AppLocalizations.of(context);
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .8,
            ),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 24),
              children: [
                Text(
                  entry.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (entry.category case final category?) Text(category),
                if (entry.notes case final notes?)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(notes),
                  ),
                if (entry.servings != null ||
                    entry.prepMinutes != null ||
                    entry.cookMinutes != null)
                  Wrap(
                    spacing: 8,
                    children: [
                      if (entry.servings case final value?)
                        Chip(label: Text('${l.foodServings} $value')),
                      if (entry.prepMinutes case final value?)
                        Chip(label: Text('${l.foodPrepMinutes} $value')),
                      if (entry.cookMinutes case final value?)
                        Chip(label: Text('${l.foodCookMinutes} $value')),
                    ],
                  ),
                if (entry.ingredients.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    l.foodIngredients,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final ingredient in entry.ingredients)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(ingredient.name),
                      trailing: Text(
                        '${ingredient.amount / 100} ${foodUnitLabel(l, ingredient.unit)}',
                      ),
                    ),
                ],
                if (!starter &&
                    entry.kind == FoodKind.recipe &&
                    entry.ingredients.isNotEmpty)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(l.mealEstimateTitle),
                    children: [
                      MealEstimatePanel(
                        household: repo.household,
                        actor: repo.actor,
                        id: entry.id,
                      ),
                    ],
                  ),
                if (entry.steps case final steps?) ...[
                  const SizedBox(height: 12),
                  Text(
                    l.foodSteps,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(steps),
                ],
                const SizedBox(height: 16),
                if (!starter && entry.kind == FoodKind.recipe)
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop('share'),
                    icon: const Icon(Icons.ios_share),
                    label: Text(l.shareRecipe),
                  ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop('edit'),
                  child: Text(starter ? l.foodSaveStarter : l.foodEdit),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || ref.read(foodRepositoryProvider) != repo) return;
    if (action == 'edit') {
      await _edit(repo, entry.kind, entry: entry, copy: starter);
    }
    if (action == 'share') await _shareRecipe(repo, entry);
  }

  Future<void> _shareRecipe(FoodRepository repo, FoodEntry entry) async {
    final l = AppLocalizations.of(context);
    final digits = ref.read(settingsProvider).digits;
    final text = recipeShareText(
      entry,
      digits,
      ingredientsTitle: l.foodIngredients,
      stepsTitle: l.foodSteps,
      unitLabel: (unit) => foodUnitLabel(l, unit),
    );
    final approved = await confirmTextShare(context, l.shareRecipe, text);
    if (!mounted || !approved || ref.read(foodRepositoryProvider) != repo) {
      return;
    }
    try {
      await ref.read(textShareProvider)(text);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.errorGeneric)));
      }
    }
  }

  bool _matchesQuery(FoodEntry entry) {
    final query = _search.text.trim().toLowerCase();
    return '${entry.name} ${entry.category ?? ''}'.toLowerCase().contains(
      query,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = ref.watch(foodRepositoryProvider);
    final snapshot = ref.watch(foodSnapshotProvider);
    final food = snapshot.value;
    if (snapshot.hasError && (food == null || repo == null)) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.errorGeneric),
            TextButton(
              onPressed: () {
                ref.invalidate(scopedDatabaseProvider);
                ref.invalidate(foodSnapshotProvider);
              },
              child: Text(l.retry),
            ),
          ],
        ),
      );
    }
    if (repo == null || snapshot.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final current = food ?? const FoodSnapshot();
    final kind = _tab == _FoodTab.recipes ? FoodKind.recipe : FoodKind.idea;
    final entries =
        current.entries.values.where((entry) => entry.kind == kind).toList()
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
    final categories = {for (final entry in entries) ?entry.category}.toList()
      ..sort();
    final category = categories.contains(_category) ? _category : null;
    final visible = [
      for (final entry in entries)
        if (_matchesQuery(entry) &&
            (category == null || entry.category == category) &&
            (!_favorites || current.favorite(entry.id, repo.actor)))
          entry,
    ];
    final starters = _tab == _FoodTab.recipes && !_favorites && category == null
        ? starterRecipes(l).where(_matchesQuery).toList()
        : const <FoodEntry>[];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
          child: Wrap(
            spacing: 8,
            children: [
              for (final (tab, label) in [
                (_FoodTab.ideas, l.foodIdeas),
                (_FoodTab.recipes, l.foodRecipes),
                (_FoodTab.planner, l.foodPlanner),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _tab == tab,
                  onSelected: (_) => setState(() {
                    _tab = tab;
                    _category = null;
                    _search.clear();
                    _favorites = false;
                  }),
                ),
            ],
          ),
        ),
        if (current.pending > 0)
          ListTile(
            dense: true,
            leading: Icon(
              current.syncFailed
                  ? Icons.sync_problem
                  : Icons.cloud_upload_outlined,
            ),
            title: Text(current.syncFailed ? l.foodSyncFailed : l.foodPending),
            trailing: IconButton(
              tooltip: l.retry,
              onPressed: () => unawaited(repo.sync(retryFailed: true)),
              icon: const Icon(Icons.refresh),
            ),
          ),
        if (current.rejectedOperation case final id?)
          TextButton(
            onPressed: () => _discardRejected(repo, id),
            child: Text(l.foodDiscardRejected),
          ),
        Expanded(
          child: _tab == _FoodTab.planner
              ? FoodPlanner(key: ObjectKey(repo), food: current, repo: repo)
              : ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 20),
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          icon: const Icon(Icons.add),
                          onPressed: () => _edit(repo, kind),
                          label: Text(
                            kind == FoodKind.idea
                                ? l.foodNewIdea
                                : l.foodNewRecipe,
                          ),
                        ),
                        if (visible.isNotEmpty)
                          OutlinedButton.icon(
                            icon: const Icon(Icons.shuffle),
                            onPressed: () => _details(
                              repo,
                              visible[Random().nextInt(visible.length)],
                            ),
                            label: Text(l.foodRandom),
                          ),
                      ],
                    ),
                    if (_tab == _FoodTab.recipes)
                      PantrySuggestionsPanel(
                        household: repo.household,
                        actor: repo.actor,
                        recipes: visible,
                        open: (entry) => _details(repo, entry),
                      ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        labelText: l.foodSearch,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilterChip(
                          label: Text(l.foodFavorites),
                          selected: _favorites,
                          onSelected: (value) =>
                              setState(() => _favorites = value),
                        ),
                        if (categories.isNotEmpty)
                          DropdownButton<String?>(
                            value: category,
                            hint: Text(l.foodAllCategories),
                            onChanged: (value) =>
                                setState(() => _category = value),
                            items: [
                              DropdownMenuItem(
                                value: null,
                                child: Text(l.foodAllCategories),
                              ),
                              for (final item in categories)
                                DropdownMenuItem(
                                  value: item,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 175,
                                    ),
                                    child: Text(
                                      item,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                    if (visible.isEmpty && starters.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 22),
                        child: Text(
                          entries.isNotEmpty ||
                                  _search.text.isNotEmpty ||
                                  _favorites
                              ? l.foodNoMatches
                              : kind == FoodKind.idea
                              ? l.foodNoIdeas
                              : l.foodNoRecipes,
                        ),
                      ),
                    for (final entry in visible)
                      Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ListTile(
                              title: Text(entry.name),
                              subtitle: entry.category == null
                                  ? null
                                  : Text(entry.category!),
                              onTap: () => _details(repo, entry),
                              trailing: IconButton(
                                tooltip: l.foodFavorites,
                                icon: Icon(
                                  current.favorite(entry.id, repo.actor)
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                ),
                                onPressed: () => _write(
                                  repo,
                                  () => repo.setFavorite(
                                    entry.id,
                                    !current.favorite(entry.id, repo.actor),
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: 16,
                                bottom: 8,
                              ),
                              child: FilterChip(
                                avatar: const Icon(
                                  Icons.thumb_up_outlined,
                                  size: 18,
                                ),
                                tooltip: l.foodVote,
                                label: Text(
                                  l.foodVotes(current.votes(entry.id)),
                                ),
                                selected: current.voted(entry.id, repo.actor),
                                onSelected: (value) => _write(
                                  repo,
                                  () => repo.setVote(entry.id, value),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (starters.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        l.foodStarterRecipes,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      for (final starter in starters)
                        ListTile(
                          title: Text(starter.name),
                          leading: const Icon(Icons.menu_book_outlined),
                          onTap: () => _details(repo, starter, starter: true),
                        ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
