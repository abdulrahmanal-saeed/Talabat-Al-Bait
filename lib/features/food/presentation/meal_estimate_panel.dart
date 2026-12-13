import 'package:uuid/uuid.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/money/money.dart';
import '../../../core/settings/digits.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../household/data/household_providers.dart';
import '../../inventory/data/inventory_providers.dart';
import '../../market/data/market_models.dart';
import '../../market/data/market_providers.dart';
import '../data/food_providers.dart';
import '../domain/food_models.dart';
import '../domain/meal_estimate.dart';
import 'food_starters.dart';
import 'meal_estimate_history.dart';

final _lookup = (() {
  tz_data.initializeTimeZones();
  return tz.getLocation;
})();

typedef RecipePriceKey = ({
  String home,
  String actor,
  String product,
  String currency,
  String unit,
  String day,
});
final recipePriceProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>?, RecipePriceKey>((ref, key) async {
      final auth = ref.watch(authUserIdProvider);
      final membership = ref.watch(membershipProvider);
      if (auth.isLoading ||
          auth.hasError ||
          auth.value != key.actor ||
          membership.isLoading ||
          membership.hasError ||
          membership.value?.id != key.home ||
          !ref.watch(backendEnabledProvider)) {
        return null;
      }
      final rows = await ref
          .watch(supabaseClientProvider)
          .rpc<List<dynamic>>(
            'read_product_price_history',
            params: {
              'p_household': key.home,
              'p_product': key.product,
              'p_currency': key.currency,
              'p_base_unit': key.unit,
              'p_limit': 1,
              'p_before_date': key.day,
              'p_before_receipt': 'ffffffff-ffff-ffff-ffff-ffffffffffff',
              'p_before_line': 101,
            },
          );
      return rows.isEmpty ? null : rows.first as Map<String, dynamic>;
    });

final mealEstimateClockProvider = Provider<DateTime Function()>(
  (_) => DateTime.now,
);

final recipeCatalogProvider = StreamProvider.autoDispose
    .family<List<Product>, String>(
      (ref, home) => ref.watch(marketRepositoryProvider).watchProducts(home),
    );

typedef MealEstimateSave = Future<void> Function(Map<String, dynamic> params);
final mealEstimateSaveProvider = Provider<MealEstimateSave>(
  (ref) => (params) async {
    await ref
        .read(supabaseClientProvider)
        .rpc<int>('record_meal_estimate_snapshot', params: params);
  },
);

class MealEstimatePanel extends ConsumerStatefulWidget {
  const MealEstimatePanel({
    super.key,
    required this.household,
    required this.actor,
    required this.id,
    this.planId,
    this.week,
  });
  final String household, actor, id;
  final String? planId;
  final DateTime? week;
  @override
  ConsumerState<MealEstimatePanel> createState() => _MealEstimatePanelState();
}

class _MealEstimatePanelState extends ConsumerState<MealEstimatePanel> {
  final _choices = <(String, IngredientUnit), String>{};
  bool _saving = false;
  bool _saved = false;
  (String, String)? _attempt;

