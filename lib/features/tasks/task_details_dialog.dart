import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../household/data/household_api.dart';
import '../household/data/household_providers.dart';
import 'task_providers.dart';
import 'task_repository.dart';

class TaskDetailsDialog extends ConsumerStatefulWidget {
  const TaskDetailsDialog({
    required this.task,
    required this.household,
    super.key,
  });
  final HouseholdTask task;
  final String household;

  @override
  ConsumerState<TaskDetailsDialog> createState() => _TaskDetailsDialogState();
}

class _TaskDetailsDialogState extends ConsumerState<TaskDetailsDialog> {
  late final _title = TextEditingController(text: widget.task.title);
  late final _description = TextEditingController(
    text: widget.task.description,
  );
  late final _notes = TextEditingController(text: widget.task.notes);
  late final _category = TextEditingController(text: widget.task.category);
  late final _assigned = widget.task.assignees.toSet();
  late String _priority = widget.task.priority ?? '';
  bool _invalid = false;

  @override
  void dispose() {
    for (final controller in [_title, _description, _notes, _category]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty || title.runes.length > 120) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'title': title,
      'description': _description.text.trim(),
      'notes': _notes.text.trim(),
      'category': _category.text.trim(),
      'priority': _priority,
      'assignees': _assigned.toList()..sort(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final current = ref.watch(membershipProvider).value;
    final roster = ref.watch(taskMembersProvider(widget.household));
    final members =
        current?.id == widget.household && !roster.isLoading && !roster.hasError
        ? roster.value
        : null;
    final available = members ?? const <HouseholdMember>[];
    final activeIds = {for (final member in available) member.userId};
    final missing = members == null
        ? <String>{}
        : _assigned.difference(activeIds);
    return AlertDialog(
      scrollable: true,
      title: Text(l.tasksEdit),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _title,
            maxLength: 120,
            onChanged: (_) {
              if (_invalid) setState(() => _invalid = false);
            },
            decoration: InputDecoration(
              labelText: l.tasksTitle,
              errorText: _invalid ? l.tasksTitleRequired : null,
            ),
          ),
          TextField(
            controller: _description,
            maxLength: 500,
            maxLines: 2,
            decoration: InputDecoration(labelText: l.tasksDescription),
          ),
          TextField(
            controller: _notes,
            maxLength: 500,
            maxLines: 2,
            decoration: InputDecoration(labelText: l.tasksNotes),
          ),
          TextField(
            controller: _category,
            maxLength: 60,
            decoration: InputDecoration(labelText: l.tasksCategory),
          ),
          DropdownButtonFormField<String>(
            initialValue: _priority,
            isExpanded: true,
            decoration: InputDecoration(labelText: l.tasksPriority),
            items: [
              for (final (value, label) in [
                ('', l.tasksNoPriority),
                ('normal', l.tasksNormalPriority),
                ('high', l.tasksHighPriority),
              ])
                DropdownMenuItem(value: value, child: Text(label)),
            ],
            onChanged: (value) => setState(() => _priority = value ?? ''),
          ),
          const SizedBox(height: 16),
          Text(l.tasksAssignees, style: Theme.of(context).textTheme.titleSmall),
          if (roster.isLoading)
            const LinearProgressIndicator()
          else if (members == null)
            Text(l.tasksMembersUnavailable),
          for (final member in available)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(member.displayName),
              value: _assigned.contains(member.userId),
              onChanged: (value) => setState(
                () => value == true
                    ? _assigned.add(member.userId)
                    : _assigned.remove(member.userId),
              ),
            ),
          if (missing.isNotEmpty)
            TextButton(
              onPressed: () => setState(() => _assigned.removeAll(missing)),
              child: Text(l.tasksRemoveUnavailable),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.marketCancel),
        ),
        FilledButton(
          onPressed: missing.isNotEmpty ? null : _save,
          child: Text(l.marketSave),
        ),
      ],
    );
  }
}
