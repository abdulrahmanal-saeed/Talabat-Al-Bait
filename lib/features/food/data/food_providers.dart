import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/database/scoped_database.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../domain/food_models.dart';
import 'food_api.dart';
import 'food_repository.dart';

final foodRepositoryProvider = Provider<FoodRepository?>((ref) {
  final database = ref.watch(scopedDatabaseProvider);
  if (database.isLoading || database.value == null) return null;
  final online = ref.watch(backendEnabledProvider);
  final household = ref.watch(activeHouseholdIdProvider);
  final actor = ref.watch(authUserIdProvider).value;
  if (online && (household == null || actor == null)) return null;

  final repo = FoodRepository(
    database.requireValue,
    online ? SupabaseFoodApi(ref.watch(supabaseClientProvider)) : null,
    household ?? kDeviceLocalScope,
    actor ?? kDeviceLocalScope,
  );
  ref.onDispose(repo.dispose);
  return repo;
});

final foodSnapshotProvider = StreamProvider<FoodSnapshot>((ref) {
  final repo = ref.watch(foodRepositoryProvider);
  if (repo != null) return repo.watch();
  final database = ref.watch(scopedDatabaseProvider);
  if (database.hasError) {
    return Stream.error(database.error!, database.stackTrace);
  }
  return const Stream.empty();
});

final foodAutoSyncProvider = Provider<void>((ref) {
  if (!ref.watch(backendEnabledProvider)) return;
  final repo = ref.watch(foodRepositoryProvider);
  if (repo == null) return;
  final client = ref.watch(supabaseClientProvider);

  Timer? refresh;
  void pull() {
    refresh?.cancel();
    refresh = Timer(
      const Duration(milliseconds: 500),
      () => unawaited(repo.sync()),
    );
  }

  final channel = client
      .channel('food-changes-${repo.household}')
      .onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'food_changes',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'household_id',
          value: repo.household,
        ),
        callback: (_) => pull(),
      );
  channel.subscribe((status, _) {
    if (status == RealtimeSubscribeStatus.subscribed) pull();
  });
  final polling = Timer.periodic(const Duration(seconds: 30), (_) => pull());
  final lifecycle = AppLifecycleListener(onResume: pull);
  final connectivity = Connectivity().onConnectivityChanged.listen((results) {
    if (results.any((result) => result != ConnectivityResult.none)) pull();
  });
  pull();
  ref.onDispose(() {
    refresh?.cancel();
    polling.cancel();
    lifecycle.dispose();
    unawaited(connectivity.cancel());
    unawaited(client.removeChannel(channel));
  });
});
