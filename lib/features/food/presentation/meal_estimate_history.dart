import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/settings/digits.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../household/data/household_providers.dart';
import '../domain/food_models.dart';
import '../domain/monthly_meal_summary.dart';

/// Explicitly saved dated estimates only. Never infers or backfills values.
final monthlyMealEstimateProvider = FutureProvider.autoDispose
    .family<
      List<Map<String, dynamic>>,
      ({String home, String actor, String month, String currency})
    >((ref, key) async {
      final auth = ref.watch(authUserIdProvider);
      final membership = ref.watch(membershipProvider);
      if (auth.isLoading ||
          auth.hasError ||
          auth.value != key.actor ||
          membership.isLoading ||
          membership.hasError ||
          membership.value?.id != key.home ||
          !ref.watch(backendEnabledProvider)) {
        throw StateError('Meal estimate scope unavailable');
      }
      final rows = await ref
          .watch(supabaseClientProvider)
          .rpc<List<dynamic>>(
            'monthly_meal_estimate_snapshots',
            params: {
              'p_household': key.home,
              'p_month': key.month,
              'p_currency': key.currency,
            },
          );
      return List<Map<String, dynamic>>.from(rows);
    });

class MonthlyMealEstimates extends ConsumerWidget {
  const MonthlyMealEstimates({
    super.key,
    required this.reportKey,
    required this.month,
    required this.summary,
    required this.entries,
  });

  final ({String home, String actor, String month, String currency}) reportKey;
  final DateTime month;
  final MonthlyMealSummary summary;
  final Map<String, FoodEntry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final provider = monthlyMealEstimateProvider(reportKey);
    final value = ref.watch(provider);
    final data = value.isLoading || value.hasError ? null : value.value;
    final digits = ref.watch(settingsProvider).digits;
    final savedByMeal = {
      if (data != null)
        for (final row in data) row['meal_id'] as String: row,
    };
    final dateFormat = DateFormat.yMMMd(l.localeName)..useNativeDigits = false;
    String number(Object input) => formatDigits('$input', digits);
    String amount(Object minor) => number(
      Money.fromMinor(
        int.parse('$minor'),
        currency: reportKey.currency,
      ).toString(),
    );
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(l.mealEstimateHistoryTitle),
      subtitle: Text(l.mealEstimateHistoryScope),
      children: [
        if (data == null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.mealEstimateHistoryUnavailable),
            trailing: IconButton(
              tooltip: l.retry,
              onPressed: () => ref.invalidate(provider),
              icon: const Icon(Icons.refresh),
            ),
          )
        else if (!summary.plannedMeals.any(
          (meal) => savedByMeal.containsKey(meal.id),
        ))
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.mealEstimateHistoryEmpty),
          )
        else
          for (final meal in summary.plannedMeals)
            if (savedByMeal[meal.id] case final row?)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  entries[meal.entryId]?.name ?? l.mealEstimateHistoryUnknown,
                ),
                subtitle: Text(
                  l.mealEstimateSavedAt(
                    number(
                      dateFormat.format(
                        DateTime.parse('${row['estimated_at']}'),
                      ),
                    ),
                    number('${row['ingredient_count']}'),
                  ),
                ),
                trailing: Text(amount(row['total_minor'])),
              ),
      ],
    );
  }
}
