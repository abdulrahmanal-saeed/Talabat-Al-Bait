import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../l10n/app_localizations.dart';
import '../data/task_backup.dart';

class TaskBackupPage extends ConsumerStatefulWidget {
  const TaskBackupPage({
    super.key,
    required this.scope,
    this.group = BackupGroup.tasks,
  });
  final TaskBackupScope scope;
  final BackupGroup group;
  @override
  ConsumerState<TaskBackupPage> createState() => _TaskBackupPageState();
}

class _TaskBackupPageState extends ConsumerState<TaskBackupPage> {
  bool _busy = false;
  bool get _current =>
      mounted && ref.read(taskBackupScopeProvider) == widget.scope;

  Future<void> _run(
    Future<void> Function(TaskBackupApi, AppLocalizations) action,
  ) async {
    final api = ref.read(taskBackupApiProvider(widget.group));
    if (!_current || api == null || _busy) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await action(api, l);
    } on FormatException {
      _message((switch (widget.group) {
        BackupGroup.tasks => l.taskBackupInvalid,
        BackupGroup.recipes => l.recipeBackupInvalid,
        BackupGroup.meals => l.mealBackupInvalid,
        BackupGroup.inventory => l.inventoryBackupInvalid,
        BackupGroup.budgets => l.budgetBackupInvalid,
        BackupGroup.expenses => l.expenseBackupInvalid,
        BackupGroup.receiptPurchases => l.receiptPurchaseBackupInvalid,
        BackupGroup.shoppingBackup => l.shoppingBackupInvalid,
        BackupGroup.trips => l.tripBackupInvalid,
        BackupGroup.recurring => l.recurringBackupInvalid,
        BackupGroup.shopping => l.shoppingExportUnavailable,
      }));
    } on PostgrestException catch (error) {
      _message(switch (error.code) {
        '22023' => (switch (widget.group) {
          BackupGroup.tasks => l.taskBackupInvalid,
          BackupGroup.recipes => l.recipeBackupInvalid,
          BackupGroup.meals => l.mealBackupInvalid,
          BackupGroup.inventory => l.inventoryBackupInvalid,
          BackupGroup.budgets => l.budgetBackupInvalid,
          BackupGroup.expenses => l.expenseBackupInvalid,
          BackupGroup.receiptPurchases => l.receiptPurchaseBackupInvalid,
          BackupGroup.shoppingBackup => l.shoppingBackupInvalid,
          BackupGroup.trips => l.tripBackupInvalid,
          BackupGroup.recurring => l.recurringBackupInvalid,
          BackupGroup.shopping => l.shoppingExportUnavailable,
        }),
        '40001' => (switch (widget.group) {
          BackupGroup.tasks => l.taskBackupStale,
          BackupGroup.recipes => l.recipeBackupStale,
          BackupGroup.meals => l.mealBackupStale,
          BackupGroup.inventory => l.inventoryBackupStale,
          BackupGroup.budgets => l.budgetBackupStale,
          BackupGroup.expenses => l.expenseBackupStale,
          BackupGroup.receiptPurchases => l.receiptPurchaseBackupStale,
          BackupGroup.shoppingBackup => l.shoppingBackupStale,
          BackupGroup.trips => l.tripBackupStale,
          BackupGroup.recurring => l.recurringBackupStale,
          BackupGroup.shopping => l.shoppingExportUnavailable,
        }),
        _ => (switch (widget.group) {
          BackupGroup.tasks => l.taskBackupUnavailable,
          BackupGroup.recipes => l.recipeBackupUnavailable,
          BackupGroup.meals => l.mealBackupUnavailable,
          BackupGroup.inventory => l.inventoryBackupUnavailable,
          BackupGroup.budgets => l.budgetBackupUnavailable,
          BackupGroup.expenses => l.expenseBackupUnavailable,
          BackupGroup.receiptPurchases => l.receiptPurchaseBackupUnavailable,
          BackupGroup.shoppingBackup => l.shoppingBackupUnavailable,
          BackupGroup.trips => l.tripBackupUnavailable,
          BackupGroup.recurring => l.recurringBackupUnavailable,
          BackupGroup.shopping => l.shoppingExportUnavailable,
        }),
      });
    } catch (_) {
      _message((switch (widget.group) {
        BackupGroup.tasks => l.taskBackupUnavailable,
        BackupGroup.recipes => l.recipeBackupUnavailable,
        BackupGroup.meals => l.mealBackupUnavailable,
        BackupGroup.inventory => l.inventoryBackupUnavailable,
        BackupGroup.budgets => l.budgetBackupUnavailable,
        BackupGroup.expenses => l.expenseBackupUnavailable,
        BackupGroup.receiptPurchases => l.receiptPurchaseBackupUnavailable,
        BackupGroup.shoppingBackup => l.shoppingBackupUnavailable,
        BackupGroup.trips => l.tripBackupUnavailable,
        BackupGroup.recurring => l.recurringBackupUnavailable,
        BackupGroup.shopping => l.shoppingExportUnavailable,
      }));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String text) {
    if (!_current) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<bool> _confirm(String title, Widget content, String? confirm) async {
    final l = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(title),
            scrollable: true,
            content: content,
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l.marketCancel),
              ),
              if (confirm != null)
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(confirm),
                ),
            ],
          ),
        ) ==
        true;
  }

  void _export() => _run((api, l) async {
    final approve = await _confirm(
      (switch (widget.group) {
        BackupGroup.tasks => l.taskBackupExport,
        BackupGroup.recipes => l.recipeBackupExport,
        BackupGroup.meals => l.mealBackupExport,
        BackupGroup.inventory => l.inventoryBackupExport,
        BackupGroup.budgets => l.budgetBackupExport,
        BackupGroup.expenses => l.expenseBackupExport,
        BackupGroup.receiptPurchases => l.receiptPurchaseBackupExport,
        BackupGroup.shoppingBackup => l.shoppingBackupExport,
        BackupGroup.trips => l.tripBackupExport,
        BackupGroup.recurring => l.recurringBackupExport,
        BackupGroup.shopping => l.shoppingExportAction,
      }),
      Text((switch (widget.group) {
        BackupGroup.tasks => l.taskBackupPrivacy,
        BackupGroup.recipes => l.recipeBackupPrivacy,
        BackupGroup.meals => l.mealBackupPrivacy,
        BackupGroup.inventory => l.inventoryBackupPrivacy,
        BackupGroup.budgets => l.budgetBackupPrivacy,
        BackupGroup.expenses => l.expenseBackupPrivacy,
        BackupGroup.receiptPurchases => l.receiptPurchaseBackupPrivacy,
        BackupGroup.shoppingBackup => l.shoppingBackupPrivacy,
        BackupGroup.trips => l.tripBackupPrivacy,
        BackupGroup.recurring => l.recurringBackupPrivacy,
        BackupGroup.shopping => l.shoppingExportPrivacy,
      })),
      l.reportCsvChooseApp,
    );
    if (!approve || !_current) return;
    final backup = await api.export(widget.scope);
    if (_current) await ref.read(taskBackupShareProvider)(backup);
  });

  void _restore() => _run((api, l) async {
    if (!widget.group.canRestore) return;
    final data = await ref.read(taskBackupPickProvider)();
    if (data == null || !_current) return;
    final backup = parseTaskBackup(
      data,
      widget.scope.household,
      group: widget.group,
    );
    final check = await api.inspect(widget.scope, backup);
    if (!_current) return;
    final approve = await _confirm(
      (switch (widget.group) {
        BackupGroup.tasks => l.taskBackupPreview,
        BackupGroup.recipes => l.recipeBackupPreview,
        BackupGroup.meals => l.mealBackupPreview,
        BackupGroup.inventory => l.inventoryBackupPreview,
        BackupGroup.budgets => l.budgetBackupPreview,
        BackupGroup.expenses => l.expenseBackupPreview,
        BackupGroup.receiptPurchases => l.receiptPurchaseBackupPreview,
        BackupGroup.shoppingBackup => l.shoppingBackupPreview,
        BackupGroup.trips => l.tripBackupPreview,
        BackupGroup.recurring => l.recurringBackupPreview,
        BackupGroup.shopping => l.receiptPurchaseBackupPreview,
      }),
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.taskBackupPreviewScope),
          const SizedBox(height: 8),
          Text(
            (switch (widget.group) {
              BackupGroup.tasks => l.taskBackupPreviewMissing,
              BackupGroup.recipes => l.recipeBackupMissing,
              BackupGroup.meals => l.mealBackupMissing,
              BackupGroup.inventory => l.inventoryBackupMissing,
              BackupGroup.budgets => l.budgetBackupMissing,
              BackupGroup.expenses => l.expenseBackupMissing,
              BackupGroup.receiptPurchases => l.receiptPurchaseBackupMissing,
              BackupGroup.shoppingBackup => l.shoppingBackupMissing,
              BackupGroup.trips => l.tripBackupMissing,
              BackupGroup.recurring => l.recurringBackupMissing,
              BackupGroup.shopping => l.receiptPurchaseBackupMissing,
            })(check.missing),
          ),
          Text(
            (switch (widget.group) {
              BackupGroup.tasks => l.taskBackupPreviewUnchanged,
              BackupGroup.recipes => l.recipeBackupUnchanged,
              BackupGroup.meals => l.mealBackupUnchanged,
              BackupGroup.inventory => l.inventoryBackupUnchanged,
              BackupGroup.budgets => l.budgetBackupUnchanged,
              BackupGroup.expenses => l.expenseBackupUnchanged,
              BackupGroup.receiptPurchases => l.receiptPurchaseBackupUnchanged,
              BackupGroup.shoppingBackup => l.shoppingBackupUnchanged,
              BackupGroup.trips => l.tripBackupUnchanged,
              BackupGroup.recurring => l.recurringBackupUnchanged,
              BackupGroup.shopping => l.receiptPurchaseBackupUnchanged,
            })(check.unchanged),
          ),
          Text(
            (switch (widget.group) {
              BackupGroup.meals => l.mealBackupConflicts,
              BackupGroup.inventory => l.inventoryBackupConflicts,
              BackupGroup.budgets => l.budgetBackupConflicts,
              BackupGroup.expenses => l.expenseBackupConflicts,
              BackupGroup.receiptPurchases => l.receiptPurchaseBackupConflicts,
              BackupGroup.shoppingBackup => l.shoppingBackupConflicts,
              BackupGroup.trips => l.tripBackupConflicts,
              BackupGroup.recurring => l.recurringBackupConflicts,
              BackupGroup.shopping => l.receiptPurchaseBackupConflicts,
              _ => l.taskBackupPreviewConflicts,
            })(check.conflicts),
          ),
          Text(
            (widget.group == BackupGroup.inventory
                ? l.inventoryBackupUnresolved
                : l.taskBackupPreviewUnavailable)(check.unavailable),
          ),
          if (check.conflicts > 0 || check.unavailable > 0)
            Text((switch (widget.group) {
              BackupGroup.tasks => l.taskBackupBlocked,
              BackupGroup.recipes => l.recipeBackupBlocked,
              BackupGroup.meals => l.mealBackupBlocked,
              BackupGroup.inventory => l.inventoryBackupBlocked,
              BackupGroup.budgets => l.budgetBackupBlocked,
              BackupGroup.expenses => l.expenseBackupBlocked,
              BackupGroup.receiptPurchases => l.receiptPurchaseBackupBlocked,
              BackupGroup.shoppingBackup => l.shoppingBackupBlocked,
              BackupGroup.trips => l.tripBackupBlocked,
              BackupGroup.recurring => l.recurringBackupBlocked,
              BackupGroup.shopping => l.receiptPurchaseBackupBlocked,
            })),
        ],
      ),
      check.canRestore
          ? (switch (widget.group) {
              BackupGroup.tasks => l.taskBackupRestoreConfirm,
              BackupGroup.recipes => l.recipeBackupRestore,
              BackupGroup.meals => l.mealBackupRestore,
              BackupGroup.inventory => l.inventoryBackupRestore,
              BackupGroup.budgets => l.budgetBackupRestore,
              BackupGroup.expenses => l.expenseBackupRestore,
              BackupGroup.receiptPurchases => l.receiptPurchaseBackupRestore,
              BackupGroup.shoppingBackup => l.shoppingBackupRestore,
              BackupGroup.trips => l.tripBackupRestore,
              BackupGroup.recurring => l.recurringBackupRestore,
              BackupGroup.shopping => l.receiptPurchaseBackupRestore,
            })
          : null,
    );
    if (!approve || !_current) return;
    final result = await api.inspect(widget.scope, backup, token: check.token);
    if (!_current) return;
    _message(
      (switch (widget.group) {
        BackupGroup.tasks => l.taskBackupRestored,
        BackupGroup.recipes => l.recipeBackupRestored,
        BackupGroup.meals => l.mealBackupRestored,
        BackupGroup.inventory => l.inventoryBackupRestored,
        BackupGroup.budgets => l.budgetBackupRestored,
        BackupGroup.expenses => l.expenseBackupRestored,
        BackupGroup.receiptPurchases => l.receiptPurchaseBackupRestored,
        BackupGroup.shoppingBackup => l.shoppingBackupRestored,
        BackupGroup.trips => l.tripBackupRestored,
        BackupGroup.recurring => l.recurringBackupRestored,
        BackupGroup.shopping => l.receiptPurchaseBackupRestored,
      })(result.restored),
    );
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final permitted = ref.watch(taskBackupScopeProvider) == widget.scope;
    return Scaffold(
      appBar: AppBar(
        title: Text((switch (widget.group) {
          BackupGroup.tasks => l.taskBackupTitle,
          BackupGroup.recipes => l.recipeBackupTitle,
          BackupGroup.meals => l.mealBackupTitle,
          BackupGroup.inventory => l.inventoryBackupTitle,
          BackupGroup.budgets => l.budgetBackupTitle,
          BackupGroup.expenses => l.expenseBackupTitle,
          BackupGroup.receiptPurchases => l.receiptPurchaseBackupTitle,
          BackupGroup.shoppingBackup => l.shoppingBackupTitle,
          BackupGroup.trips => l.tripBackupTitle,
          BackupGroup.recurring => l.recurringBackupTitle,
          BackupGroup.shopping => l.shoppingExportTitle,
        })),
      ),
      body: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
        child: !permitted
            ? Text((switch (widget.group) {
                BackupGroup.tasks => l.taskBackupUnavailable,
                BackupGroup.recipes => l.recipeBackupUnavailable,
                BackupGroup.meals => l.mealBackupUnavailable,
                BackupGroup.inventory => l.inventoryBackupUnavailable,
                BackupGroup.budgets => l.budgetBackupUnavailable,
                BackupGroup.expenses => l.expenseBackupUnavailable,
                BackupGroup.receiptPurchases =>
                  l.receiptPurchaseBackupUnavailable,
                BackupGroup.shoppingBackup => l.shoppingBackupUnavailable,
                BackupGroup.trips => l.tripBackupUnavailable,
                BackupGroup.recurring => l.recurringBackupUnavailable,
                BackupGroup.shopping => l.shoppingExportUnavailable,
              }))
            : ListView(
                children: [
                  Text((switch (widget.group) {
                    BackupGroup.tasks => l.taskBackupScopeLabel,
                    BackupGroup.recipes => l.recipeBackupScope,
                    BackupGroup.meals => l.mealBackupScope,
                    BackupGroup.inventory => l.inventoryBackupScope,
                    BackupGroup.budgets => l.budgetBackupScope,
                    BackupGroup.expenses => l.expenseBackupScope,
                    BackupGroup.receiptPurchases =>
                      l.receiptPurchaseBackupScope,
                    BackupGroup.shoppingBackup => l.shoppingBackupScope,
                    BackupGroup.trips => l.tripBackupScope,
                    BackupGroup.recurring => l.recurringBackupScope,
                    BackupGroup.shopping => l.shoppingExportScope,
                  })),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _export,
                    icon: const Icon(Icons.ios_share),
                    label: Text((switch (widget.group) {
                      BackupGroup.tasks => l.taskBackupExport,
                      BackupGroup.recipes => l.recipeBackupExport,
                      BackupGroup.meals => l.mealBackupExport,
                      BackupGroup.inventory => l.inventoryBackupExport,
                      BackupGroup.budgets => l.budgetBackupExport,
                      BackupGroup.expenses => l.expenseBackupExport,
                      BackupGroup.receiptPurchases =>
                        l.receiptPurchaseBackupExport,
                      BackupGroup.shoppingBackup => l.shoppingBackupExport,
                      BackupGroup.trips => l.tripBackupExport,
                      BackupGroup.recurring => l.recurringBackupExport,
                      BackupGroup.shopping => l.shoppingExportAction,
                    })),
                  ),
                  if (widget.group.canRestore)
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _restore,
                      icon: const Icon(Icons.file_open_outlined),
                      label: Text(l.taskBackupPick),
                    ),
                  if (_busy) const LinearProgressIndicator(),
                ],
              ),
      ),
    );
  }
}
