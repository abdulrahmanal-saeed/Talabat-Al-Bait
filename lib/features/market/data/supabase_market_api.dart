import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../household/data/supabase_household_api.dart'
    show mapPostgrestError;
import 'market_api.dart';
import 'market_models.dart';

double? _num(Object? v) => v == null ? null : (v as num).toDouble();

DateTime _ts(Object v) => DateTime.parse(v as String).toUtc();
DateTime? _tsOr(Object? v) =>
    v == null ? null : DateTime.parse(v as String).toUtc();

Product _productFromRow(Map<String, dynamic> r) => Product(
  id: r['id'] as String,
  householdId: r['household_id'] as String,
  name: r['name'] as String,
  category: r['category'] as String?,
  defaultUnit: r['default_unit'] as String?,
  brand: r['brand'] as String?,
  store: r['store'] as String?,
  estimatedPrice: _num(r['estimated_price']),
  lastPrice: _num(r['last_price']),
  barcode: r['barcode'] as String?,
  imageUrl: r['image_url'] as String?,
  timesPurchased: (r['times_purchased'] as num?)?.toInt() ?? 0,
  createdBy: r['created_by'] as String,
  createdAt: _ts(r['created_at']!),
  updatedAt: _ts(r['updated_at']!),
);

ShoppingList _listFromRow(Map<String, dynamic> r) => ShoppingList(
  id: r['id'] as String,
  householdId: r['household_id'] as String,
  name: r['name'] as String,
  isArchived: r['is_archived'] as bool? ?? false,
  createdBy: r['created_by'] as String,
  createdAt: _ts(r['created_at']!),
  updatedAt: _ts(r['updated_at']!),
);

ShoppingItem _itemFromRow(Map<String, dynamic> r) => ShoppingItem(
  id: r['id'] as String,
  householdId: r['household_id'] as String,
  listId: r['list_id'] as String,
  productId: r['product_id'] as String?,
  recurringRuleId: r['recurring_rule_id'] as String?,
  name: r['name'] as String,
  category: r['category'] as String?,
  quantity: _num(r['quantity']) ?? 1,
  unit: r['unit'] as String?,
  brand: r['brand'] as String?,
  store: r['store'] as String?,
  estimatedPrice: _num(r['estimated_price']),
  actualPrice: _num(r['actual_price']),
  notes: r['notes'] as String?,
  priority: r['priority'] == 'urgent'
      ? ShoppingPriority.urgent
      : ShoppingPriority.normal,
  status: r['status'] == 'purchased'
      ? ShoppingItemStatus.purchased
      : ShoppingItemStatus.pending,
  sortOrder: (r['sort_order'] as num?)?.toInt() ?? 0,
  requestedBy: r['requested_by'] as String,
  purchasedBy: r['purchased_by'] as String?,
  purchasedAt: _tsOr(r['purchased_at']),
  createdAt: _ts(r['created_at']!),
  updatedAt: _ts(r['updated_at']!),
);

RecurringFrequency _frequencyFrom(String v) => switch (v) {
  'interval' => RecurringFrequency.interval,
  'weekly' => RecurringFrequency.weekly,
  'weekdays' => RecurringFrequency.weekdays,
  'monthly' => RecurringFrequency.monthly,
  'specific_dates' => RecurringFrequency.specificDates,
  _ => RecurringFrequency.daily,
};

String _frequencyTo(RecurringFrequency f) => switch (f) {
  RecurringFrequency.daily => 'daily',
  RecurringFrequency.interval => 'interval',
  RecurringFrequency.weekly => 'weekly',
  RecurringFrequency.weekdays => 'weekdays',
  RecurringFrequency.monthly => 'monthly',
  RecurringFrequency.specificDates => 'specific_dates',
};

RecurringRule _ruleFromRow(Map<String, dynamic> r) => RecurringRule(
  id: r['id'] as String,
  householdId: r['household_id'] as String,
  productId: r['product_id'] as String?,
  name: r['name'] as String,
  category: r['category'] as String?,
  quantity: _num(r['quantity']) ?? 1,
  unit: r['unit'] as String?,
  brand: r['brand'] as String?,
  store: r['store'] as String?,
  estimatedCost: _num(r['estimated_cost']),
  frequency: _frequencyFrom(r['frequency'] as String),
  intervalDays: (r['interval_days'] as num?)?.toInt(),
  weekdays: (r['weekdays'] as List<dynamic>?)?.cast<int>(),
  specificDates: (r['specific_dates'] as List<dynamic>?)
      ?.map((d) => DateTime.parse(d as String))
      .toList(),
  nextRunAt: _tsOr(r['next_run_at']),
  autoAdd: r['auto_add'] as bool? ?? false,
  paused: r['paused'] as bool? ?? false,
  active: r['active'] as bool? ?? true,
  createdBy: r['created_by'] as String,
  createdAt: _ts(r['created_at']!),
  updatedAt: _ts(r['updated_at']!),
);

