import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/settings/digits.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../household/data/household_providers.dart';

final _findZone = (() {
  tz_data.initializeTimeZones();
  return tz.getLocation;
})();

typedef TripReportKey = ({String household, String actor, int year, int month});

(DateTime, DateTime) tripReportWindow(int year, int month, String zone) {
  final location = _findZone(zone);
  return (
    tz.TZDateTime(location, year, month).toUtc(),
    tz.TZDateTime(location, year, month + 1).toUtc(),
  );
}

final monthlyTripCountProvider = FutureProvider.autoDispose
    .family<int, TripReportKey>((ref, key) async {
      final who = ref.watch(authUserIdProvider);
      final membership = ref.watch(membershipProvider);
      if (who.value != key.actor ||
          membership.value?.id != key.household ||
          !ref.watch(backendEnabledProvider)) {
        throw StateError('Shopping report scope unavailable');
      }
      final (from, until) = tripReportWindow(
        key.year,
        key.month,
        membership.requireValue!.timezone,
      );
      return ref
          .watch(supabaseClientProvider)
          .from('shopping_sessions')
          .count()
          .eq('household_id', key.household)
          .eq('status', 'completed')
          .gte('ended_at', from.toIso8601String())
          .lt('ended_at', until.toIso8601String());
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
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(l.tripReportTitle),
      children: [
        Consumer(
          builder: (context, ref, _) {
            final report = monthlyTripCountProvider(reportKey);
            final value = ref.watch(report);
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
                else if (value.hasError || !value.hasValue)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.tripReportUnavailable),
                    trailing: IconButton(
                      onPressed: () => ref.invalidate(report),
                      tooltip: l.retry,
                      icon: const Icon(Icons.refresh),
                    ),
                  )
                else
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.tripReportCompleted),
                    trailing: Text(
                      formatDigits('${value.requireValue}', digits),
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
