import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ids.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../data/market_models.dart';
import '../data/market_providers.dart';

/// Recurring shopping rules (spec section 8): list, create/edit, pause,
/// resume, skip next occurrence, cancel. Execution lives in the backend
/// worker; this screen only manages configuration.
class RecurringPage extends ConsumerWidget {
  const RecurringPage({super.key});

  String _weekdayName(AppLocalizations l, int day) => switch (day) {
    1 => l.weekdayMon,
    2 => l.weekdayTue,
    3 => l.weekdayWed,
    4 => l.weekdayThu,
    5 => l.weekdayFri,
    6 => l.weekdaySat,
    _ => l.weekdaySun,
  };

  String _frequencyText(AppLocalizations l, RecurringRule r) =>
      switch (r.frequency) {
        RecurringFrequency.daily => l.freqDaily,
        RecurringFrequency.interval =>
          '${l.freqInterval} (${r.intervalDays ?? '?'})',
        RecurringFrequency.weekly => l.freqWeekly,
        RecurringFrequency.weekdays =>
          (r.weekdays ?? const []).map((d) => _weekdayName(l, d)).join('، '),
        RecurringFrequency.monthly => l.freqMonthly,
        RecurringFrequency.specificDates =>
          (r.specificDates ?? const [])
              .map((d) => d.toIso8601String().substring(0, 10))
              .join('، '),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final rulesAsync = ref.watch(recurringRulesProvider);
    final rules = rulesAsync.value ?? const <RecurringRule>[];

    return Scaffold(
      appBar: AppBar(title: Text(l.recurringTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (_) => const _RuleEditSheet(),
        ),
        icon: const Icon(Icons.add),
        label: Text(l.recurringAdd),
      ),
      body: rules.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  rulesAsync.isLoading ? '' : l.recurringEmpty,
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: rules.length,
              itemBuilder: (ctx, i) => _RuleTile(
                rule: rules[i],
                frequencyText: _frequencyText(l, rules[i]),
              ),
            ),
    );
  }
}

class _RuleTile extends ConsumerWidget {
  const _RuleTile({required this.rule, required this.frequencyText});

