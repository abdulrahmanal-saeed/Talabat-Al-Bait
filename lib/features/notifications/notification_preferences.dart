import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/supabase/supabase_providers.dart';
import '../../l10n/app_localizations.dart';
import '../household/data/household_providers.dart';
import 'notification_inbox.dart';

typedef NotificationPreferences = ({
  String? revision,
  bool groupShopping,
  Set<String> muted,
  TimeOfDay? start,
  TimeOfDay? end,
});

TimeOfDay? _time(Object? value) {
  if (value == null) return null;
  final bits = (value as String).split(':');
  return TimeOfDay(hour: int.parse(bits[0]), minute: int.parse(bits[1]));
}

String? _encode(TimeOfDay? time) => time == null
    ? null
    : '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:00';

abstract interface class NotificationPreferencesApi {
  Future<NotificationPreferences> read(InboxScope scope);
  Future<void> save(InboxScope scope, NotificationPreferences values);
}

final notificationPreferencesApiProvider = Provider<NotificationPreferencesApi>(
  (ref) => _PreferencesRpc(ref),
);

class _PreferencesRpc implements NotificationPreferencesApi {
  const _PreferencesRpc(this.ref);
  final Ref ref;
  @override
  Future<NotificationPreferences> read(InboxScope scope) async {
    final row = await ref
        .read(supabaseClientProvider)
        .from('notification_preferences')
        .select('updated_at,muted_types,quiet_start,quiet_end,group_shopping')
        .eq('household_id', scope.household)
        .eq('user_id', scope.actor)
        .maybeSingle();
    return (
      revision: row?['updated_at'] as String?,
      groupShopping: row?['group_shopping'] == true,
      muted: Set<String>.from(row?['muted_types'] as List? ?? const []),
      start: _time(row?['quiet_start']),
      end: _time(row?['quiet_end']),
    );
  }

  @override
  Future<void> save(InboxScope scope, NotificationPreferences values) async {
    await ref
        .read(supabaseClientProvider)
        .rpc<void>(
          'save_notification_delivery_preferences',
          params: {
            'p_household': scope.household,
            'p_actor': scope.actor,
            'p_expected': values.revision,
            'p_group_shopping': values.groupShopping,
            'p_muted': values.muted.toList()..sort(),
            'p_start': _encode(values.start),
            'p_end': _encode(values.end),
          },
        );
  }
}

final notificationPreferencesProvider = FutureProvider.autoDispose
    .family<NotificationPreferences, InboxScope>((ref, scope) {
      if (ref.watch(inboxScopeProvider) != scope) {
        throw StateError('Notification preferences scope changed');
      }
      return ref.watch(notificationPreferencesApiProvider).read(scope);
    });

class NotificationPreferencesPage extends ConsumerWidget {
  const NotificationPreferencesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scope = ref.watch(inboxScopeProvider);
    final tz = ref.watch(membershipProvider).value?.timezone;
    final provider = scope == null
        ? null
        : notificationPreferencesProvider(scope);
    final state = provider == null ? null : ref.watch(provider);
    return Scaffold(
      appBar: AppBar(title: Text(l.notificationPrefsTitle)),
      body: scope == null || tz == null
          ? Center(child: Text(l.notificationInboxUnavailable))
          : state!.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.hasError
          ? Center(
              child: TextButton(
                onPressed: () => ref.invalidate(provider!),
                child: Text(l.retry),
              ),
            )
          : _PreferencesEditor(
              key: ValueKey((scope, state.requireValue.revision)),
              scope: scope,
              zone: tz,
              initial: state.requireValue,
            ),
    );
  }
}

class _PreferencesEditor extends ConsumerStatefulWidget {
  const _PreferencesEditor({
    super.key,
    required this.scope,
    required this.zone,
    required this.initial,
  });
  final InboxScope scope;
  final String zone;
  final NotificationPreferences initial;
  @override
  ConsumerState<_PreferencesEditor> createState() => _PreferencesEditorState();
}

