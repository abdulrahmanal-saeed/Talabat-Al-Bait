import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/finance_records.dart';

class FinanceChange {
  const FinanceChange(this.id, this.record);

  final int id;
  final FinanceRecord record;
}

abstract interface class FinanceApi {
  Future<void> submit(String function, FinanceJson parameters);
  Future<List<FinanceChange>> changes(String household, int after);
}

class SupabaseFinanceApi implements FinanceApi {
  const SupabaseFinanceApi(this.client);

  final SupabaseClient client;

  @override
  Future<void> submit(String function, FinanceJson parameters) async {
    try {
      await client.rpc(function, params: parameters);
    } on PostgrestException catch (error) {
      final reason = switch (error.code) {
        '22023' || '22P02' || '23502' || '23514' => 'finance_rejected_invalid',
        '23503' || '23505' => 'finance_rejected_conflict',
        _ => null,
      };
      if (reason != null) throw BackendFailure(reason);
      throw const NetworkFailure();
    }
  }

  @override
  Future<List<FinanceChange>> changes(String household, int after) async {
    final rows = await client
        .from('finance_changes')
        .select('id,entity,record_id,payload')
        .eq('household_id', household)
        .gt('id', after)
        .order('id', ascending: true)
        .limit(100);
    return rows.map((row) {
      final type = FinanceEntity.values.byName(row['entity'] as String);
      final details = Map<String, dynamic>.of(row['payload'] as FinanceJson);
      final amount = details.remove(type.amountField) as int;
      return FinanceChange(
        row['id'] as int,
        FinanceRecord(type, row['record_id'] as String, amount, details),
      );
    }).toList();
  }
}
