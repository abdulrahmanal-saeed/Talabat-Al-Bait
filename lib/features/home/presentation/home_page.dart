import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/money/money.dart';
import '../../../core/settings/digits.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/backend_error_text.dart';
import '../../../shared/widgets/coming_soon.dart';
import '../../budget/data/finance_providers.dart';
import '../../budget/domain/monthly_report.dart';
import '../../food/data/food_providers.dart';
import '../../household/data/household_api.dart';
import '../../household/data/household_providers.dart';
import '../../household/presentation/household_gate.dart';
import '../../inventory/data/inventory_providers.dart';
import '../../inventory/domain/inventory_records.dart';
import '../../market/data/market_providers.dart';
import '../../tasks/task_providers.dart';
import '../domain/home_summary.dart';

final _zoneReady = (() {
  tz_data.initializeTimeZones();
  return tz.getLocation('Asia/Dubai');
})();

/// The household's own "now"; falls back to Asia/Dubai (the app default) when
/// the stored zone name is unknown.
tz.TZDateTime _householdNow(String? zone) {
  try {
    if (zone != null) return tz.TZDateTime.now(tz.getLocation(zone));
  } on tz.LocationNotFoundException {
    // Fall through to the default zone.
  }
  return tz.TZDateTime.now(_zoneReady);
}

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    // Builds without backend credentials keep the Phase 1 home exactly.
    if (!ref.watch(backendEnabledProvider)) {
      return ComingSoon(
        icon: Icons.home_outlined,
        title: l.homeEmptyTitle,
        body: l.homeEmptyBody,
      );
    }

    final userId = ref.watch(authUserIdProvider).value;
    if (userId == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l.homeSignInTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(l.homeSignInBody, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => context.push('/auth'),
                    child: Text(l.homeSignInCta),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final membership = ref.watch(membershipProvider);
    return membership.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(24),
          child: Text(backendErrorText(l, e)),
        ),
      ),
      data: (info) =>
          info == null ? const HouseholdGate() : _Dashboard(info: info),
    );
  }
}

class _Dashboard extends ConsumerWidget {
  const _Dashboard({required this.info});
  final HouseholdInfo info;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final digits = ref.watch(settingsProvider).digits;
    String n(int value) => formatDigits(value.toString(), digits);
    final now = _householdNow(info.timezone);
    final today = inventoryDate(now);

    final tasks = ref.watch(taskSnapshotProvider).asData?.value;
    final stock = ref.watch(inventorySnapshotProvider).asData?.value;
    final food = ref.watch(foodSnapshotProvider).asData?.value;
    final finance = ref.watch(financeSnapshotProvider).asData?.value;
    final lists = ref.watch(shoppingListsProvider).asData?.value ?? const [];
    var pending = 0;
    var urgent = 0;
    for (final list in lists.where((list) => !list.isArchived)) {
      final items = ref.watch(shoppingItemsProvider(list.id)).asData?.value;
      if (items == null) continue;
      final counts = shoppingCounts(items);
      pending += counts.pending;
      urgent += counts.urgent;
    }

    final alerts = <Widget>[];
    void alert(IconData icon, String text, String route, {bool warn = false}) {
      alerts.add(
        _AlertTile(
          icon: icon,
          text: text,
          warn: warn,
          onTap: () => context.go(route),
        ),
      );
    }

    if (tasks != null) {
      final counts = taskCounts(tasks.tasks, today);
      if (counts.overdue > 0) {
        alerts.add(
          _AlertTile(
            icon: Icons.assignment_late_outlined,
            text: l.homeTasksOverdue(n(counts.overdue)),
            warn: true,
            onTap: () => context.push('/tasks'),
          ),
        );
      }
      if (counts.dueToday > 0) {
        alerts.add(
          _AlertTile(
            icon: Icons.task_alt_outlined,
            text: l.homeTasksToday(n(counts.dueToday)),
            onTap: () => context.push('/tasks'),
          ),
        );
      }
    }
    if (stock != null) {
      final counts = stockCounts(stock, today);
      void stockAlert(IconData icon, String text, {bool warn = false}) =>
          alerts.add(
            _AlertTile(
              icon: icon,
              text: text,
              warn: warn,
              onTap: () => context.push('/inventory'),
            ),
          );
      if (counts.expired > 0) {
        stockAlert(
          Icons.event_busy_outlined,
          l.homeStockExpired(n(counts.expired)),
          warn: true,
        );
      }
      if (counts.out > 0) {
        stockAlert(
          Icons.production_quantity_limits,
          l.homeStockOut(n(counts.out)),
          warn: true,
        );
      }
      if (counts.low > 0) {
        stockAlert(Icons.kitchen_outlined, l.homeStockLow(n(counts.low)));
      }
      if (counts.expiringSoon > 0) {
        stockAlert(
          Icons.hourglass_bottom_outlined,
          l.homeStockExpiring(n(counts.expiringSoon)),
        );
      }
    }
    if (pending > 0) {
      alert(
        Icons.shopping_basket_outlined,
        urgent > 0
            ? '${l.homeShoppingPending(n(pending))} · ${l.homeShoppingUrgent(n(urgent))}'
            : l.homeShoppingPending(n(pending)),
        '/market',
        warn: urgent > 0,
      );
    }

