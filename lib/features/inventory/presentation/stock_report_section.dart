import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/settings/digits.dart';
import '../../../l10n/app_localizations.dart';
import '../../household/data/household_providers.dart';
import '../data/inventory_providers.dart';
import '../domain/stock_report.dart';

final _zoneLookup = (() {
  tz_data.initializeTimeZones();
  return tz.getLocation;
})();

class StockReportSection extends StatelessWidget {
  const StockReportSection({
    super.key,
    required this.household,
    required this.actor,
    required this.digits,
  });
  final String household;
  final String actor;
  final DigitStyle digits;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(l.stockReportTitle),
      children: [
        Consumer(
          builder: (ctx, ref, _) {
            final member = ref.watch(membershipProvider).value;
            final repo = ref.watch(inventoryRepositoryProvider);
            if (member?.id != household ||
                repo?.household != household ||
                repo?.actor != actor) {
              return Text(l.stockReportUnavailable);
            }
            final snapshot = ref.watch(inventorySnapshotProvider);
            if (snapshot.hasError) return Text(l.stockReportUnavailable);
            if (snapshot.isLoading) return const CircularProgressIndicator();
            final data = snapshot.value;
            if (data == null || !data.initialSyncComplete) {
              return Text(l.stockReportUnavailable);
            }
            final DateTime date;
            try {
              date = tz.TZDateTime.now(_zoneLookup(member!.timezone));
            } on tz.LocationNotFoundException {
              return Text(l.stockReportUnavailable);
            }
            final report = StockReport(data, date);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(DateFormat.yMMMMd(l.localeName).format(date)),
                Text(l.stockReportScope),
                for (final (title, count) in [
                  (l.stockReportSoon, report.due),
                  (l.stockReportPast, report.past),
                  (l.stockReportUnknown, report.noDate),
                ])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(title),
                    trailing: Text(formatDigits('$count', digits)),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
