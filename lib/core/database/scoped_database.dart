import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../env/app_env.dart';
import '../supabase/supabase_providers.dart';
import 'app_database.dart';

/// Scope used before sign-in and by builds without backend credentials.
const kDeviceLocalScope = 'device_local';

/// One local database file per userId_householdId (PHASE0_AMENDMENTS.md
/// section 3); the anonymous device-local scope is used when signed out.
String dbScopeFor({String? userId, String? householdId}) =>
    (userId != null && householdId != null)
    ? 'user_${userId}_household_$householdId'
    : kDeviceLocalScope;

/// Set from the household feature's membership state by the app listener.
class ActiveHouseholdId extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? id) => state = id;
}

final activeHouseholdIdProvider = NotifierProvider<ActiveHouseholdId, String?>(
  ActiveHouseholdId.new,
);

/// Which local database file is active right now.
final dbScopeProvider = Provider<String>((ref) {
  if (!AppEnv.backendConfigured) return kDeviceLocalScope;
  return dbScopeFor(
    userId: ref.watch(authUserIdProvider).value,
    householdId: ref.watch(activeHouseholdIdProvider),
  );
});

/// Opens (and caches per scope) the local database. When the scope changes
/// (login/logout) the old file's handle is closed and a new one opened; the
/// old scope's file is wiped on sign-out by the auth repository.
final scopedDatabaseProvider = FutureProvider<AppDatabase>((ref) async {
  final scope = ref.watch(dbScopeProvider);
  final db = await openScopedDatabase(scope);
  ref.onDispose(db.close);
  return db;
});
