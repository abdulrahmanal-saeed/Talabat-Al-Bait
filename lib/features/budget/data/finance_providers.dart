import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/scoped_database.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../core/sync/household_feed_sync.dart';
import '../../market/data/market_providers.dart';
import '../domain/finance_records.dart';
import 'finance_api.dart';
import 'finance_repository.dart';

final financeRepositoryProvider = Provider<FinanceRepository?>((ref) {
  final database = ref.watch(scopedDatabaseProvider);
  if (database.isLoading || database.value == null) return null;
  final online = ref.watch(backendEnabledProvider);
  final household = ref.watch(activeHouseholdIdProvider);
  final actor = ref.watch(authUserIdProvider).value;
  if (online && (household == null || actor == null)) return null;
  final market = online ? ref.watch(marketRepositoryProvider) : null;
  final repository = FinanceRepository(
    database.requireValue,
    online ? SupabaseFinanceApi(ref.watch(supabaseClientProvider)) : null,
    household ?? kDeviceLocalScope,
    actor ?? kDeviceLocalScope,
    prepareCheckout: market?.prepareCheckout,
    refreshCheckout: market == null ? null : () => market.refresh(household!),
  );
  ref.onDispose(repository.dispose);
  return repository;
});

final financeSnapshotProvider = StreamProvider<FinanceSnapshot>((ref) {
  final repo = ref.watch(financeRepositoryProvider);
  if (repo != null) return repo.watch();
  final database = ref.watch(scopedDatabaseProvider);
  if (database.hasError) {
    return Stream.error(database.error!, database.stackTrace);
  }
  return const Stream.empty();
});

final financeAutoSyncProvider = Provider<void>((ref) {
  if (!ref.watch(backendEnabledProvider)) return;
  final repo = ref.watch(financeRepositoryProvider);
  if (repo == null) return;
  attachHouseholdFeedSync(
    ref,
    client: ref.watch(supabaseClientProvider),
    table: 'finance_changes',
    household: repo.household,
    sync: repo.sync,
  );
});
