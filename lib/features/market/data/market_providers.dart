import 'dart:async';
import 'dart:math' as math;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/scoped_database.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../core/sync/sync_providers.dart';
import 'market_api.dart';
import 'market_models.dart';
import 'market_repository.dart';
import 'supabase_market_api.dart';

/// Null when the backend is disabled (local-only mode).
final marketApiProvider = Provider<MarketApi?>((ref) {
  if (!ref.watch(backendEnabledProvider)) return null;
  return SupabaseMarketApi(ref.watch(supabaseClientProvider));
});

final marketRepositoryProvider = Provider<MarketRepository>((ref) {
  return MarketRepository(
    ref.watch(appDatabaseProvider),
    ref.watch(marketApiProvider),
  );
});

/// The household the local database is scoped to (set once membership
/// resolves). Null in signed-out / no-household states.
final householdIdProvider = Provider<String?>((ref) {
  return ref.watch(activeHouseholdIdProvider);
});

final shoppingListsProvider = StreamProvider<List<ShoppingList>>((ref) {
  final hid = ref.watch(householdIdProvider);
  if (hid == null) return Stream.value(const <ShoppingList>[]);
  return ref.watch(marketRepositoryProvider).watchLists(hid);
});

final shoppingItemsProvider = StreamProvider.family<List<ShoppingItem>, String>(
  (ref, listId) {
    return ref.watch(marketRepositoryProvider).watchItems(listId);
  },
);

final recurringRulesProvider = StreamProvider<List<RecurringRule>>((ref) {
  final hid = ref.watch(householdIdProvider);
  if (hid == null) return Stream.value(const <RecurringRule>[]);
  return ref.watch(marketRepositoryProvider).watchRecurringRules(hid);
});

final activeSessionProvider = StreamProvider<ShoppingSession?>((ref) {
  final hid = ref.watch(householdIdProvider);
  if (hid == null) return const Stream.empty();
  return ref.watch(marketRepositoryProvider).watchActiveSession(hid);
});

/// Realtime push (Phase 3): while the Market feature is alive and the
/// backend is reachable, subscribe to Postgres changes for this household's
/// market tables and pull a debounced refresh into Drift on every event.
final marketRealtimeProvider = Provider<void>((ref) {
  final hid = ref.watch(householdIdProvider);
  if (hid == null || !ref.watch(backendEnabledProvider)) return;
  if (ref.watch(scopedDatabaseProvider).value == null) return;
  final client = ref.watch(supabaseClientProvider);
  final repo = ref.watch(marketRepositoryProvider);

  Timer? debounce;
  void scheduleRefresh() {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 800), () {
      repo.refresh(hid).catchError((_) {});
    });
  }

  const tables = [
    'shopping_lists',
    'shopping_items',
    'shopping_sessions',
    'products',
    'recurring_rules',
  ];
  var channel = client.channel('market-$hid');
  for (final table in tables) {
    channel = channel.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: table,
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'household_id',
        value: hid,
      ),
      callback: (_) => scheduleRefresh(),
    );
  }
  channel.subscribe((status, error) {
    if (status == RealtimeSubscribeStatus.subscribed) scheduleRefresh();
  });
  // Supabase Postgres Changes cannot filter DELETE events by household.
  // Reconcile periodically as a privacy-preserving fallback instead of
  // subscribing to unfiltered deletes from all households.
  final reconciliation = Timer.periodic(
    const Duration(seconds: 30),
    (_) => scheduleRefresh(),
  );

  ref.onDispose(() {
    reconciliation.cancel();
    debounce?.cancel();
    client.removeChannel(channel);
  });
});

/// Auto-sync (review round 2, point 8): flushes the outbox and refreshes
/// when the network comes back and when the app resumes, with exponential
/// backoff while ops remain. The pending-op count the SyncStatusBadge shows
/// is the visible sync state. No-op while the backend is off.
final marketAutoSyncProvider = Provider<void>((ref) {
  if (!ref.watch(backendEnabledProvider)) return;
  final hid = ref.watch(householdIdProvider);
  if (hid == null || ref.watch(scopedDatabaseProvider).value == null) return;
  final repo = ref.watch(marketRepositoryProvider);

  var failures = 0;
  var disposed = false;
  var running = false;
  Timer? retry;

  Future<void> attempt() async {
    if (disposed || running) return;
    running = true;
    retry?.cancel();
    retry = null;
    try {
      await repo.flushOutbox();
      if (disposed) return;
      await repo.refresh(hid);
      if (disposed) return;
      final left = await repo.pendingOpsCount();
      if (left == 0) {
        failures = 0;
        return;
      }
    } catch (_) {
      // Scope may have changed or a transient backend error occurred.
    } finally {
      running = false;
    }
    if (disposed) return;
    failures = math.min(failures + 1, 6);
    final secs = math.min(300, 10 * (1 << (failures - 1)));
    retry = Timer(Duration(seconds: secs), attempt);
  }

  final sub = Connectivity().onConnectivityChanged.listen((results) {
    if (results.any((r) => r != ConnectivityResult.none)) {
      failures = 0;
      attempt();
    }
  });
  final lifecycle = AppLifecycleListener(onResume: attempt);
  attempt();

  ref.onDispose(() {
    disposed = true;
    sub.cancel();
    lifecycle.dispose();
    retry?.cancel();
  });
});

final productsProvider = StreamProvider<List<Product>>((ref) {
  final hid = ref.watch(householdIdProvider);
  if (hid == null) return Stream.value(const <Product>[]);
  return ref.watch(marketRepositoryProvider).watchProducts(hid);
});
