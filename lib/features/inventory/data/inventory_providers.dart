import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/scoped_database.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../core/sync/household_feed_sync.dart';
import '../domain/inventory_records.dart';
import 'inventory_api.dart';
import 'inventory_repository.dart';

final inventoryRepositoryProvider = Provider<InventoryRepository?>((ref) {
  if (!ref.watch(backendEnabledProvider)) return null;
  final household = ref.watch(activeHouseholdIdProvider);
  final actor = ref.watch(authUserIdProvider).value;
  final db = ref.watch(scopedDatabaseProvider);
  if (household == null || actor == null || db.isLoading || db.value == null) {
    return null;
  }
  final repo = InventoryRepository(
    db.requireValue,
    SupabaseInventoryApi(ref.watch(supabaseClientProvider)),
    household,
    actor,
  );
  ref.onDispose(repo.dispose);
  return repo;
});

final inventorySnapshotProvider = StreamProvider<InventorySnapshot>((ref) {
  final repo = ref.watch(inventoryRepositoryProvider);
  if (repo != null) return repo.watch();
  final db = ref.watch(scopedDatabaseProvider);
  if (db.hasError) return Stream.error(db.error!, db.stackTrace);
  return const Stream.empty();
});

final inventoryAutoSyncProvider = Provider<void>((ref) {
  final repo = ref.watch(inventoryRepositoryProvider);
  if (repo == null) return;
  attachHouseholdFeedSync(
    ref,
    client: ref.watch(supabaseClientProvider),
    table: 'inventory_changes',
    household: repo.household,
    sync: repo.sync,
  );
});
