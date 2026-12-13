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

class MealEstimatePanel extends ConsumerStatefulWidget {
  const MealEstimatePanel({
    super.key,
    required this.household,
    required this.actor,
    required this.id,
  });
  final String household, actor, id;
  @override
  ConsumerState<MealEstimatePanel> createState() => _MealEstimatePanelState();
}

class _MealEstimatePanelState extends ConsumerState<MealEstimatePanel> {
  final _choices = <(String, IngredientUnit), String>{};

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
    if (recipe == null ||
        recipe.ingredients.isEmpty ||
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
    final products = catalog.isLoading || catalog.hasError
        ? const <Product>[]
        : (catalog.value ?? const <Product>[])
              .where((p) => p.householdId == widget.household)
              .toList();
    BigInt total = BigInt.zero;
    var allKnown = true;
    final lines = <Widget>[];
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

    for (final need in recipeNeeds(recipe, stock, day)) {
      final missing = missingMilli(need);
      final key = (need.name, need.unit);
      final selected = products.any((p) => p.id == _choices[key])
          ? _choices[key]
          : null;
      final needsPrice = missing != null && missing > BigInt.zero;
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
                    if (value != null) setState(() => _choices[key] = value);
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
        Text(l.mealEstimateScope),
        ...lines,
        Text(
          allKnown && total.isValidInt
              ? l.mealEstimateTotal(money(total.toInt()))
              : l.mealEstimateNoTotal,
          style: Theme.of(context).textTheme.titleSmall,
        ),
      ],
    );
  }
}
