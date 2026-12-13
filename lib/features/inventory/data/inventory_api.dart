import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/inventory_records.dart';

class InventoryChange {
  const InventoryChange(this.id, this.entity, this.recordId, this.details);
  final int id;
  final String entity;
  final String recordId;
  final InventoryJson details;
}

abstract interface class InventoryApi {
  Future<void> submit(String function, InventoryJson parameters);
  Future<List<InventoryChange>> changes(String household, int after);
  Future<List<InventoryMovement>> movements(String household, String item);
}

class SupabaseInventoryApi implements InventoryApi {
  const SupabaseInventoryApi(this.client);
  final SupabaseClient client;

  @override
  Future<void> submit(String function, InventoryJson parameters) async {
    try {
      await client.rpc(function, params: parameters);
    } on PostgrestException catch (error) {
      final reason = switch ((error.code, error.message)) {
        ('40001', 'stock has changed; review the current batch') => 'stale',
        ('23505', 'receipt_inventory_already_imported') => 'imported',
        ('23505', _) => 'duplicate',
        ('22023' || '22P02' || '23502' || '23514' || '22007' || '22008', _) =>
          'invalid',
        _ => null,
      };
      if (reason != null) throw BackendFailure(reason);
      throw const NetworkFailure();
    }
  }

  @override
  Future<List<InventoryMovement>> movements(
    String household,
    String item,
  ) async {
    final rows = await client.rpc<List<dynamic>>(
      'inventory_item_movements',
      params: {'p_household': household, 'p_item': item},
    );
    return [
      for (final row in rows.cast<InventoryJson>())
        InventoryMovement.fromJson(row),
    ];
  }

  @override
  Future<List<InventoryChange>> changes(String household, int after) async {
    final rows = await client
        .from('inventory_changes')
        .select('id,entity,record_id,payload')
        .eq('household_id', household)
        .gt('id', after)
        .order('id', ascending: true)
        .limit(100);
    return [
      for (final row in rows)
        InventoryChange(
          row['id'] as int,
          row['entity'] as String,
          row['record_id'] as String,
          row['payload'] as InventoryJson,
        ),
    ];
  }
}
