import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/database/scoped_database.dart';
import '../../core/money/money.dart';
import '../../core/settings/digits.dart';
import '../../core/supabase/supabase_providers.dart';
import '../../l10n/app_localizations.dart';
import '../budget/domain/finance_records.dart';
import '../inventory/domain/inventory_records.dart';
import '../prices/price_history.dart';

/// Offer amount is for the entire package entered by the viewer.
/// Convert to the history RPC's base unit, rounding only the final rate.
(String, BigInt) normalizeOfferRate(int minor, int size, String unit) {
  final base = switch (unit) {
    'g' || 'kg' => 'kg',
    'ml' || 'l' => 'l',
    'piece' => 'piece',
    _ => throw ArgumentError.value(unit),
  };
  if (minor < 0 || size <= 0 || (unit == 'piece' && size % 1000 != 0)) {
    throw ArgumentError('Invalid offer amount or package size');
  }
  final scale = BigInt.from(unit == base ? 1000 : 1000000);
  final numerator = BigInt.from(minor) * scale;
  final divisor = BigInt.from(size);
  return (base, (numerator * BigInt.two + divisor) ~/ (divisor * BigInt.two));
}

Future<void> showOfferComparison(
  BuildContext context,
  WidgetRef ref,
  FinanceJson row,
  DigitStyle digits,
) async {
  final house = ref.read(activeHouseholdIdProvider);
  final actor = ref.read(authUserIdProvider).value;
  if (house == null || actor == null) return;
  final currency = row['currency'] as String;
  final minor = row['offer_minor'] as int;
  final match = await showDialog<(String, String, String)>(
    context: context,
    builder: (_) => LinkPriceDialog(
      row['product_name'] as String,
      formatDigits(
        Money.fromMinor(minor, currency: currency).toString(),
        digits,
      ),
      '',
      offer: true,
    ),
  );
  if (!context.mounted ||
      match == null ||
      ref.read(activeHouseholdIdProvider) != house ||
      ref.read(authUserIdProvider).value != actor) {
    return;
  }
  final (base, rate) = normalizeOfferRate(
    minor,
    parseThousandths(match.$2)!,
    match.$3,
  );
  await showDialog<void>(
    context: context,
    builder: (_) => _OfferRateDialog(
      (match.$1, currency, base),
      rate,
      digits,
      house,
      actor,
    ),
  );
}

class _OfferRateDialog extends ConsumerWidget {
  const _OfferRateDialog(
    this.query,
    this.offerRate,
    this.digits,
    this.house,
    this.actor,
  );
  final (String, String, String) query;
  final BigInt offerRate;
  final DigitStyle digits;
  final String house;
  final String actor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scopeMatches =
        ref.watch(activeHouseholdIdProvider) == house &&
        ref.watch(authUserIdProvider).value == actor;
    final selected = ref
        .watch(priceProductsProvider)
        .value
        ?.where((p) => p.id == query.$1)
        .firstOrNull;
    final result = scopeMatches && selected != null
        ? ref.watch(recordedPricesProvider(query))
        : null;
    final unit = switch (query.$3) {
      'kg' => l.inventoryKg,
      'l' => l.inventoryL,
      _ => l.priceOnePiece,
    };
    String rate(String value) => l.priceNormalized(
      formatDigits(displayUnitRate(value), digits),
      query.$2,
      unit,
    );
    return AlertDialog(
      scrollable: true,
      title: Text(l.offersCompare),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!scopeMatches)
            Text(l.errorGeneric)
          else if (selected == null)
            Text(l.priceNoProducts)
          else ...[
            Text(selected.name, style: Theme.of(context).textTheme.titleMedium),
            Text(l.offersCompareBasis),
            const SizedBox(height: 12),
            Text(l.offersPriceLabel(rate(offerRate.toString()))),
            if (result != null)
              result.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => Text(l.errorGeneric),
                data: (rows) {
                  if (rows.isEmpty) return Text(l.priceNoHistory);
                  final latest = rows.first;
                  final date = DateTime.parse(latest['purchased_on'] as String);
                  final formatter = DateFormat.yMMMd(l.localeName)
                    ..useNativeDigits = false;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.offersLastRecorded(
                          rate(latest['normalized_minor'] as String),
                        ),
                      ),
                      Text(formatDigits(formatter.format(date), digits)),
                      Text(latest['store'] as String? ?? l.priceUnknownStore),
                    ],
                  );
                },
              ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.close),
        ),
      ],
    );
  }
}
