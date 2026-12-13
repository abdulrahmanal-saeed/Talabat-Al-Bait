import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../l10n/app_localizations.dart';
import '../../household/data/household_providers.dart';
import '../../inventory/data/inventory_providers.dart';
import '../../inventory/domain/inventory_records.dart';
import '../domain/food_models.dart';
import '../domain/pantry_suggestions.dart';

final _lookupZone = (() {
  tz_data.initializeTimeZones();
  return tz.getLocation;
})();

class PantrySuggestionsPanel extends ConsumerWidget {
  const PantrySuggestionsPanel({
    super.key,
    required this.household,
    required this.actor,
    required this.recipes,
    required this.open,
  });
  final String household;
  final String actor;
  final List<FoodEntry> recipes;
  final void Function(FoodEntry) open;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final member = ref.watch(membershipProvider).value;
    final repo = ref.watch(inventoryRepositoryProvider);
    final inventoryValue = ref.watch(inventorySnapshotProvider);
    final inventory = inventoryValue.isLoading || inventoryValue.hasError
        ? null
        : inventoryValue.value;
    if (member?.id != household ||
        repo?.household != household ||
        repo?.actor != actor) {
      return const SizedBox.shrink();
    }
    List<FoodEntry>? matches;
    if (inventory?.initialSyncComplete ?? false) {
      try {
        final today = inventoryDate(
          tz.TZDateTime.now(_lookupZone(member!.timezone)),
        );
        matches = pantrySuggestions(recipes, inventory!, today);
      } on tz.LocationNotFoundException {
        // An unknown household date is not enough to assess expiry.
      }
    }
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(l.pantrySuggestionTitle),
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(l.pantrySuggestionScope),
        ),
        if (matches == null || matches.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                matches == null
                    ? l.pantrySuggestionUnavailable
                    : l.pantrySuggestionEmpty,
              ),
            ),
          )
        else
          for (final entry in matches)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(entry.name),
              onTap: () => open(entry),
            ),
      ],
    );
  }
}
