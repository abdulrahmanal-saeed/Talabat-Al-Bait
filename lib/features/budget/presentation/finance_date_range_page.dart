import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/settings/digits.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../data/finance_providers.dart';
import '../domain/finance_date_range.dart';

class FinanceDateRangePage extends ConsumerStatefulWidget {
  const FinanceDateRangePage({
    super.key,
    required this.household,
    required this.actor,
    required this.currency,
    required this.month,
  });
  final String household;
  final String actor;
  final String currency;
  final DateTime month;

  @override
  ConsumerState<FinanceDateRangePage> createState() =>
      _FinanceDateRangePageState();
}

class _FinanceDateRangePageState extends ConsumerState<FinanceDateRangePage> {
  late DateTimeRange _range = DateTimeRange(
    start: DateTime(widget.month.year, widget.month.month),
    end: DateTime(widget.month.year, widget.month.month + 1, 0),
  );
  DateTime? _selected;

  Future<void> _pick() async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(financeRepositoryProvider);
    if (repo?.household != widget.household || repo?.actor != widget.actor) {
      return;
    }
    final from = _range.start.year < 1900 ? _range.start.year : 1900;
    final through = _range.end.year > 2200 ? _range.end.year : 2200;
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: _range,
      firstDate: DateTime(from),
      lastDate: DateTime(through, 12, 31),
      helpText: l.reportRangePick,
    );
    if (!mounted ||
        picked == null ||
        !identical(repo, ref.read(financeRepositoryProvider))) {
      return;
    }
    setState(() {
      _range = picked;
      _selected = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(financeRepositoryProvider);
    final snapshot = ref.watch(financeSnapshotProvider);
    final digits = ref.watch(settingsProvider).digits;
    final l = AppLocalizations.of(context);
    final date = DateFormat.yMMMd(l.localeName)..useNativeDigits = false;
    String dateLabel(DateTime value) =>
        formatDigits(date.format(value), digits);
    String money(int value) => formatDigits(
      Money.fromMinor(value, currency: widget.currency).toString(),
      digits,
    );
    final permitted =
        repo?.household == widget.household && repo?.actor == widget.actor;
    final data = !permitted || snapshot.isLoading || snapshot.hasError
        ? null
        : snapshot.value;
    final summary = data == null
        ? null
        : FinanceDateSummary(data, _range.start, _range.end, widget.currency);
    return Scaffold(
      appBar: AppBar(title: Text(l.reportRangeTitle)),
      body: !permitted || snapshot.hasError
          ? Center(child: Text(l.monthReportUnavailable))
          : summary == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(l.reportRangeScope),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    onPressed: _pick,
                    icon: const Icon(Icons.date_range_outlined),
                    label: Text(l.reportRangePick),
                  ),
                ),
                Text(
                  l.reportRangeDates(
                    dateLabel(_range.start),
                    dateLabel(_range.end),
                  ),
                ),
                Text(widget.currency),
                if (summary.expenseCount == 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(l.reportRangeNoData),
                  )
                else ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.reportRangeTotal),
                    subtitle: Text(money(summary.netMinor)),
                  ),
                  Text(
                    l.reportRangeChart,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(l.reportRangeChartScope),
                  if (_selected case final selected?)
                    for (final row in summary.recordedDays.where(
                      (row) => row.day == selected,
                    ))
                      Text(
                        l.reportRangeSelected(
                          dateLabel(row.day),
                          money(row.minor),
                        ),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                  _RecordedDays(
                    rows: summary.recordedDays,
                    date: dateLabel,
                    money: money,
                    selected: _selected,
                    onSelect: (day) => setState(() => _selected = day),
                  ),
                ],
              ],
            ),
    );
  }
}

class _RecordedDays extends StatelessWidget {
  const _RecordedDays({
    required this.rows,
    required this.date,
    required this.money,
    required this.selected,
    required this.onSelect,
  });
  final List<({DateTime day, int minor})> rows;
  final String Function(DateTime) date;
  final String Function(int) money;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final highest = rows.fold(
      0,
      (max, row) => row.minor.abs() > max ? row.minor.abs() : max,
    );
    return SizedBox(
      height: 300,
      child: ListView.builder(
        primary: false,
        itemCount: rows.length,
        itemBuilder: (context, index) {
          final row = rows[index];
          final active = row.day == selected;
          final title = date(row.day);
          final value = money(row.minor);
          final fraction = highest == 0 ? 0.0 : row.minor.abs() / highest;
          return Semantics(
            button: true,
            selected: active,
            label: '$title, $value',
            child: InkWell(
              onTap: () => onSelect(row.day),
              child: ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 7,
                    horizontal: 5,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(title)),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(value, textAlign: TextAlign.end),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: active ? 11.0 : 7.0,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final half = constraints.maxWidth / 2;
                            final width = fraction * half;
                            return Stack(
                              children: [
                                Positioned.fill(
                                  child: ColoredBox(
                                    color: colors.surfaceContainer,
                                  ),
                                ),
                                PositionedDirectional(
                                  top: 0,
                                  bottom: 0,
                                  start: half,
                                  width: 1.0,
                                  child: ColoredBox(color: colors.outline),
                                ),
                                if (width > 0)
                                  PositionedDirectional(
                                    top: 0,
                                    bottom: 0,
                                    start: row.minor < 0 ? half - width : half,
                                    width: width,
                                    child: ColoredBox(
                                      color: active
                                          ? colors.primary
                                          : colors.secondary,
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
