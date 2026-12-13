import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../l10n/app_localizations.dart';
import '../data/task_backup.dart';

class TaskBackupPage extends ConsumerStatefulWidget {
  const TaskBackupPage({super.key, required this.scope});
  final TaskBackupScope scope;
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
    final api = ref.read(taskBackupApiProvider);
    if (!_current || api == null || _busy) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await action(api, l);
    } on FormatException {
      _message(l.taskBackupInvalid);
    } on PostgrestException catch (error) {
      _message(switch (error.code) {
        '22023' => l.taskBackupInvalid,
        '40001' => l.taskBackupStale,
        _ => l.taskBackupUnavailable,
      });
    } catch (_) {
      _message(l.taskBackupUnavailable);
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
      l.taskBackupExport,
      Text(l.taskBackupPrivacy),
      l.reportCsvChooseApp,
    );
    if (!approve || !_current) return;
    final backup = await api.export(widget.scope);
    if (_current) await ref.read(taskBackupShareProvider)(backup);
  });

  void _restore() => _run((api, l) async {
    final data = await ref.read(taskBackupPickProvider)();
    if (data == null || !_current) return;
    final backup = parseTaskBackup(data, widget.scope.household);
    final check = await api.inspect(widget.scope, backup);
    if (!_current) return;
    final approve = await _confirm(
      l.taskBackupPreview,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.taskBackupPreviewScope),
          const SizedBox(height: 8),
          Text(l.taskBackupPreviewMissing(check.missing)),
          Text(l.taskBackupPreviewUnchanged(check.unchanged)),
          Text(l.taskBackupPreviewConflicts(check.conflicts)),
          Text(l.taskBackupPreviewUnavailable(check.unavailable)),
          if (check.conflicts > 0 || check.unavailable > 0)
            Text(l.taskBackupBlocked),
        ],
      ),
      check.canRestore ? l.taskBackupRestoreConfirm : null,
    );
    if (!approve || !_current) return;
    final result = await api.inspect(widget.scope, backup, token: check.token);
    if (!_current) return;
    _message(l.taskBackupRestored(result.restored));
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final permitted = ref.watch(taskBackupScopeProvider) == widget.scope;
    return Scaffold(
      appBar: AppBar(title: Text(l.taskBackupTitle)),
      body: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
        child: !permitted
            ? Text(l.taskBackupUnavailable)
            : ListView(
                children: [
                  Text(l.taskBackupScopeLabel),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _export,
                    icon: const Icon(Icons.ios_share),
                    label: Text(l.taskBackupExport),
                  ),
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
