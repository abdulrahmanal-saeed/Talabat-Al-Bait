import 'task_repository.dart';

/// Summarizes current confirmed states of tasks due in the selected month,
/// not a count of actions that were taken during that month.
class MonthlyTaskSummary {
  MonthlyTaskSummary(Iterable<HouseholdTask> tasks, DateTime month) {
    final key =
        '${month.year.toString().padLeft(4, '0')}-'
        '${month.month.toString().padLeft(2, '0')}-';
    final due = tasks
        .where((task) => task.dueOn?.startsWith(key) ?? false)
        .toList();
    completed = due.where((task) => task.completed).length;
    open = due.length - completed;
    repeating = due.where((task) => task.repeatRule != null).length;
  }

  late final int completed;
  late final int open;
  late final int repeating;
}