    final meals = food == null ? null : mealsForDay(food, today);
    final report = finance == null
        ? null
        : MonthlyReport(
            finance,
            DateTime(now.year, now.month),
            info.currency,
            householdToday: now,
          );

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(info.name, style: theme.textTheme.headlineSmall),
                  Text(
                    formatDigits(
                      MaterialLocalizations.of(context).formatFullDate(now),
                      digits,
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: l.homeManageHousehold,
              icon: const Icon(Icons.group_outlined),
              onPressed: () => context.push('/household'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(l.homeAttention, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (alerts.isNotEmpty)
          ...alerts
        else if (tasks != null && stock != null)
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: Icon(
                Icons.check_circle_outline,
                color: theme.colorScheme.primary,
              ),
              title: Text(l.homeAllGood),
            ),
          )
        else
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
          ),
        const SizedBox(height: 16),
        Text(l.homeMealsTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          margin: EdgeInsets.zero,
          child: meals == null || meals.isEmpty
              ? ListTile(
                  leading: const Icon(Icons.restaurant_menu_outlined),
                  title: Text(l.homeNoMeals),
                  trailing: TextButton(
                    onPressed: () => context.go('/food'),
                    child: Text(l.homePlanMeal),
                  ),
                )
              : Column(
                  children: [
                    for (final meal in meals)
                      ListTile(
                        leading: Icon(
                          meal.cooked
                              ? Icons.check_circle_outline
                              : Icons.restaurant_menu_outlined,
                        ),
                        title: Text(meal.name),
                        subtitle: Text(
                          meal.cooked
                              ? '${_slotLabel(l, meal.slot)} · ${l.homeMealCooked}'
                              : _slotLabel(l, meal.slot),
                        ),
                        onTap: () => context.go('/food'),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        Text(l.homeBudgetTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        _BudgetCard(report: report, currency: info.currency, digits: digits),
      ],
    );
  }
}

String _slotLabel(AppLocalizations l, String slot) => switch (slot) {
  'breakfast' => l.foodBreakfast,
  'lunch' => l.foodLunch,
  'dinner' => l.foodDinner,
  _ => slot,
};

class _AlertTile extends StatelessWidget {
  const _AlertTile({
    required this.icon,
    required this.text,
    required this.onTap,
    this.warn = false,
  });
  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsetsDirectional.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: warn ? scheme.error : scheme.primary),
        title: Text(text),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.report,
    required this.currency,
    required this.digits,
  });
  final MonthlyReport? report;
  final String currency;
  final DigitStyle digits;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    String money(int minor) => formatDigits(
      Money.fromMinor(minor, currency: currency).toString(),
      digits,
    );
    final data = report;
    final spent = data?.spentMinor ?? 0;
    final limit = data?.limitMinor;
    final empty = data == null || (spent == 0 && limit == null);
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.go('/budget'),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(16),
          child: empty
              ? Row(
                  children: [
                    const Icon(Icons.account_balance_wallet_outlined),
                    const SizedBox(width: 16),
                    Expanded(child: Text(l.homeBudgetNoSpend)),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.homeBudgetSpent(money(spent)),
                      style: theme.textTheme.titleLarge,
                    ),
                    if (limit != null && limit > 0) ...[
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: (spent / limit).clamp(0.0, 1.0),
                        color: spent > limit ? theme.colorScheme.error : null,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        spent > limit
                            ? l.homeBudgetOver(money(spent - limit))
                            : '${l.homeBudgetOfLimit(money(limit))} · ${l.budgetRemaining} ${money(limit - spent)}',
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
