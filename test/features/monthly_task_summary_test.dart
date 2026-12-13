import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/tasks/monthly_task_summary.dart';
import 'package:talabatalbeit/features/tasks/task_repository.dart';

void main() {
  test(
    'matches due month and preserves the overlap of repeating and status',
    () {
      final report = MonthlyTaskSummary(const [
        HouseholdTask(
          '1',
          'one',
          1,
          true,
          dueOn: '2027-01-01',
          repeatRule: 'monthly',
        ),
        HouseholdTask(
          '2',
          'two',
          1,
          false,
          dueOn: '2027-01-31',
          repeatRule: 'weekly',
        ),
        HouseholdTask('3', 'three', 1, false, dueOn: '2027-01-02'),
        HouseholdTask('4', 'four', 1, true),
        HouseholdTask('5', 'five', 1, true, dueOn: '2026-01-01'),
        HouseholdTask('6', 'six', 1, true, dueOn: '2027-02-01'),
      ], DateTime(2027, 1));
      expect(report.completed, 1);
      expect(report.open, 2);
      expect(report.repeating, 2);
    },
  );
}
