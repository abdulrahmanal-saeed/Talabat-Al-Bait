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

final productsProvider = StreamProvider<List<Product>>((ref) {
  final hid = ref.watch(householdIdProvider);
  if (hid == null) return Stream.value(const <Product>[]);
  return ref.watch(marketRepositoryProvider).watchProducts(hid);
});