class _PreferencesEditorState extends ConsumerState<_PreferencesEditor> {
  late bool _groupShopping = widget.initial.groupShopping;
  late final _muted = {...widget.initial.muted};
  late TimeOfDay? _start = widget.initial.start;
  late TimeOfDay? _end = widget.initial.end;
  bool _busy = false;
  bool _failed = false;
  bool get _active => mounted && ref.read(inboxScopeProvider) == widget.scope;
  Future<void> _pick(bool start) async {
    final time = await showTimePicker(
      context: context,
      initialTime: (start ? _start : _end) ?? TimeOfDay.now(),
    );
    if (time != null && _active) {
      setState(() {
        if (start) {
          _start = time;
        } else {
          _end = time;
        }
      });
    }
  }

  Future<void> _save() async {
    if (!_active || _busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await ref.read(notificationPreferencesApiProvider).save(widget.scope, (
        revision: widget.initial.revision,
        groupShopping: _groupShopping,
        muted: {..._muted},
        start: _start,
        end: _end,
      ));
      if (_active) {
        ref.invalidate(notificationPreferencesProvider(widget.scope));
      }
    } catch (_) {
      if (_active) setState(() => _failed = true);
    } finally {
      if (_active) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final invalid =
        (_start == null) != (_end == null) ||
        (_start != null && _start == _end);
    return ListView(
      padding: const EdgeInsetsDirectional.all(16),
      children: [
        Text(l.notificationPrefsScope),
        for (final (kind, label) in [
          ('shopping_item_added', l.notificationInboxShopping),
          ('shopping_item_updated', l.notificationShoppingEdit),
          ('shopping_urgent', l.notificationShoppingUrgent),
          ('recurring_reminder', l.notificationInboxRecurring),
          ('meal_planned', l.notificationInboxMeal),
          ('budget_threshold', l.notificationInboxBudget),
          ('idea_added', l.notificationEventIdea),
          ('meal_voted', l.notificationEventVote),
          ('receipt_added', l.notificationEventReceipt),
          ('expense_added', l.notificationEventExpense),
          ('task_assigned', l.notificationEventTask),
          ('trip_completed', l.notificationEventTrip),
          ('meal_upcoming', l.notificationEventMealUpcoming),
          ('task_due', l.notificationEventTaskDue),
          ('task_overdue', l.notificationEventTaskOverdue),
          ('stock_low', l.notificationEventStockLow),
          ('stock_expiring', l.notificationEventStockExpiring),
          ('offer_expiring', l.notificationEventOfferExpiring),
          ('month_report', l.notificationEventMonthReport),
          ('invitation_accepted', l.notificationEventInvitation),
        ])
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            value: !_muted.contains(kind),
            onChanged: _busy
                ? null
                : (enabled) => setState(() {
                    if (enabled) {
                      _muted.remove(kind);
                    } else {
                      _muted.add(kind);
                    }
                  }),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.notificationPrefsGroup),
          subtitle: Text(l.notificationPrefsGroupScope),
          value: _groupShopping,
          onChanged: _busy
              ? null
              : (value) => setState(() => _groupShopping = value),
        ),
        const Divider(),
        Text(
          l.notificationPrefsQuiet,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(l.notificationPrefsZone('\u2066${widget.zone}\u2069')),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.notificationPrefsStart),
          trailing: Text(_start?.format(context) ?? l.notificationPrefsUnset),
          onTap: _busy ? null : () => _pick(true),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.notificationPrefsEnd),
          trailing: Text(_end?.format(context) ?? l.notificationPrefsUnset),
          onTap: _busy ? null : () => _pick(false),
        ),
        if (_start != null || _end != null)
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                    _start = null;
                    _end = null;
                  }),
            child: Text(l.notificationPrefsClear),
          ),
        if (invalid) Text(l.notificationPrefsInvalid),
        if (_failed) ...[
          Text(l.notificationPrefsConflict),
          TextButton(
            onPressed: () =>
                ref.invalidate(notificationPreferencesProvider(widget.scope)),
            child: Text(l.notificationInboxRefresh),
          ),
        ],
        FilledButton(
          onPressed: _busy || invalid ? null : _save,
          child: Text(l.marketSave),
        ),
      ],
    );
  }
}
