import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../household/data/supabase_household_api.dart'
    show mapPostgrestError;
import '../domain/food_models.dart';

class FoodChange {
  const FoodChange(this.cursor, this.entity, this.recordId, this.payload);

  final int cursor;
  final String entity;
  final String recordId;
  final FoodJson? payload;
}

abstract interface class FoodApi {
  Future<void> apply(
    String household,
    String operation,
    String action,
    FoodJson data,
  );

  Future<List<FoodChange>> changes(String household, int after);
}

class SupabaseFoodApi implements FoodApi {
  SupabaseFoodApi(this.client);

  static const pageSize = 100;
  final SupabaseClient client;

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on PostgrestException catch (error) {
      throw mapPostgrestError(error);
    } on SocketException {
      throw const NetworkFailure();
    }
  }

  @override
  Future<void> apply(
    String household,
    String operation,
    String action,
    FoodJson data,
  ) async {
    try {
      await client.rpc(
        'apply_food_command',
        params: {
          'p_household': household,
          'p_operation': operation,
          'p_action': action,
          'p_data': data,
        },
      );
    } on PostgrestException catch (error) {
      // Only explicit command rejections allow local discard. HTTP, auth and
      // unknown outcomes retain the original command for safe idempotent retry.
      final reason = switch (error.code) {
        '22023' || '22P02' || '23502' || '23514' => 'food_rejected_invalid',
        '23503' || '23505' => 'food_rejected_conflict',
        _ => null,
      };
      if (reason != null) throw BackendFailure(reason);
      throw const NetworkFailure();
    } on SocketException {
      throw const NetworkFailure();
    }
  }

  @override
  Future<List<FoodChange>> changes(String household, int after) =>
      _guard(() async {
        final rows = await client
            .from('food_changes')
            .select('id,entity,record_id,payload')
            .eq('household_id', household)
            .gt('id', after)
            .order('id', ascending: true)
            .limit(pageSize);
        return [
          for (final row in rows)
            FoodChange(
              row['id'] as int,
              row['entity'] as String,
              row['record_id'] as String,
              row['payload'] as FoodJson?,
            ),
        ];
      });
}
