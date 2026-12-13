import 'dart:convert';

import 'package:file_selector/file_selector.dart' as picker;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../household/data/household_providers.dart';

typedef TaskBackupScope = ({String household, String actor});
typedef TaskBackupJson = Map<String, dynamic>;
const maxTaskBackupBytes = 1500000;

enum BackupGroup {
  tasks('tasks', 'tasks', 'task'),
  recipes('food', 'entries', 'food'),
  meals('meals', 'meals', 'meal'),
  inventory('inventory', 'items', 'inventory'),
  budgets('budgets', 'budgets', 'budget'),
  expenses('expenses', 'expenses', 'expense'),
  receiptPurchases('receipt-purchases', 'purchases', 'receipt_purchase'),
  shoppingBackup('shopping', 'records', 'shopping'),
  trips('trips', 'trips', 'trip'),
  recurring('recurring', 'rules', 'recurring'),
  shopping('shopping-export', 'lists', 'shopping');

  const BackupGroup(this.code, this.records, this.rpc);
  final String code, records, rpc;
  bool get canRestore => this != shopping;
}

TaskBackupJson parseTaskBackup(
  String data,
  String household, {
  BackupGroup group = BackupGroup.tasks,
}) {
  final parsed = jsonDecode(data);
  if (!group.canRestore ||
      parsed is! TaskBackupJson ||
      parsed['format'] != 'talabat-household-${group.code}' ||
      parsed['version'] != 1 ||
      parsed['household_id'] != household ||
      parsed[group.records] is! List ||
      (parsed[group.records] as List).length > 500 ||
      (group == BackupGroup.inventory &&
          (parsed['batches'] is! List ||
              (parsed['batches'] as List).length > 500)) ||
      parsed['signature'] is! String ||
      !RegExp(r'^[0-9a-f]{64}$').hasMatch(parsed['signature'] as String)) {
    throw const FormatException('Invalid household backup');
  }
  return parsed;
}

class TaskBackupPreview {
  TaskBackupPreview(TaskBackupJson data)
    : missing = data['missing'] as int,
      unchanged = data['unchanged'] as int,
      conflicts = data['conflicts'] as int,
      unavailable = data['unavailable'] as int,
      restored = data['restored'] as int,
      token = data['preview'] as String;

  final int missing, unchanged, conflicts, unavailable, restored;
  final String token;
  bool get canRestore => missing > 0 && conflicts == 0 && unavailable == 0;
}

final taskBackupScopeProvider = Provider<TaskBackupScope?>((ref) {
  if (!ref.watch(backendEnabledProvider)) return null;
  final user = ref.watch(authUserIdProvider);
  final membership = ref.watch(membershipProvider);
  final member = membership.value;
  if (user.isLoading ||
      user.hasError ||
      membership.isLoading ||
      membership.hasError ||
      member?.role != 'owner' ||
      user.value == null) {
    return null;
  }
  return (household: member!.id, actor: user.requireValue!);
});

abstract interface class TaskBackupApi {
  Future<TaskBackupJson> export(TaskBackupScope scope);
  Future<TaskBackupPreview> inspect(
    TaskBackupScope scope,
    TaskBackupJson backup, {
    String? token,
  });
}

final taskBackupApiProvider = Provider.family<TaskBackupApi?, BackupGroup>((
  ref,
  group,
) {
  if (ref.watch(taskBackupScopeProvider) == null) return null;
  final client = ref.watch(supabaseClientProvider);
  return _TaskBackupApi(
    (scope) => client.rpc<TaskBackupJson>(
      group == BackupGroup.shopping
          ? 'export_household_shopping_data'
          : 'export_household_${group.rpc}_backup',
      params: {'p_household': scope.household},
    ),
    (scope, backup, token) async {
      if (!group.canRestore) {
        throw const FormatException('This export cannot be restored');
      }
      return TaskBackupPreview(
        await client.rpc<TaskBackupJson>(
          'restore_household_${group.rpc}_backup',
          params: {
            'p_household': scope.household,
            'p_backup': backup,
            'p_preview': token,
          },
        ),
      );
    },
  );
});

class _TaskBackupApi implements TaskBackupApi {
  const _TaskBackupApi(this._export, this._inspect);
  final Future<TaskBackupJson> Function(TaskBackupScope) _export;
  final Future<TaskBackupPreview> Function(
    TaskBackupScope,
    TaskBackupJson,
    String?,
  )
  _inspect;
  @override
  Future<TaskBackupJson> export(TaskBackupScope scope) => _export(scope);
  @override
  Future<TaskBackupPreview> inspect(
    TaskBackupScope scope,
    TaskBackupJson backup, {
    String? token,
  }) => _inspect(scope, backup, token);
}

final taskBackupPickProvider = Provider<Future<String?> Function()>(
  (ref) => () async {
    final file = await picker.openFile(
      acceptedTypeGroups: const [
        picker.XTypeGroup(
          label: 'JSON',
          extensions: ['json'],
          mimeTypes: ['application/json'],
        ),
      ],
    );
    if (file == null) return null;
    if (await file.length() > maxTaskBackupBytes) {
      throw const FormatException('Task backup too large');
    }
    final data = <int>[];
    await for (final bytes in file.openRead()) {
      if (data.length + bytes.length > maxTaskBackupBytes) {
        throw const FormatException('Task backup too large');
      }
      data.addAll(bytes);
    }
    return utf8.decode(data);
  },
);

final taskBackupShareProvider = Provider<Future<void> Function(TaskBackupJson)>(
  (ref) => (backup) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            utf8.encode(jsonEncode(backup)),
            mimeType: 'application/json',
          ),
        ],
        fileNameOverrides: [
          switch (backup['format']) {
            'talabat-household-food' => 'talabat-recipe-backup.json',
            'talabat-household-meals' => 'talabat-meal-backup.json',
            'talabat-household-inventory' => 'talabat-inventory-backup.json',
            'talabat-household-budgets' => 'talabat-budget-backup.json',
            'talabat-household-expenses' => 'talabat-expense-backup.json',
            'talabat-household-receipt-purchases' =>
              'talabat-receipt-purchases.json',
            'talabat-household-shopping' => 'talabat-shopping-backup.json',
            'talabat-household-trips' => 'talabat-trip-backup.json',
            'talabat-household-recurring' => 'talabat-recurring-backup.json',
            'talabat-household-shopping-export' =>
              'talabat-shopping-export.json',
            _ => 'talabat-task-backup.json',
          },
        ],
      ),
    );
  },
);