  Future<void> _save(
    List<String?> products,
    List<Map<String, dynamic>> sources,
    int minor,
    String day,
  ) async {
    final plan = widget.planId;
    final auth = ref.read(authUserIdProvider);
    final member = ref.read(membershipProvider);
    if (_saving ||
        _saved ||
        plan == null ||
        auth.isLoading ||
        auth.hasError ||
        auth.value != widget.actor ||
        member.isLoading ||
        member.hasError ||
        member.value?.id != widget.household ||
        !ref.read(backendEnabledProvider)) {
      return;
    }
    final key = '$day/$minor/${products.join(',')}/$sources';
    final op = _attempt?.$1 == key ? _attempt!.$2 : const Uuid().v4();
    _attempt = (key, op);
    setState(() => _saving = true);
    try {
      await ref.read(mealEstimateSaveProvider)({
        'p_household': widget.household,
        'p_meal': plan,
        'p_operation': op,
        'p_products': products,
        'p_expected_sources': sources,
        'p_expected_minor': minor,
        'p_expected_day': day,
      });
      if (mounted) {
        ref.invalidate(monthlyMealEstimateProvider);
        setState(() => _saved = true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).mealEstimateSaveError),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final member = ref.watch(membershipProvider);
    final food = ref.watch(foodRepositoryProvider);
    final inventoryRepo = ref.watch(inventoryRepositoryProvider);
    if (member.isLoading ||
        member.hasError ||
        member.value?.id != widget.household ||
        food?.actor != widget.actor ||
        food?.household != widget.household ||
        inventoryRepo?.actor != widget.actor ||
        inventoryRepo?.household != widget.household) {
      return Text(l.mealEstimateUnavailable);
    }
    final entries = ref.watch(confirmedFoodEntriesProvider);
    final inventory = ref.watch(inventorySnapshotProvider);
    final catalog = ref.watch(recipeCatalogProvider(widget.household));
    final digits = ref.watch(settingsProvider).digits;
    final recipe = entries.isLoading || entries.hasError
        ? null
        : entries.value?[widget.id];
    final stock = inventory.isLoading || inventory.hasError
        ? null
        : inventory.value;
    if ((widget.week == null &&
            (recipe == null || recipe.ingredients.isEmpty)) ||
        entries.isLoading ||
        entries.hasError ||
        stock == null ||
        !stock.initialSyncComplete) {
      return Text(l.mealEstimateUnavailable);
    }
    final currency = member.requireValue!.currency;
    final String day;
    try {
      day = foodCalendarDate(
        tz.TZDateTime.from(
          ref.watch(mealEstimateClockProvider)(),
          _lookup(member.requireValue!.timezone),
        ),
      );
    } on tz.LocationNotFoundException {
      return Text(l.mealEstimateUnavailable);
    }
    final week = widget.week;
    var usableThrough = day;
    final recipes = <FoodEntry>[];
    if (week == null) {
      recipes.add(recipe!);
    } else {
      final planned = ref.watch(confirmedMealsProvider);
      if (planned.isLoading || planned.hasError || planned.value == null) {
        return Text(l.mealEstimateUnavailable);
      }
      final end = week.add(const Duration(days: 7));
      for (final meal in planned.requireValue) {
        final date = foodCalendarDate(meal.day);
        if (meal.day.isBefore(week) ||
            !meal.day.isBefore(end) ||
            meal.cookedAt != null ||
            date.compareTo(day) < 0) {
          continue;
        }
        final entry = entries.value?[meal.entryId];
        if (entry == null || entry.ingredients.isEmpty) {
          return Text(l.mealEstimateWeekIncomplete);
        }
        recipes.add(entry);
        if (date.compareTo(usableThrough) > 0) usableThrough = date;
      }
      if (recipes.isEmpty) return Text(l.mealEstimateWeekEmpty);
    }
    final products = catalog.isLoading || catalog.hasError
        ? const <Product>[]
        : (catalog.value ?? const <Product>[])
              .where((p) => p.householdId == widget.household)
              .toList();
    BigInt total = BigInt.zero;
    var allKnown = true;
    final lines = <Widget>[];
    final choices = <String?>[];
    final sources = <Map<String, dynamic>>[];
    final meals = widget.planId == null
        ? null
        : ref.watch(confirmedMealsProvider);
    final currentActor = widget.planId == null
        ? null
        : ref.watch(authUserIdProvider);
    final canSave =
        ref.watch(backendEnabledProvider) &&
        currentActor != null &&
        !currentActor.isLoading &&
        !currentActor.hasError &&
        currentActor.value == widget.actor &&
        meals != null &&
        !meals.isLoading &&
        !meals.hasError &&
        (meals.value?.any(
              (m) =>
                  m.id == widget.planId &&
                  m.entryId == widget.id &&
                  m.cookedAt == null &&
                  foodCalendarDate(m.day).compareTo(day) >= 0,
            ) ??
            false);
    String number(String value) => formatDigits(value, digits);
    String receiptDate(String iso) => number(
      (DateFormat.yMMMd(
        l.localeName,
      )..useNativeDigits = false).format(DateTime.parse(iso)),
    );
    String money(int value) =>
        number(Money.fromMinor(value, currency: currency).toString());
    String amount(BigInt count, IngredientUnit unit) {
      final fraction = (count % BigInt.from(1000))
          .toString()
          .padLeft(3, '0')
          .replaceFirst(RegExp(r'0+$'), '');
      final whole = count ~/ BigInt.from(1000);
      return '${number('$whole${fraction.isEmpty ? '' : '.$fraction'}')} ${foodUnitLabel(l, unit)}';
    }

    for (final need in combinedRecipeNeeds(recipes, stock, usableThrough)) {
      final missing = missingMilli(need);
      final key = (need.name, need.unit);
      final selected = products.any((p) => p.id == _choices[key])
          ? _choices[key]
          : null;
      final needsPrice = missing != null && missing > BigInt.zero;
      choices.add(needsPrice ? selected : null);
      final price = !needsPrice || selected == null
          ? null
          : ref.watch(
              recipePriceProvider((
                home: widget.household,
                actor: widget.actor,
                product: selected,
                currency: currency,
                day: day,
                unit: switch (need.unit) {
                  IngredientUnit.g => 'kg',
                  IngredientUnit.ml => 'l',
                  _ => 'piece',
                },
              )),
            );
      final confirmedLine = price == null || price.isLoading || price.hasError
          ? null
          : price.value;
      final cost = missing == null
          ? null
          : !needsPrice
          ? 0
          : confirmedLine == null
          ? null
          : proratedMissingCost(missing, need.unit, confirmedLine);
      sources.add({
        'unit': need.unit.name,
        'required_milli': need.requiredMilli.toString(),
        'missing_milli': missing?.toString(),
        if (cost != null && needsPrice) ...{
          'receipt': confirmedLine!['receipt_id'],
          'line': confirmedLine['line_number'],
          'date': confirmedLine['purchased_on'],
          'minor': cost,
        },
      });
      if (cost == null) {
        allKnown = false;
      } else {
        total += BigInt.from(cost);
      }
      lines.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(need.name, style: Theme.of(context).textTheme.titleSmall),
              Text(l.mealEstimateNeeded(amount(need.requiredMilli, need.unit))),
              Text(
                missing == null
                    ? l.mealEstimateStockUnknown
                    : l.mealEstimateMissing(amount(missing, need.unit)),
              ),
              if (needsPrice && products.isNotEmpty)
                DropdownButton<String>(
                  isExpanded: true,
                  value: selected,
                  hint: Text(l.mealEstimatePickProduct),
                  items: [
                    for (final p in products)
                      DropdownMenuItem(
                        value: p.id,
                        child: Text(
                          [
                            p.name,
                            p.brand,
                            p.store,
                          ].whereType<String>().join(' · '),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null && !_saving && !_saved) {
                      setState(() => _choices[key] = value);
                    }
                  },
                ),
              if (needsPrice)
                Text(
                  cost != null
                      ? l.mealEstimateSource(
                          money(cost),
                          receiptDate(confirmedLine!['purchased_on'] as String),
                        )
                      : l.mealEstimateNoPrice,
                ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(week == null ? l.mealEstimateScope : l.mealEstimateWeekScope),
        if (week != null)
          Text(l.mealEstimateWeekUsesThrough(receiptDate(usableThrough))),
        ...lines,
        Text(
          allKnown && total.isValidInt
              ? l.mealEstimateTotal(money(total.toInt()))
              : l.mealEstimateNoTotal,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        if (_saved)
          Text(l.mealEstimateSaveDone)
        else if (canSave &&
            allKnown &&
            total.isValidInt &&
            total.toInt() <= 99999999999999)
          FilledButton(
            onPressed: _saving
                ? null
                : () => _save(choices, sources, total.toInt(), day),
            child: Text(l.mealEstimateSave),
          ),
      ],
    );
  }
}
