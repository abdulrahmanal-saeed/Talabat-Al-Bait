import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/scoped_database.dart';
import '../../core/supabase/supabase_providers.dart';
import '../../core/sync/household_feed_sync.dart';
import '../household/data/household_api.dart';
import '../household/data/household_providers.dart';
import 'task_repository.dart';

final taskRepositoryProvider = Provider<TaskRepository?>((ref) {
  if (!ref.watch(backendEnabledProvider)) return null;
  final household = ref.watch(activeHouseholdIdProvider);
  final actor = ref.watch(authUserIdProvider).value;
  final db = ref.watch(scopedDatabaseProvider);
  if (household == null || actor == null || db.isLoading || db.value == null) {
    return null;
  }
  final repo = TaskRepository(
    db.requireValue,
    SupabaseTaskApi(ref.watch(supabaseClientProvider)),
    household,
    actor,
  );
  ref.onDispose(repo.dispose);
  return repo;
});

final taskSnapshotProvider = StreamProvider<TaskSnapshot>((ref) {
  final repo = ref.watch(taskRepositoryProvider);
  return repo?.watch() ?? const Stream.empty();
});

final taskAutoSyncProvider = Provider<void>((ref) {
  final repo = ref.watch(taskRepositoryProvider);
  if (repo == null) return;
  attachHouseholdFeedSync(
    ref,
    client: ref.watch(supabaseClientProvider),
    table: 'household_task_changes',
    household: repo.household,
    sync: repo.sync,
  );
});

final taskMembersProvider = FutureProvider.autoDispose
    .family<List<HouseholdMember>, String>((ref, household) async {
      final api = ref.watch(householdApiProvider);
      if (ref.watch(membershipProvider).value?.id != household || api == null) {
        throw StateError('Task membership unavailable');
      }
      return api.fetchMembers(household);
    });
