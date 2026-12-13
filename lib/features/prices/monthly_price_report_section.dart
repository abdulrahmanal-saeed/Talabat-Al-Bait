import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/money/money.dart';
import '../../core/settings/digits.dart';
import '../../core/supabase/supabase_providers.dart';
import '../../l10n/app_localizations.dart';
import '../household/data/household_providers.dart';

typedef PriceReportKey = ({
  String household,
  String actor,
  int year,
  int month,
  String currency,
});

final priceMovementProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, PriceReportKey>((ref, key) async {
      final auth = ref.watch(authUserIdProvider);
      final membership = ref.watch(membershipProvider);
      if (auth.isLoading ||
          auth.hasError ||
          auth.value != key.actor ||
          membership.isLoading ||
          membership.hasError ||
          membership.value?.id != key.household ||
          !ref.watch(backendEnabledProvider)) {
        throw StateError('Price report scope unavailable');
      }
      final month = DateTime.utc(
        key.year,
        key.month,
      ).toIso8601String().split('T').first;
      return ref
          .watch(supabaseClientProvider)
          .rpc<Map<String, dynamic>>(
            'monthly_confirmed_price_movement',
            params: {
              'p_household': key.household,
              'p_month': month,
              'p_currency': key.currency,
            },
          );
    });

class MonthlyPriceReportSection extends StatelessWidget {
  const MonthlyPriceReportSection({
    super.key,
    required this.reportKey,
    required this.digits,
  });
  final PriceReportKey reportKey;
  final DigitStyle digits;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String number(String value) => formatDigits(value, digits);
    String money(String value) => number(
      Money.fromMinor(
        int.parse(value),
        currency: reportKey.currency,
      ).toString(),
    );
    String unit(String name) => switch (name) {
      'kg' => l.inventoryKg,
      'l' => l.inventoryL,
      _ => l.inventoryPieces,
    };
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(l.monthPriceChangesTitle),
      children: [
        Consumer(
          builder: (context, ref, _) {
            final provider = priceMovementProvider(reportKey);
            final value = ref.watch(provider);
            final report = value.isLoading || value.hasError
                ? null
                : value.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.monthPriceChangesScope),
                if (value.isLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (report == null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.monthPriceChangesUnavailable),
                    trailing: IconButton(
                      onPressed: () => ref.invalidate(provider),
                      icon: const Icon(Icons.refresh),
                      tooltip: l.retry,
                    ),
                  )
                else if (report['comparable'] == 0)
                  Text(l.monthPriceChangesNoComparable)
                else if ((report['changes'] as List).isEmpty)
                  Text(l.monthPriceChangesNone)
                else
                  for (final Map<String, dynamic> row
                      in report['changes'] as List)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(row['name'] as String),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.monthPriceChangesPack(
                              row['store'] as String,
                              number(row['size'] as String),
                              unit(row['unit'] as String),
                            ),
                          ),
                          Text(
                            l.monthPriceChangesRates(
                              money(row['before_minor'] as String),
                              money(row['after_minor'] as String),
                            ),
                          ),
                          Text(
                            l.monthPriceChangesSample(
                              number('${row['before_lines']}'),
                              number('${row['after_lines']}'),
                            ),
                          ),
                        ],
                      ),
                      trailing: Text(
                        (row['percent'] as String).startsWith('-')
                            ? l.monthPriceChangesDown(
                                l.monthReportPercent(
                                  number(
                                    (row['percent'] as String).substring(1),
                                  ),
                                ),
                              )
                            : l.monthPriceChangesUp(
                                l.monthReportPercent(
                                  number(row['percent'] as String),
                                ),
                              ),
                      ),
                    ),
              ],
            );
          },
        ),
      ],
    );
  }
}
