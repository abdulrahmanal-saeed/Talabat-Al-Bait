import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/scoped_database.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../core/sync/household_feed_sync.dart';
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

final confirmedMealsProvider = StreamProvider.autoDispose<List<PlannedMeal>>((
  ref,
) {
  final repo = ref.watch(foodRepositoryProvider);
  return repo?.watchConfirmedMeals() ?? const Stream.empty();
});

final confirmedFoodEntriesProvider =
    StreamProvider.autoDispose<Map<String, FoodEntry>>((ref) {
      return ref.watch(foodRepositoryProvider)?.watchConfirmedEntries() ??
          const Stream.empty();
    });

final confirmedFavoriteIdsProvider = StreamProvider.autoDispose<Set<String>>((
  ref,
) {
  final repo = ref.watch(foodRepositoryProvider);
  return repo?.watchConfirmedFavoriteIds() ?? const Stream.empty();
});

final foodAutoSyncProvider = Provider<void>((ref) {
  if (!ref.watch(backendEnabledProvider)) return;
  final repo = ref.watch(foodRepositoryProvider);
  if (repo == null) return;
  attachHouseholdFeedSync(
    ref,
    client: ref.watch(supabaseClientProvider),
    table: 'food_changes',
    household: repo.household,
    sync: repo.sync,
  );
});