ShoppingSession _sessionFromRow(Map<String, dynamic> r) => ShoppingSession(
  id: r['id'] as String,
  householdId: r['household_id'] as String,
  listId: r['list_id'] as String?,
  store: r['store'] as String?,
  tripBudget: _num(r['trip_budget']),
  status: switch (r['status']) {
    'paused' => ShoppingSessionStatus.paused,
    'completed' => ShoppingSessionStatus.completed,
    _ => ShoppingSessionStatus.active,
  },
  actualTotal: _num(r['actual_total']) ?? 0,
  receiptId: r['receipt_id'] as String?,
  startedBy: r['started_by'] as String,
  startedAt: _ts(r['started_at']!),
  endedAt: _tsOr(r['ended_at']),
  createdAt: _ts(r['created_at']!),
  updatedAt: _ts(r['updated_at']!),
);

class SupabaseMarketApi implements MarketApi {
  SupabaseMarketApi(this._client);
  final SupabaseClient _client;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on PostgrestException catch (e) {
      throw mapPostgrestError(e);
    } on SocketException {
      throw const NetworkFailure();
    }
  }

  @override
  Future<List<Product>> fetchProducts(String householdId) => _guard(() async {
    final rows = await _client
        .from('products')
        .select()
        .eq('household_id', householdId)
        .order('name');
    return [for (final r in rows) _productFromRow(r)];
  });

  @override
  Future<void> upsertProduct(Product p) => _guard(() async {
    await _client.from('products').upsert({
      'id': p.id,
      'household_id': p.householdId,
      'name': p.name,
      'category': p.category,
      'default_unit': p.defaultUnit,
      'brand': p.brand,
      'store': p.store,
      'estimated_price': p.estimatedPrice,
      'last_price': p.lastPrice,
      'barcode': p.barcode,
      'image_url': p.imageUrl,
      'times_purchased': p.timesPurchased,
      'created_by': p.createdBy,
    });
  });

  @override
  Future<List<ShoppingList>> fetchLists(String householdId) => _guard(() async {
    final rows = await _client
        .from('shopping_lists')
        .select()
        .eq('household_id', householdId)
        .order('created_at');
    return [for (final r in rows) _listFromRow(r)];
  });

  @override
  Future<String> createList(ShoppingList list) => _guard(() async {
    await _client.from('shopping_lists').upsert({
      'id': list.id,
      'household_id': list.householdId,
      'name': list.name,
      'created_by': list.createdBy,
    }, ignoreDuplicates: true);
    return list.id;
  });

  @override
  Future<void> renameList(String listId, String name) => _guard(() async {
    await _client
        .from('shopping_lists')
        .update({'name': name})
        .eq('id', listId);
  });

  @override
  Future<void> setListArchived(String listId, bool archived) =>
      _guard(() async {
        await _client
            .from('shopping_lists')
            .update({'is_archived': archived})
            .eq('id', listId);
      });

  @override
  Future<List<ShoppingItem>> fetchItems(String householdId, String listId) =>
      _guard(() async {
        final rows = await _client
            .from('shopping_items')
            .select()
            .eq('household_id', householdId)
            .eq('list_id', listId)
            .order('sort_order')
            .order('created_at');
        return [for (final r in rows) _itemFromRow(r)];
      });

  Map<String, dynamic> _itemToRow(ShoppingItem i) => {
    'id': i.id,
    'household_id': i.householdId,
    'list_id': i.listId,
    'product_id': i.productId,
    'recurring_rule_id': i.recurringRuleId,
    'name': i.name,
    'category': i.category,
    'quantity': i.quantity,
    'unit': i.unit,
    'brand': i.brand,
    'store': i.store,
    'estimated_price': i.estimatedPrice,
    'actual_price': i.actualPrice,
    'notes': i.notes,
    'priority': i.priority == ShoppingPriority.urgent ? 'urgent' : 'normal',
    'status': i.status == ShoppingItemStatus.purchased
        ? 'purchased'
        : 'pending',
    'sort_order': i.sortOrder,
    'requested_by': i.requestedBy,
    'purchased_by': i.purchasedBy,
    'purchased_at': i.purchasedAt?.toIso8601String(),
  };

  @override
  Future<void> insertItem(ShoppingItem item) => _guard(() async {
    await _client
        .from('shopping_items')
        .upsert(_itemToRow(item), ignoreDuplicates: true);
  });

  @override
  Future<void> updateItem(
    ShoppingItem item, {
    String? operationId,
    Map<String, dynamic>? patch,
  }) => _guard(() async {
    if (operationId == null || patch == null) {
      throw ArgumentError('Item edits require a stable operation id and patch');
    }
    await _client.rpc(
      'apply_shopping_item_patch',
      params: {
        'p_item': item.id,
        'p_operation_id': operationId,
        'p_patch': patch,
      },
    );
  });

  @override
  Future<void> deleteItem(String itemId) => _guard(() async {
    await _client.from('shopping_items').delete().eq('id', itemId);
  });

  @override
  Future<List<RecurringRule>> fetchRecurringRules(String householdId) =>
      _guard(() async {
        final rows = await _client
            .from('recurring_rules')
            .select()
            .eq('household_id', householdId)
            .order('created_at');
        return [for (final r in rows) _ruleFromRow(r)];
      });

  @override
  Future<void> upsertRecurringRule(RecurringRule rule) => _guard(() async {
    await _client.from('recurring_rules').upsert({
      'id': rule.id,
      'household_id': rule.householdId,
      'product_id': rule.productId,
      'name': rule.name,
      'category': rule.category,
      'quantity': rule.quantity,
      'unit': rule.unit,
      'brand': rule.brand,
      'store': rule.store,
      'estimated_cost': rule.estimatedCost,
      'frequency': _frequencyTo(rule.frequency),
      'interval_days': rule.intervalDays,
      'weekdays': rule.weekdays,
      'specific_dates': rule.specificDates
          ?.map((d) => d.toIso8601String().substring(0, 10))
          .toList(),
      'next_run_at': rule.nextRunAt?.toIso8601String(),
      'auto_add': rule.autoAdd,
      'paused': rule.paused,
      'active': rule.active,
      'created_by': rule.createdBy,
    });
  });

  @override
  Future<void> setRecurringPaused(String ruleId, bool paused) =>
      _guard(() async {
        await _client
            .from('recurring_rules')
            .update({'paused': paused})
            .eq('id', ruleId);
      });

  @override
  Future<void> cancelRecurringRule(String ruleId) => _guard(() async {
    await _client
        .from('recurring_rules')
        .update({'active': false})
        .eq('id', ruleId);
  });

  @override
  Future<void> skipRecurringOccurrence(String ruleId, DateTime scheduledFor) =>
      _guard(() async {
        await _client.rpc(
          'skip_recurring_occurrence',
          params: {
            'p_rule': ruleId,
            'p_scheduled_for': scheduledFor.toUtc().toIso8601String(),
          },
        );
      });

  @override
  Future<ShoppingSession?> fetchActiveSession(String householdId) =>
      _guard(() async {
        final row = await _client
            .from('shopping_sessions')
            .select()
            .eq('household_id', householdId)
            .inFilter('status', ['active', 'paused'])
            .maybeSingle();
        return row == null ? null : _sessionFromRow(row);
      });

  @override
  Future<String> startSession(ShoppingSession s) => _guard(() async {
    await _client.from('shopping_sessions').upsert({
      'id': s.id,
      'household_id': s.householdId,
      'list_id': s.listId,
      'store': s.store,
      'trip_budget': s.tripBudget,
      'started_by': s.startedBy,
    }, ignoreDuplicates: true);
    return s.id;
  });

  @override
  Future<void> setSessionStatus(
    String sessionId,
    ShoppingSessionStatus status,
  ) => _guard(() async {
    await _client
        .from('shopping_sessions')
        .update({
          'status': switch (status) {
            ShoppingSessionStatus.active => 'active',
            ShoppingSessionStatus.paused => 'paused',
            ShoppingSessionStatus.completed => 'completed',
          },
        })
        .eq('id', sessionId);
  });

  @override
  Future<void> finalizeSession(String sessionId) => _guard(() async {
    await _client.rpc(
      'finalize_shopping_session',
      params: {'p_session': sessionId},
    );
  });
}
