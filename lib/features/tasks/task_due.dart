import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

String dueDateValue(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

String dueTimeValue(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

TimeOfDay readDueTime(String value) {
  final pieces = value.split(':');
  return TimeOfDay(hour: int.parse(pieces[0]), minute: int.parse(pieces[1]));
}

String dueLabel(BuildContext context, String day, String? time) {
  final material = MaterialLocalizations.of(context);
  final date = material.formatFullDate(DateTime.parse(day));
  return time == null
      ? date
      : '$date · ${material.formatTimeOfDay(readDueTime(time), alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context))}';
}

String repeatLabel(AppLocalizations l, String? rule, int? days) =>
    switch (rule) {
      'daily' => l.tasksRepeatDaily,
      'weekly' => l.tasksRepeatWeekly,
      'monthly' => l.tasksRepeatMonthly,
      'custom' when days != null => l.tasksRepeatEveryDays(days),
      'custom' => l.tasksRepeatCustom,
      _ => l.tasksRepeatNone,
    };
