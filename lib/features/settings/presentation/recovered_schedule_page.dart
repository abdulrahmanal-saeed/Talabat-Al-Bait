import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/supabase/supabase_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../data/task_backup.dart';

final _findTimezone = (() {
  tz_data.initializeTimeZones();
  return tz.getLocation;
})();

final recoveredSchedulesProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, TaskBackupScope>((ref, scope) async {
      if (ref.watch(taskBackupScopeProvider) != scope) return const [];
      return ref
          .watch(supabaseClientProvider)
          .rpc<List<Map<String, dynamic>>>(
            'list_recovered_recurring_schedules',
            params: {'p_household': scope.household},
          );
    });

final recoveredScheduleTimePickerProvider =
    Provider<Future<DateTime?> Function(BuildContext, tz.Location)>(
      (_) => selectRecoveredScheduleTime,
    );

final resumeRecoveredScheduleProvider =
    Provider<
      Future<void> Function(TaskBackupScope, Map<String, dynamic>, DateTime)
    >((ref) {
      return (scope, row, date) async {
        if (ref.read(taskBackupScopeProvider) != scope) return;
        await ref
            .read(supabaseClientProvider)
            .rpc<void>(
              'resume_recovered_recurring_schedule',
              params: {
                'p_household': scope.household,
                'p_rule': row['id'],
                'p_next': date.toUtc().toIso8601String(),
                'p_timezone': row['timezone'],
                'p_revision': row['revision'],
              },
            );
      };
    });

Future<DateTime?> selectRecoveredScheduleTime(
  BuildContext context,
  tz.Location location,
) async {
  final now = tz.TZDateTime.now(location);
  final day = await showDatePicker(
    context: context,
    initialDate: DateTime(now.year, now.month, now.day),
    firstDate: DateTime(now.year, now.month, now.day),
    lastDate: DateTime(now.year + 5, now.month, now.day),
  );
  if (day == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: now.hour, minute: now.minute),
  );
  if (time == null || !context.mounted) return null;
  return resolveRecoveredScheduleTime(
    location,
    day.year,
    day.month,
    day.day,
    time.hour,
    time.minute,
    now: DateTime.now(),
  );
}

DateTime resolveRecoveredScheduleTime(
  tz.Location location,
  int year,
  int month,
  int day,
  int hour,
  int minute, {
  required DateTime now,
}) {
  // Do not shift a nonexistent local time or pick one of two identical clocks.
  final wall = DateTime.utc(year, month, day, hour, minute);
  DateTime toWall(tz.TZDateTime value) => DateTime.utc(
    value.year,
    value.month,
    value.day,
    value.hour,
    value.minute,
  );
  final offsets = {
    for (final delta in [-36, 0, 36])
      tz.TZDateTime.from(
        wall.add(Duration(hours: delta)),
        location,
      ).timeZoneOffset,
  };
  final matches = offsets
      .map(wall.subtract)
      .where((value) => toWall(tz.TZDateTime.from(value, location)) == wall);
  if (matches.length != 1 || !matches.single.isAfter(now)) {
    throw const FormatException('Choose an unambiguous future household time');
  }
  return matches.single;
}

class RecoveredSchedulePage extends ConsumerStatefulWidget {
  const RecoveredSchedulePage({super.key, required this.scope});
  final TaskBackupScope scope;

  @override
  ConsumerState<RecoveredSchedulePage> createState() =>
      _RecoveredSchedulePageState();
}

class _RecoveredSchedulePageState extends ConsumerState<RecoveredSchedulePage> {
  bool _busy = false;
  bool get _current =>
      mounted && ref.read(taskBackupScopeProvider) == widget.scope;

  Future<void> _restart(Map<String, dynamic> row) async {
    if (!_current || _busy) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final timezone = row['timezone'] as String;
      final location = _findTimezone(timezone);
      final date = await ref.read(recoveredScheduleTimePickerProvider)(
        context,
        location,
      );
      if (date == null || !_current) return;
      if (!mounted) return;
      final local = tz.TZDateTime.from(date, location);
      final material = MaterialLocalizations.of(context);
      final stamp =
          '${material.formatFullDate(local)} ${material.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
      final approve = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(row['name'] as String),
          content: Text(l.recoveredSchedulesConfirm(stamp, timezone)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l.marketCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.recoveredSchedulesStart),
            ),
          ],
        ),
      );
      if (approve != true || !_current) return;
      await ref.read(resumeRecoveredScheduleProvider)(widget.scope, row, date);
      if (_current) ref.invalidate(recoveredSchedulesProvider(widget.scope));
    } catch (_) {
      if (mounted && _current) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.recoveredSchedulesInvalid)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final permitted = ref.watch(taskBackupScopeProvider) == widget.scope;
    final data = ref.watch(recoveredSchedulesProvider(widget.scope));
    return Scaffold(
      appBar: AppBar(title: Text(l.recoveredSchedulesOpen)),
      body: !permitted
          ? Text(l.recurringBackupUnavailable)
          : data.when(
              data: (rows) => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(l.recoveredSchedulesScope),
                  if (rows.isEmpty) Text(l.recoveredSchedulesEmpty),
                  for (final row in rows)
                    ListTile(
                      title: Text(row['name'] as String),
                      subtitle: Text(row['timezone'] as String),
                      trailing: TextButton(
                        onPressed: _busy ? null : () => _restart(row),
                        child: Text(l.recoveredSchedulesChoose),
                      ),
                    ),
                ],
              ),
              error: (_, _) => Text(l.recurringBackupUnavailable),
              loading: () => const Center(child: CircularProgressIndicator()),
            ),
    );
  }
}
