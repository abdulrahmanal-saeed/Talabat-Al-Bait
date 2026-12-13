import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/settings/digits.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../household/data/household_providers.dart';

typedef TripReportKey = ({
  String household,
  String actor,
  int year,
  int month,
  String currency,
});

class MonthlyTripAnalysis {
  const MonthlyTripAnalysis({
    required this.completed,
    required this.unnamed,
    required this.priced,
    required this.averageMinor,
    required this.stores,
  });

  factory MonthlyTripAnalysis.fromJson(Map<String, dynamic> json) {
    final average = json['average_minor'] as String?;
    return MonthlyTripAnalysis(
      completed: json['completed'] as int,
      unnamed: json['unnamed'] as int,
      priced: json['priced'] as int,
      averageMinor: average == null ? null : int.parse(average),
      stores: List.unmodifiable([
        for (final Map<String, dynamic> row in json['stores'] as List)
          (name: row['name'] as String, trips: row['trips'] as int),
      ]),
    );
  }

  final int completed;
  final int unnamed;
  final int priced;
  final int? averageMinor;
  final List<({String name, int trips})> stores;
}

final monthlyTripAnalysisProvider = FutureProvider.autoDispose
    .family<MonthlyTripAnalysis, TripReportKey>((ref, key) async {
      final who = ref.watch(authUserIdProvider);
      final membership = ref.watch(membershipProvider);
      if (who.isLoading ||
          who.hasError ||
          who.value != key.actor ||
          membership.isLoading ||
          membership.hasError ||
          membership.value?.id != key.household ||
          !ref.watch(backendEnabledProvider)) {
        throw StateError('Shopping report scope unavailable');
      }
      final date = DateTime.utc(
        key.year,
        key.month,
      ).toIso8601String().split('T').first;
      final report = await ref
          .watch(supabaseClientProvider)
          .rpc<Map<String, dynamic>>(
            'monthly_shopping_trip_analysis',
            params: {
              'p_household': key.household,
              'p_month': date,
              'p_currency': key.currency,
            },
          );
      return MonthlyTripAnalysis.fromJson(report);
    });

class MonthlyTripReportSection extends StatelessWidget {
  const MonthlyTripReportSection({
    super.key,
    required this.reportKey,
    required this.digits,
  });

  final TripReportKey reportKey;
  final DigitStyle digits;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String number(int count) => formatDigits('$count', digits);
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(l.tripReportTitle),
      children: [
        Consumer(
          builder: (context, ref, _) {
            final provider = monthlyTripAnalysisProvider(reportKey);
            final value = ref.watch(provider);
            final report = value.isLoading || value.hasError
                ? null
                : value.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.tripReportScope),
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
                    title: Text(l.tripReportUnavailable),
                    trailing: IconButton(
                      onPressed: () => ref.invalidate(provider),
                      tooltip: l.retry,
                      icon: const Icon(Icons.refresh),
                    ),
                  )
                else ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.tripReportCompleted),
                    trailing: Text(number(report.completed)),
                  ),
                  if (report.completed > 0) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l.tripReportAverage),
                      subtitle: Text(switch (report.averageMinor) {
                        final minor? => l.tripReportAverageBasis(
                          formatDigits(
                            Money.fromMinor(
                              minor,
                              currency: reportKey.currency,
                            ).toString(),
                            digits,
                          ),
                          number(report.priced),
                          number(report.completed),
                        ),
                        null => l.tripReportNoCost(reportKey.currency),
                      }),
                    ),
                    Text(
                      l.tripReportStores,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(l.tripReportStoreScope),
                    for (final store in report.stores)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(store.name),
                        trailing: Text(number(store.trips)),
                      ),
                    if (report.unnamed > 0)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l.tripReportUnnamed),
                        trailing: Text(number(report.unnamed)),
                      ),
                  ],
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
