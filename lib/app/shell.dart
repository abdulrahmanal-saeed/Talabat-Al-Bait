import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/budget/data/finance_providers.dart';
import '../features/food/data/food_providers.dart';
import '../features/inventory/data/inventory_providers.dart';
import '../features/market/data/market_providers.dart';
import '../features/notifications/notification_inbox.dart';
import '../features/tasks/task_providers.dart';
import '../l10n/app_localizations.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  /// Tabs with a working quick-add action. Empty until a module ships
  /// (Phase 2+); the FAB stays hidden while nothing can be added.
  static const Set<int> _quickAddBranches = {};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Auto-sync (outbox flush on reconnect/resume) lives app-wide.
    ref.watch(marketAutoSyncProvider);
    ref.watch(foodAutoSyncProvider);
    ref.watch(financeAutoSyncProvider);
    ref.watch(inventoryAutoSyncProvider);
    ref.watch(taskAutoSyncProvider);
    final l = AppLocalizations.of(context);
    final titles = [
      l.tabHome,
      l.tabMarket,
      l.tabFood,
      l.tabBudget,
      l.tabOurHome,
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[shell.currentIndex]),
        actions: [
          const NotificationBell(),
          IconButton(
            tooltip: l.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: shell,
      floatingActionButton: _quickAddBranches.contains(shell.currentIndex)
          ? FloatingActionButton(
              tooltip: l.quickAdd,
              onPressed: () => _showQuickAdd(context),
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: l.tabHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.shopping_basket_outlined),
            selectedIcon: const Icon(Icons.shopping_basket),
            label: l.tabMarket,
          ),
          NavigationDestination(
            icon: const Icon(Icons.restaurant_menu_outlined),
            selectedIcon: const Icon(Icons.restaurant_menu),
            label: l.tabFood,
          ),
          NavigationDestination(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: const Icon(Icons.account_balance_wallet),
            label: l.tabBudget,
          ),
          NavigationDestination(
            icon: const Icon(Icons.family_restroom_outlined),
            selectedIcon: const Icon(Icons.family_restroom),
            label: l.tabOurHome,
          ),
        ],
      ),
    );
  }

  void _showQuickAdd(BuildContext context) {
    final l = AppLocalizations.of(context);
    final items = <(IconData, String, String)>[
      (Icons.shopping_basket_outlined, l.quickAddShoppingItem, l.phase3),
      (Icons.restaurant_menu_outlined, l.quickAddFoodIdea, l.phase4),
      (Icons.task_alt_outlined, l.quickAddTask, l.phase7),
      (Icons.receipt_long_outlined, l.quickAddReceipt, l.phase5),
      (Icons.payments_outlined, l.quickAddExpense, l.phase5),
      (Icons.kitchen_outlined, l.quickAddInventory, l.phase3),
    ];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (icon, label, phase) in items)
                // Disabled on purpose: these modules are not implemented yet.
                ListTile(
                  enabled: false,
                  leading: Icon(icon),
                  title: Text(label),
                  subtitle: Text(l.comingSoonBody(phase)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
