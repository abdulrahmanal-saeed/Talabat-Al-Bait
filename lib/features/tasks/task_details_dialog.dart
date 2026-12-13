import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../inventory/domain/inventory_records.dart';
import '../household/data/household_api.dart';
import '../household/data/household_providers.dart';
import 'task_due.dart';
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
  late DateTime? _due = widget.task.dueOn == null
      ? null
      : DateTime.parse(widget.task.dueOn!);
  late TimeOfDay? _time = widget.task.dueTime == null
      ? null
      : readDueTime(widget.task.dueTime!);
  late String _repeat = widget.task.repeatRule ?? '';
  late final _repeatDays = TextEditingController(
    text: widget.task.repeatDays?.toString(),
  );
  bool _invalidRepeat = false;
  bool _invalid = false;

  Future<void> _chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _due ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
    );
    if (mounted && date != null) setState(() => _due = date);
  }

  Future<void> _chooseTime() async {
    final value = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.now(),
    );
    if (mounted && value != null) setState(() => _time = value);
  }

  @override
  void dispose() {
    for (final controller in [
      _title,
      _description,
      _notes,
      _category,
      _repeatDays,
    ]) {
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
    final parsed = parseThousandths(_repeatDays.text);
    final days = parsed == null || parsed % 1000 != 0 ? null : parsed ~/ 1000;
    if (_repeat == 'custom' && (days == null || days < 1 || days > 365)) {
      setState(() => _invalidRepeat = true);
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'title': title,
      'description': _description.text.trim(),
      'notes': _notes.text.trim(),
      'category': _category.text.trim(),
      'priority': _priority,
      if ((_due == null ? null : dueDateValue(_due!)) != widget.task.dueOn ||
          (_time == null ? null : dueTimeValue(_time!)) !=
              widget.task.dueTime) ...{
        'due_on': _due == null ? null : dueDateValue(_due!),
        'due_time': _time == null ? null : dueTimeValue(_time!),
      },
      if (_repeat != (widget.task.repeatRule ?? '') ||
          (_repeat == 'custom' && days != widget.task.repeatDays)) ...{
        'repeat_rule': _repeat.isEmpty ? null : _repeat,
        'repeat_days': _repeat == 'custom' ? days : null,
      },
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
          Text(
            l.tasksDueHeading,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          if (current?.timezone case final zone?)
            Text(l.tasksDueHouseholdTime(zone)),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.tasksDueDate),
            subtitle: _due == null
                ? null
                : Text(dueLabel(context, dueDateValue(_due!), null)),
            onTap: _chooseDate,
            trailing: _due == null
                ? const Icon(Icons.calendar_today_outlined)
                : IconButton(
                    tooltip: l.tasksClearDueDate,
                    icon: const Icon(Icons.clear),
                    onPressed: () => setState(() {
                      _due = null;
                      _time = null;
                      _repeat = '';
                      _invalidRepeat = false;
                    }),
                  ),
          ),
          if (_due != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.tasksDueTime),
              subtitle: _time == null ? null : Text(_time!.format(context)),
              onTap: _chooseTime,
              trailing: _time == null
                  ? const Icon(Icons.schedule)
                  : IconButton(
                      tooltip: l.tasksClearDueTime,
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() => _time = null),
                    ),
            ),
          if (_due != null) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _repeat,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.tasksRepeat),
              items: [
                for (final rule in ['', 'daily', 'weekly', 'monthly', 'custom'])
                  DropdownMenuItem(
                    value: rule,
                    child: Text(repeatLabel(l, rule, null)),
                  ),
              ],
              onChanged: (value) => setState(() {
                _repeat = value ?? '';
                _invalidRepeat = false;
              }),
            ),
            if (_repeat == 'custom') ...[
              const SizedBox(height: 12),
              TextField(
                controller: _repeatDays,
                keyboardType: TextInputType.number,
                onChanged: (_) {
                  if (_invalidRepeat) setState(() => _invalidRepeat = false);
                },
                decoration: InputDecoration(
                  labelText: l.tasksRepeatDays,
                  errorText: _invalidRepeat ? l.tasksRepeatDaysError : null,
                ),
              ),
            ],
            if (_repeat.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(l.tasksRepeatHint),
              ),
          ],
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
