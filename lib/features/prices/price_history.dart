import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/database/scoped_database.dart';
import '../../core/money/money.dart';
import '../../core/settings/digits.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/supabase/supabase_providers.dart';
import '../../l10n/app_localizations.dart';
import '../inventory/domain/inventory_records.dart';
import '../market/data/market_models.dart';
import '../market/data/market_providers.dart';
import 'price_summary.dart';
import 'price_trend.dart';

final priceProductsProvider = StreamProvider.autoDispose<List<Product>>((ref) {
  final household = ref.watch(activeHouseholdIdProvider);
  if (household == null) return Stream.value(const []);
  return ref.watch(marketRepositoryProvider).watchProducts(household);
});

final recordedPricesProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, (String, String, String)>((
      ref,
      key,
    ) async {
      final household = ref.watch(activeHouseholdIdProvider);
      if (household == null || !ref.watch(backendEnabledProvider)) return [];
      final result = await ref
          .watch(supabaseClientProvider)
          .rpc<List<dynamic>>(
            'read_product_price_history',
            params: {
              'p_household': household,
              'p_product': key.$1,
              'p_currency': key.$2,
              'p_base_unit': key.$3,
            },
          );
      return result.cast<Map<String, dynamic>>();
    });

String _unit(AppLocalizations l, String code) => switch (code) {
  'g' => l.priceGrams,
  'ml' => l.priceMilliliters,
  'kg' => l.inventoryKg,
  'l' => l.inventoryL,
  _ => l.inventoryPieces,
};

class PriceHistoryPage extends ConsumerStatefulWidget {
  const PriceHistoryPage(this.currency, {super.key});
  final String currency;