  final RecurringRule rule;
  final String frequencyText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final repo = ref.read(marketRepositoryProvider);
    final next = rule.nextRunAt;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              title: Text(rule.name),
              subtitle: Text(
                [
                  frequencyText,
                  if (next != null)
                    l.recurringNext(next.toLocal().toString().substring(0, 10)),
                  if (rule.autoAdd) l.recurringAutoAdd,
                ].join(' · '),
              ),
              trailing: rule.paused
                  ? Chip(label: Text(l.recurringPaused))
                  : null,
              onTap: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => _RuleEditSheet(existing: rule),
              ),
            ),
            OverflowBar(
              spacing: 4,
              children: [
                TextButton(
                  onPressed: () => repo.setRecurringPaused(rule, !rule.paused),
                  child: Text(
                    rule.paused ? l.recurringResume : l.recurringPause,
                  ),
                ),
                if (!rule.paused)
                  TextButton(
                    onPressed: rule.nextRunAt == null
                         ? null
                         : () => repo.skipRecurringOccurrence(rule),
                    child: Text(l.recurringSkip),
                  ),
                TextButton(
                  onPressed: () => repo.cancelRecurringRule(rule.id),
                  child: Text(l.recurringCancelRule),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RuleEditSheet extends ConsumerStatefulWidget {
  const _RuleEditSheet({this.existing});

  final RecurringRule? existing;

  @override
  ConsumerState<_RuleEditSheet> createState() => _RuleEditSheetState();
}

class _RuleEditSheetState extends ConsumerState<_RuleEditSheet> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _qty = TextEditingController(
    text: (widget.existing?.quantity ?? 1).toString(),
  );
  late final _intervalDays = TextEditingController(
    text: (widget.existing?.intervalDays ?? 3).toString(),
  );
  late final _specificDates = TextEditingController(
    text: (widget.existing?.specificDates ?? const [])
        .map((d) => d.toIso8601String().substring(0, 10))
        .join(', '),
  );
  late RecurringFrequency _frequency =
      widget.existing?.frequency ?? RecurringFrequency.daily;
  late final Set<int> _weekdays = {...widget.existing?.weekdays ?? const []};
  late bool _autoAdd = widget.existing?.autoAdd ?? false;

  @override
  void dispose() {
    _name.dispose();
    _qty.dispose();
    _intervalDays.dispose();
    _specificDates.dispose();
    super.dispose();
  }

  String _weekdayName(AppLocalizations l, int day) => switch (day) {
    1 => l.weekdayMon,
    2 => l.weekdayTue,
    3 => l.weekdayWed,
    4 => l.weekdayThu,
    5 => l.weekdayFri,
    6 => l.weekdaySat,
    _ => l.weekdaySun,
  };

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    if (_frequency == RecurringFrequency.weekdays && _weekdays.isEmpty) return;
    List<DateTime>? dates;
    if (_frequency == RecurringFrequency.specificDates) {
      dates = [
        for (final part in _specificDates.text.split(RegExp(r'[،,]')))
          if (DateTime.tryParse(part.trim()) != null)
            DateTime.parse(part.trim()),
      ];
      if (dates.isEmpty) return;
    }
    final hid = ref.read(householdIdProvider);
    if (hid == null) return;
    final myId = ref.read(authUserIdProvider).value ?? 'local';
    final now = DateTime.now().toUtc();
    final existing = widget.existing;
    await ref
        .read(marketRepositoryProvider)
        .upsertRecurringRule(
          RecurringRule(
            id: existing?.id ?? newId(),
            householdId: hid,
            productId: existing?.productId,
            name: name,
            quantity: double.tryParse(_qty.text.trim()) ?? 1,
            frequency: _frequency,
            intervalDays: _frequency == RecurringFrequency.interval
                ? int.tryParse(_intervalDays.text.trim()) ?? 3
                : null,
            weekdays: _frequency == RecurringFrequency.weekdays
                ? _weekdays.toList()
                : null,
            specificDates: dates,
            nextRunAt: existing?.nextRunAt ?? now,
            autoAdd: _autoAdd,
            paused: existing?.paused ?? false,
            createdBy: existing?.createdBy ?? myId,
            createdAt: existing?.createdAt ?? now,
            updatedAt: now,
          ),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? l.recurringAdd : l.recurringEditTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              decoration: InputDecoration(
                labelText: l.recurringNameHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _qty,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l.marketQuantity,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<RecurringFrequency>(
              initialValue: _frequency,
              decoration: InputDecoration(
                labelText: l.recurringFrequency,
                border: const OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(
                  value: RecurringFrequency.daily,
                  child: Text(l.freqDaily),
                ),
                DropdownMenuItem(
                  value: RecurringFrequency.interval,
                  child: Text(l.freqInterval),
                ),
                DropdownMenuItem(
                  value: RecurringFrequency.weekly,
                  child: Text(l.freqWeekly),
                ),
                DropdownMenuItem(
                  value: RecurringFrequency.weekdays,
                  child: Text(l.freqWeekdays),
                ),
                DropdownMenuItem(
                  value: RecurringFrequency.monthly,
                  child: Text(l.freqMonthly),
                ),
                DropdownMenuItem(
                  value: RecurringFrequency.specificDates,
                  child: Text(l.freqSpecificDates),
                ),
              ],
              onChanged: (v) => setState(() => _frequency = v!),
            ),
            if (_frequency == RecurringFrequency.interval) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _intervalDays,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l.recurringIntervalDays,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
            if (_frequency == RecurringFrequency.weekdays) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  for (var d = 0; d < 7; d++)
                    FilterChip(
                      label: Text(_weekdayName(l, d)),
                      selected: _weekdays.contains(d),
                      onSelected: (sel) => setState(() {
                        if (sel) {
                          _weekdays.add(d);
                        } else {
                          _weekdays.remove(d);
                        }
                      }),
                    ),
                ],
              ),
            ],
            if (_frequency == RecurringFrequency.specificDates) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _specificDates,
                decoration: InputDecoration(
                  labelText: l.freqSpecificDates,
                  hintText: l.recurringSpecificDatesHint,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.recurringAutoAdd),
              subtitle: Text(l.recurringAutoAddOff),
              value: _autoAdd,
              onChanged: (v) => setState(() => _autoAdd = v),
            ),
            FilledButton(onPressed: _save, child: Text(l.marketSave)),
          ],
        ),
      ),
    );
  }
}
