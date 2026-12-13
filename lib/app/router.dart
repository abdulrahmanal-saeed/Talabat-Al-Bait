import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/presentation/sign_in_page.dart';
import '../features/budget/presentation/budget_page.dart';
import '../features/food/presentation/food_page.dart';
import '../features/home/presentation/home_page.dart';
import '../features/household/presentation/household_page.dart';
import '../features/inventory/presentation/inventory_page.dart';
import '../features/market/presentation/market_page.dart';
import '../features/market/presentation/recurring_page.dart';
import '../features/market/presentation/shopping_mode_page.dart';
import '../features/notifications/notification_inbox.dart';
import '../features/offers/manual_offers_page.dart';
import '../features/our_home/presentation/our_home_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/tasks/household_tasks_page.dart';
import 'shell.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

GoRouter buildRouter({String initialLocation = '/home'}) => GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: initialLocation,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/home', builder: (_, _) => const HomePage())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/market', builder: (_, _) => const MarketPage()),
          ],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/food', builder: (_, _) => const FoodPage())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/budget', builder: (_, _) => const BudgetPage()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/our-home', builder: (_, _) => const OurHomePage()),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/notifications',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, _) => const NotificationInboxPage(),
    ),
    GoRoute(
      path: '/tasks',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, _) => const HouseholdTasksPage(),
    ),
    GoRoute(
      path: '/inventory',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, _) => const InventoryPage(),
    ),
    GoRoute(
      path: '/settings',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, _) => const SettingsPage(),
    ),
    GoRoute(
      path: '/auth',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, _) => const SignInPage(),
    ),
    GoRoute(
      path: '/household',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, _) => const HouseholdPage(),
    ),
    GoRoute(
      path: '/market/offers',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, _) => const ManualOffersPage(),
    ),
    GoRoute(
      path: '/market/recurring',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, _) => const RecurringPage(),
    ),
    GoRoute(
      path: '/market/shopping-mode',
      parentNavigatorKey: rootNavigatorKey,
      builder: (_, _) => const ShoppingModePage(),
    ),
  ],
);
