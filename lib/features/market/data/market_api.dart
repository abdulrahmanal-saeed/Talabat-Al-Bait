import 'market_models.dart';

/// Backend contract for the Market feature. Implemented by
/// SupabaseMarketApi; faked in tests. All writes are idempotent: inserts
/// carry a client-generated id so an outbox retry cannot duplicate a row.
abstract class MarketApi {
  // Products ---------------------------------------------------------------
  Future<List<Product>> fetchProducts(String householdId);
  Future<void> upsertProduct(Product product);

  // Lists ------------------------------------------------------------------
  Future<List<ShoppingList>> fetchLists(String householdId);
  Future<String> createList(ShoppingList list);
  Future<void> renameList(String listId, String name);
  Future<void> setListArchived(String listId, bool archived);

  // Items ------------------------------------------------------------------
  Future<List<ShoppingItem>> fetchItems(String householdId, String listId);
  Future<void> insertItem(ShoppingItem item);
  Future<void> updateItem(
    ShoppingItem item, {
    String? operationId,
    Map<String, dynamic>? patch,
  });
  Future<void> deleteItem(String itemId);

  // Recurring rules ----------------------------------------------------------
  Future<List<RecurringRule>> fetchRecurringRules(String householdId);
  Future<void> upsertRecurringRule(RecurringRule rule);
  Future<void> setRecurringPaused(String ruleId, bool paused);
  Future<void> cancelRecurringRule(String ruleId);
  Future<void> skipRecurringOccurrence(String ruleId, DateTime scheduledFor);

  // Sessions -----------------------------------------------------------------
  Future<ShoppingSession?> fetchActiveSession(String householdId);
  Future<String> startSession(ShoppingSession session);
  Future<void> setSessionStatus(String sessionId, ShoppingSessionStatus status);
  Future<void> finalizeSession(String sessionId);
}
