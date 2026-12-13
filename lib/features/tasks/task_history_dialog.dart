import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../household/data/household_providers.dart';
import 'task_providers.dart';
import 'task_repository.dart';

class TaskHistoryDialog extends ConsumerWidget {
  const TaskHistoryDialog({
    required this.task,
    required this.repository,
    required this.history,
    super.key,
  });
  final HouseholdTask task;
  final TaskRepository repository;
  final Future<List<TaskHistoryEntry>?> history;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final m = MaterialLocalizations.of(context);
    final current = ref.watch(taskRepositoryProvider);
    final membership = ref.watch(membershipProvider).value;
    final inScope =
        identical(current, repository) &&
        membership?.id == repository.household;
    final members = inScope
        ? ref.watch(taskMembersProvider(repository.household)).value
        : null;
    final names = <String, String>{
      for (final member in members ?? []) member.userId: member.displayName,
    };
    return AlertDialog(
      scrollable: true,
      title: Text(l.tasksHistory),
      content: SizedBox(
        width: 310,
        child: FutureBuilder<List<TaskHistoryEntry>?>(
          future: history,
          builder: (_, snapshot) {
            if (!inScope) return Text(l.tasksHistoryUnavailable);
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            final entries = snapshot.data;
            if (entries == null) return Text(l.tasksHistoryUnavailable);
            if (entries.isEmpty) return Text(l.tasksHistoryEmpty);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(task.title, style: Theme.of(context).textTheme.titleSmall),
                Text(l.tasksHistoryLimit),
                for (final entry in entries)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      entry.completed ? l.tasksCompleted : l.tasksReopened,
                    ),
                    subtitle: Text(
                      '${m.formatFullDate(entry.at.toLocal())} · ${TimeOfDay.fromDateTime(entry.at.toLocal()).format(context)}\n${names[entry.actor] ?? l.tasksMemberUnavailable}',
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.close),
        ),
      ],
    );
  }
}
