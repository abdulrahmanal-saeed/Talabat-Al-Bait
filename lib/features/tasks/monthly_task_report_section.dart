import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/settings/digits.dart';
import '../../l10n/app_localizations.dart';
import 'monthly_task_summary.dart';
import 'task_providers.dart';

class MonthlyTaskReportSection extends StatelessWidget {
  const MonthlyTaskReportSection({
    super.key,
    required this.household,
    required this.actor,
    required this.month,
    required this.digits,
  });
  final String household;
  final String actor;
  final DateTime month;
  final DigitStyle digits;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(l.taskReportTitle),
      children: [
        Consumer(
          builder: (context, ref, _) {
            final repo = ref.watch(taskRepositoryProvider);
            if (repo?.household != household || repo?.actor != actor) {
              return Text(l.taskReportUnavailable);
            }
            final snapshot = ref.watch(taskSnapshotProvider);
            if (snapshot.hasError) return Text(l.taskReportUnavailable);
            if (snapshot.isLoading) return const CircularProgressIndicator();
            final data = snapshot.value;
            if (data == null || !data.synced) {
              return Text(l.taskReportUnavailable);
            }
            final summary = MonthlyTaskSummary(data.tasks, month);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.taskReportScope),
                if (summary.completed + summary.open == 0)
                  Text(l.taskReportEmpty)
                else
                  for (final (title, value) in [
                    (l.tasksCompleted, summary.completed),
                    (l.tasksOpen, summary.open),
                    (l.taskReportRepeating, summary.repeating),
                  ])
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(title),
                      trailing: Text(formatDigits('$value', digits)),
                    ),
              ],
            );
          },
        ),
      ],
    );
  }
}