  @override
  ConsumerState<PriceHistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<PriceHistoryPage> {
  String? _product;
  String _unitCode = 'piece';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final products = ref.watch(priceProductsProvider);
    final digits = ref.watch(settingsProvider).digits;
    final catalog = products.value ?? const <Product>[];
    final product = catalog.any((p) => p.id == _product) ? _product : null;
    final history = product == null
        ? null
        : recordedPricesProvider((product, widget.currency, _unitCode));
    return Scaffold(
      appBar: AppBar(title: Text(l.priceHistory)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l.priceHistoricalOnly),
            const SizedBox(height: 12),
            if (products.isLoading) const LinearProgressIndicator(),
            if (products.hasError) Text(l.errorGeneric),
            if (products.hasValue && catalog.isEmpty) Text(l.priceNoProducts),
            if (catalog.isNotEmpty)
              DropdownButton<String>(
                isExpanded: true,
                value: product,
                hint: Text(l.pricePickProduct),
                items: [
                  for (final p in catalog)
                    DropdownMenuItem(
                      value: p.id,
                      child: Text(p.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) => setState(() => _product = value),
              ),
            if (history != null) ...[
              DropdownButton<String>(
                value: _unitCode,
                items: [
                  for (final unit in ['piece', 'kg', 'l'])
                    DropdownMenuItem(value: unit, child: Text(_unit(l, unit))),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _unitCode = value);
                },
              ),
              TextButton(
                onPressed: () => ref.invalidate(history),
                child: Text(l.priceRefresh),
              ),
              ref
                  .watch(history)
                  .when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => Text(l.errorGeneric),
                    data: (rows) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (rows.isEmpty) Text(l.priceNoHistory),
                        if (PriceSummary.fromRows(rows) case final summary?)
                          _PriceSummaryCard(
                            summary,
                            widget.currency,
                            _unitCode,
                            digits,
                          ),
                        if (rows.length > 1)
                          PriceTrend(rows, digits, widget.currency),
                        for (final row in rows)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    row['store'] as String? ??
                                        l.priceUnknownStore,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  Text(
                                    formatDigits(
                                      (DateFormat.yMMMd(
                                        l.localeName,
                                      )..useNativeDigits = false).format(
                                        DateTime.parse(
                                          row['purchased_on'] as String,
                                        ),
                                      ),
                                      digits,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    l.priceLinePaid(
                                      formatDigits(
                                        Money.fromMinor(
                                          row['paid_minor'] as int,
                                          currency: widget.currency,
                                        ).toString(),
                                        digits,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    l.priceNormalized(
                                      formatDigits(
                                        displayUnitRate(
                                          row['normalized_minor'] as String,
                                        ),
                                        digits,
                                      ),
                                      widget.currency,
                                      _unitCode == 'piece'
                                          ? l.priceOnePiece
                                          : _unit(l, _unitCode),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PriceSummaryCard extends StatelessWidget {
  const _PriceSummaryCard(this.summary, this.currency, this.unit, this.digits);
  final PriceSummary summary;
  final String currency;
  final String unit;
  final DigitStyle digits;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final unitLabel = unit == 'piece' ? l.priceOnePiece : _unit(l, unit);
    String rate(BigInt amount) => l.priceNormalized(
      formatDigits(displayUnitRate(amount.toString()), digits),
      currency,
      unitLabel,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.priceComparison,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              l.priceComparisonSample(
                formatDigits(summary.count.toString(), digits),
              ),
            ),
            const SizedBox(height: 8),
            Text(l.priceComparisonLatest(rate(summary.latest))),
            Text(l.priceComparisonLowest(rate(summary.low))),
            Text(l.priceComparisonHighest(rate(summary.high))),
            Text(l.priceComparisonAverage(rate(summary.average))),
            if (summary.lowStore case final store?)
              Text(l.priceComparisonLowStore(store)),
          ],
        ),
      ),
    );
  }
}

// The server rounds the exact rate once to whole minor units. BigInt
// preserves the result for unusually small package sizes.
String displayUnitRate(String minor) {
  final rounded = BigInt.parse(minor);
  final hundred = BigInt.from(100);
  return '${rounded ~/ hundred}.${(rounded % hundred).toString().padLeft(2, '0')}';
}

class LinkPriceDialog extends ConsumerStatefulWidget {
  const LinkPriceDialog(
    this.lineName,
    this.paid,
    this.quantity, {
    this.offer = false,
    super.key,
  });
  final String lineName;
  final String paid;
  final String quantity;
  final bool offer;
  @override
  ConsumerState<LinkPriceDialog> createState() => _LinkPriceDialogState();
}

class _LinkPriceDialogState extends ConsumerState<LinkPriceDialog> {
  final _size = TextEditingController();
  String? _product;
  String _unitCode = 'piece';
  bool _invalid = false;

  @override
  void dispose() {
    _size.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final catalog = ref.watch(priceProductsProvider);
    final products = catalog.value ?? const <Product>[];
    final product = products.any((p) => p.id == _product) ? _product : null;
    return AlertDialog(
      scrollable: true,
      title: Text(widget.offer ? l.offersCompare : l.priceLinkLine),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${widget.lineName} · ${widget.paid}'),
          if (!widget.offer) Text('${l.inventoryQuantity}: ${widget.quantity}'),
          Text(widget.offer ? l.offersCompareHint : l.pricePackageHint),
          if (catalog.isLoading) const LinearProgressIndicator(),
          if (catalog.hasError) Text(l.errorGeneric),
          if (catalog.hasValue && products.isEmpty) Text(l.priceNoProducts),
          if (products.isNotEmpty) ...[
            DropdownButton<String>(
              value: product,
              isExpanded: true,
              hint: Text(l.pricePickProduct),
              items: [
                for (final p in products)
                  DropdownMenuItem(
                    value: p.id,
                    child: Text(p.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _product = value),
            ),
            TextField(
              controller: _size,
              decoration: InputDecoration(
                labelText: widget.offer
                    ? l.inventoryQuantity
                    : l.pricePackageSize,
                errorText: _invalid ? l.inventoryInvalid : null,
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            DropdownButton<String>(
              value: _unitCode,
              items: [
                for (final unit in ['piece', 'g', 'kg', 'ml', 'l'])
                  DropdownMenuItem(value: unit, child: Text(_unit(l, unit))),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _unitCode = value);
              },
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.marketCancel),
        ),
        FilledButton(
          onPressed: product == null
              ? null
              : () {
                  final size = parseThousandths(_size.text);
                  if (size == null ||
                      size <= 0 ||
                      (_unitCode == 'piece' && size % 1000 != 0)) {
                    setState(() => _invalid = true);
                    return;
                  }
                  Navigator.pop(context, (
                    product,
                    formatThousandths(size),
                    _unitCode,
                  ));
                },
          child: Text(widget.offer ? l.offersCompare : l.marketSave),
        ),
      ],
    );
  }
}
