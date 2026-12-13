import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/settings/digits.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../household/data/household_providers.dart';

typedef InventoryActivityKey = ({
  String household,
  String actor,
  int year,
  int month,
});

final inventoryActivityProvider = FutureProvider.autoDispose
    .family<Map<String, int>, InventoryActivityKey>((ref, key) async {
      final actor = ref.watch(authUserIdProvider);
      final membership = ref.watch(membershipProvider);
      if (actor.hasError ||
          actor.isLoading ||
          actor.value != key.actor ||
          membership.hasError ||
          membership.isLoading ||
          membership.value?.id != key.household ||
          !ref.watch(backendEnabledProvider)) {
        throw StateError('Inventory report scope unavailable');
      }
      final month = DateTime.utc(
        key.year,
        key.month,
      ).toIso8601String().split('T').first;
      final data = await ref
          .watch(supabaseClientProvider)
          .rpc<Map<String, dynamic>>(
            'monthly_inventory_activity',
            params: {'p_household': key.household, 'p_month': month},
          );
      return Map.unmodifiable({
        for (final key in [
          'added',
          'used',
          'corrected',
          'discarded',
          'past_date_discards',
          'discarded_products',
        ])
          key: data[key] as int,
      });
    });

class InventoryActivitySection extends StatelessWidget {
  const InventoryActivitySection({
    super.key,
    required this.reportKey,
    required this.digits,
  });
  final InventoryActivityKey reportKey;
  final DigitStyle digits;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(l.inventoryReportActivity),
      children: [
        Consumer(
          builder: (ctx, ref, _) {
            final provider = inventoryActivityProvider(reportKey);
            final async = ref.watch(provider);
            final report = async.isLoading || async.hasError
                ? null
                : async.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.inventoryReportActivityScope),
                if (async.isLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (report == null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.inventoryReportActivityUnavailable),
                    trailing: IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: l.retry,
                      onPressed: () => ref.invalidate(provider),
                    ),
                  )
                else
                  for (final (title, key) in [
                    (l.inventoryReportActivityAdded, 'added'),
                    (l.inventoryReportActivityUsed, 'used'),
                    (l.inventoryReportActivityCorrected, 'corrected'),
                    (l.inventoryReportActivityDiscarded, 'discarded'),
                    (l.inventoryReportActivityProducts, 'discarded_products'),
                    (l.inventoryReportActivityPast, 'past_date_discards'),
                  ])
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(title),
                      trailing: Text(formatDigits('${report[key]!}', digits)),
                    ),
              ],
            );
          },
        ),
      ],
    );
  }
}
