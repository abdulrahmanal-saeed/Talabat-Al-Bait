import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../household/data/household_providers.dart';
import 'task_details_dialog.dart';
import 'task_due.dart';
import 'task_history_dialog.dart';
import 'task_providers.dart';
import 'task_repository.dart';

class HouseholdTasksPage extends ConsumerStatefulWidget {
  const HouseholdTasksPage({super.key});
  @override
  ConsumerState<HouseholdTasksPage> createState() => _HouseholdTasksPageState();
}

class _HouseholdTasksPageState extends ConsumerState<HouseholdTasksPage> {
  bool _working = false;
  bool _dueOnly = false;

  Future<void> _write(
    TaskRepository repo,
    Future<void> Function() action,
  ) async {
    if (!mounted || _working || ref.read(taskRepositoryProvider) != repo) {
      return;
    }
    setState(() => _working = true);
    try {
      await action();
      unawaited(repo.sync());
    } catch (_) {
      if (mounted && ref.read(taskRepositoryProvider) == repo) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorGeneric)),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _newTask(TaskRepository repo) async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => const _TaskTitleDialog(),
    );
    if (title != null) await _write(repo, () => repo.create(title));
  }

  Future<void> _history(TaskRepository repo, HouseholdTask task) async {
    final history = repo.history(task.id);
    await showDialog<void>(
      context: context,
      builder: (_) =>
          TaskHistoryDialog(task: task, repository: repo, history: history),
    );
  }

  Future<void> _edit(TaskRepository repo, HouseholdTask task) async {
    final details = await showDialog<TaskJson>(
      context: context,
      builder: (_) => TaskDetailsDialog(task: task, household: repo.household),
    );
    if (details != null) await _write(repo, () => repo.edit(task, details));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = ref.watch(taskRepositoryProvider);
    final membership = ref.watch(membershipProvider);
    final body = repo == null
        ? Center(
            child: membership.isLoading
                ? const CircularProgressIndicator()
                : Text(l.tasksSetup),
          )
        : ref
              .watch(taskSnapshotProvider)
              .when(
                skipLoadingOnReload: false,
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(child: Text(l.errorGeneric)),
                data: (state) {
                  final visible = _dueOnly
                      ? state.tasks
                            .where(
                              (task) => task.dueOn != null && !task.completed,
                            )
                            .toList()
                      : state.tasks;
                  if (_dueOnly) {
                    visible.sort((a, b) {
                      final day = a.dueOn!.compareTo(b.dueOn!);
                      if (day != 0) return day;
                      final time = (a.dueTime ?? '24:00').compareTo(
                        b.dueTime ?? '24:00',
                      );
                      return time == 0 ? a.id.compareTo(b.id) : time;
                    });
                  }
                  final titles = {
                    for (final task in state.tasks) task.id: task.title,
                  };
                  final inQueue = {
                    for (final pending in state.pending)
                      if (pending.rejection == null) pending.id,
                  };
                  return RefreshIndicator(
                    onRefresh: () async {
                      await repo.sync();
                    },
                    child: ListView(
                      key: ValueKey((repo.actor, repo.household)),
                      padding: const EdgeInsets.all(16),
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: FilledButton.icon(
                            onPressed: _working ? null : () => _newTask(repo),
                            icon: const Icon(Icons.add),
                            label: Text(l.tasksAdd),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(l.tasksSyncNote),
                        if (state.tasks.any((task) => task.dueOn != null) ||
                            _dueOnly)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: FilterChip(
                              label: Text(l.tasksScheduled),
                              selected: _dueOnly,
                              onSelected: (value) =>
                                  setState(() => _dueOnly = value),
                            ),
                          ),
                        if (_dueOnly && visible.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(l.tasksNoScheduled),
                          ),
                        if (!state.synced || state.pending.isNotEmpty)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton(
                              onPressed: () => unawaited(repo.sync()),
                              child: Text(l.tasksSync),
                            ),
                          ),
                        for (final pending in state.pending)
                          Card(
                            child: ListTile(
                              title: Text(
                                pending.title ??
                                    titles[pending.id] ??
                                    l.tasksChange,
                              ),
                              subtitle: Text(switch (pending.rejection) {
                                null => l.tasksPending,
                                '40001' => l.tasksStale,
                                _ => l.tasksRejected,
                              }),
                              trailing: pending.rejection == null
                                  ? null
                                  : IconButton(
                                      tooltip: l.inventoryRemoveDraft,
                                      icon: const Icon(Icons.close),
                                      onPressed: _working
                                          ? null
                                          : () => _write(
                                              repo,
                                              () => repo.dismiss(pending.op),
                                            ),
                                    ),
                            ),
                          ),
                        if (state.tasks.isEmpty && state.pending.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Text(
                              state.synced ? l.tasksEmpty : l.tasksFirstSync,
                            ),
                          ),
                        for (final task in visible)
                          Card(
                            child: Row(
                              children: [
                                Expanded(
                                  child: CheckboxListTile(
                                    key: ValueKey(task.id),
                                    value: task.completed,
                                    title: Text(task.title),
                                    subtitle: Text(
                                      [
                                        task.completed
                                            ? l.tasksCompleted
                                            : l.tasksOpen,
                                        ?task.category,
                                        if (task.repeatRule != null)
                                          repeatLabel(
                                            l,
                                            task.repeatRule,
                                            task.repeatDays,
                                          ),
                                        if (task.dueOn case final due?)
                                          dueLabel(context, due, task.dueTime),
                                        if (task.priority == 'high')
                                          l.tasksHighPriority,
                                        if (task.assignees.isNotEmpty)
                                          l.tasksAssignedCount(
                                            task.assignees.length,
                                          ),
                                      ].join(' · '),
                                    ),
                                    onChanged:
                                        _working || inQueue.contains(task.id)
                                        ? null
                                        : (_) => _write(
                                            repo,
                                            () => repo.toggle(task),
                                          ),
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  tooltip: l.tasksMoreActions,
                                  onSelected: (action) {
                                    if (action == 'history') {
                                      unawaited(_history(repo, task));
                                    }
                                    if (action == 'edit') {
                                      unawaited(_edit(repo, task));
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    PopupMenuItem(
                                      value: 'history',
                                      child: Text(l.tasksHistory),
                                    ),
                                    PopupMenuItem(
                                      value: 'edit',
                                      enabled:
                                          !_working &&
                                          !inQueue.contains(task.id),
                                      child: Text(l.tasksEdit),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  );
                },
              );
    return Scaffold(
      appBar: AppBar(title: Text(l.tasksHome)),
      body: SafeArea(child: body),
    );
  }
}

class _TaskTitleDialog extends StatefulWidget {
  const _TaskTitleDialog();
  @override
  State<_TaskTitleDialog> createState() => _TaskTitleDialogState();
}

class _TaskTitleDialogState extends State<_TaskTitleDialog> {
  final _controller = TextEditingController();
  bool _invalid = false;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final title = _controller.text.trim();
    if (title.isEmpty || title.runes.length > 120) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop(context, title);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l.tasksAdd),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 120,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _save(),
        onChanged: (_) {
          if (_invalid) setState(() => _invalid = false);
        },
        decoration: InputDecoration(
          labelText: l.tasksTitle,
          errorText: _invalid ? l.tasksTitleRequired : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.marketCancel),
        ),
        FilledButton(onPressed: _save, child: Text(l.marketSave)),
      ],
    );
  }
}
