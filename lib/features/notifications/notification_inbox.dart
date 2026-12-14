import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/settings/digits.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/supabase/supabase_providers.dart';
import '../../l10n/app_localizations.dart';
import '../household/data/household_providers.dart';

typedef InboxScope = ({String household, String actor});
typedef InboxCursor = ({String time, String id});

final inboxScopeProvider = Provider<InboxScope?>((ref) {
  if (!ref.watch(backendEnabledProvider)) return null;
  final auth = ref.watch(authUserIdProvider);
  final household = ref.watch(membershipProvider);
  if (auth.isLoading ||
      auth.hasError ||
      household.isLoading ||
      household.hasError) {
    return null;
  }
  final actor = auth.value;
  final home = household.value?.id;
  return actor == null || home == null ? null : (household: home, actor: actor);
});

class InboxNotice {
  const InboxNotice({
    required this.id,
    required this.kind,
    required this.time,
    required this.read,
  });
  final String id, kind, time;
  final bool read;
  InboxCursor get cursor => (time: time, id: id);
}

abstract interface class NotificationInboxApi {
  Future<List<InboxNotice>> list(String household, InboxCursor? before);
  Future<int> unread(String household);
  Future<String?> kindFor(String household, String id);
  Future<void> markRead(String household, String? id);
}

final notificationInboxApiProvider = Provider<NotificationInboxApi>(
  (ref) => _RpcInbox(ref),
);

class _RpcInbox implements NotificationInboxApi {
  _RpcInbox(this.ref);
  final Ref ref;
  @override
  Future<List<InboxNotice>> list(String household, InboxCursor? before) async {
    final rows = await ref
        .read(supabaseClientProvider)
        .rpc<List<dynamic>>(
          'notification_inbox',
          params: {
            'p_household': household,
            'p_before_time': before?.time,
            'p_before_id': before?.id,
          },
        );
    return [
      for (final row in rows)
        InboxNotice(
          id: row['id'] as String,
          kind: row['kind'] as String,
          time: row['created_at'] as String,
          read: row['read_at'] != null,
        ),
    ];
  }

  @override
  Future<String?> kindFor(String household, String id) async {
    final rows = await ref
        .read(supabaseClientProvider)
        .rpc<List<dynamic>>(
          'notification_inbox_entry',
          params: {'p_household': household, 'p_id': id},
        );
    return rows.isEmpty ? null : rows.single['kind'] as String;
  }

  @override
  Future<int> unread(String household) => ref
      .read(supabaseClientProvider)
      .rpc<int>(
        'notification_unread_count',
        params: {'p_household': household},
      );
  @override
  Future<void> markRead(String household, String? id) async {
    await ref
        .read(supabaseClientProvider)
        .rpc<int>(
          'mark_notification_inbox_read',
          params: {'p_household': household, 'p_id': id},
        );
  }
}

final inboxUnreadProvider = FutureProvider.autoDispose.family<int, InboxScope>((
  ref,
  scope,
) async {
  if (ref.watch(inboxScopeProvider) != scope) return 0;
  return ref.watch(notificationInboxApiProvider).unread(scope.household);
});

final inboxPageProvider = FutureProvider.autoDispose
    .family<List<InboxNotice>, ({InboxScope scope, InboxCursor? cursor})>((
      ref,
      key,
    ) async {
      if (ref.watch(inboxScopeProvider) != key.scope) return [];
      return ref
          .watch(notificationInboxApiProvider)
          .list(key.scope.household, key.cursor);
    });

class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(inboxScopeProvider);
    if (scope == null) return const SizedBox.shrink();
    final unread = ref.watch(inboxUnreadProvider(scope)).asData?.value;
    final digits = ref.watch(settingsProvider).digits;
    return IconButton(
      tooltip: AppLocalizations.of(context).notificationInboxTitle,
      onPressed: () => context.push('/notifications'),
      icon: Badge(
        isLabelVisible: (unread ?? 0) > 0,
        label: Text(
          formatDigits((unread ?? 0) > 99 ? '99+' : '$unread', digits),
        ),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

class NotificationInboxPage extends ConsumerWidget {
  const NotificationInboxPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scope = ref.watch(inboxScopeProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.notificationInboxTitle)),
      body: scope == null
          ? Center(child: Text(l.notificationInboxUnavailable))
          : _InboxBody(key: ValueKey(scope), scope: scope),
    );
  }
}

class _InboxBody extends ConsumerStatefulWidget {
  const _InboxBody({super.key, required this.scope});
  final InboxScope scope;
  @override
  ConsumerState<_InboxBody> createState() => _InboxBodyState();
}

class _InboxBodyState extends ConsumerState<_InboxBody> {
  final _older = <InboxNotice>[];
  bool _atEnd = false;
  bool _busy = false;
  bool get _permitted =>
      mounted && ref.read(inboxScopeProvider) == widget.scope;
  Future<void> _refresh() async {
    if (!_permitted) return;
    setState(() {
      _older.clear();
      _atEnd = false;
    });
    ref.invalidate(inboxUnreadProvider(widget.scope));
    try {
      final refresh = ref.refresh(
        inboxPageProvider((scope: widget.scope, cursor: null)).future,
      );
      await refresh;
    } catch (_) {
      /* Provider shows the error. */
    }
  }

  Future<void> _perform(Future<void> Function() operation) async {
    if (!_permitted || _busy) return;
    setState(() => _busy = true);
    try {
      await operation();
    } catch (_) {
      if (mounted && _permitted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).notificationInboxError),
          ),
        );
      }
    } finally {
      if (_permitted) setState(() => _busy = false);
    }
  }

  Future<void> _mark(String? id) => _perform(() async {
    await ref
        .read(notificationInboxApiProvider)
        .markRead(widget.scope.household, id);
    await _refresh();
  });
  Future<void> _more(InboxCursor cursor) => _perform(() async {
    final rows = await ref
        .read(notificationInboxApiProvider)
        .list(widget.scope.household, cursor);
    if (_permitted) {
      setState(() {
        _older.addAll(rows);
        _atEnd = rows.length < 30;
      });
    }
  });
  String _label(AppLocalizations l, String kind) => switch (kind) {
    'shopping_item_added' => l.notificationInboxShopping,
    'shopping_item_updated' => l.notificationShoppingEdit,
    'shopping_urgent' => l.notificationShoppingUrgent,
    'recurring_reminder' => l.notificationInboxRecurring,
    'meal_planned' => l.notificationInboxMeal,
    'budget_threshold' ||
    'budget_near' ||
    'budget_over' => l.notificationInboxBudget,
    'idea_added' => l.notificationEventIdea,
    'meal_voted' => l.notificationEventVote,
    'receipt_added' => l.notificationEventReceipt,
    'expense_added' => l.notificationEventExpense,
    'task_assigned' => l.notificationEventTask,
    'trip_completed' => l.notificationEventTrip,
    'meal_upcoming' => l.notificationEventMealUpcoming,
    'task_due' => l.notificationEventTaskDue,
    'task_overdue' => l.notificationEventTaskOverdue,
    'stock_low' => l.notificationEventStockLow,
    'stock_expiring' => l.notificationEventStockExpiring,
    'offer_expiring' => l.notificationEventOfferExpiring,
    'month_report' => l.notificationEventMonthReport,
    'invitation_accepted' => l.notificationEventInvitation,
    _ => l.notificationInboxGeneric,
  };
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final page = ref.watch(
      inboxPageProvider((scope: widget.scope, cursor: null)),
    );
    final count = ref.watch(inboxUnreadProvider(widget.scope));
    final digits = ref.watch(settingsProvider).digits;
    final dates = DateFormat.yMMMd(l.localeName)..useNativeDigits = false;
    if (page.isLoading) return const Center(child: CircularProgressIndicator());
    if (page.hasError) {
      return Center(
        child: TextButton(
          onPressed: _busy ? null : () => _perform(_refresh),
          child: Text(l.retry),
        ),
      );
    }
    final first = page.requireValue;
    final notices = {
      for (final n in [...first, ..._older]) n.id: n,
    }.values.toList();
    return RefreshIndicator(
      onRefresh: () => _perform(_refresh),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: _busy ? null : () => _perform(_refresh),
                icon: const Icon(Icons.refresh),
                label: Text(l.notificationInboxRefresh),
              ),
              if ((count.asData?.value ?? 0) > 0 || notices.any((n) => !n.read))
                TextButton.icon(
                  onPressed: _busy ? null : () => _mark(null),
                  icon: const Icon(Icons.done_all),
                  label: Text(l.notificationInboxReadAll),
                ),
            ],
          ),
          if (notices.isEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.all(16),
              child: Text(l.notificationInboxEmpty),
            ),
          for (final notice in notices)
            ListTile(
              key: ValueKey(notice.id),
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                notice.read
                    ? Icons.notifications_none
                    : Icons.notifications_active_outlined,
              ),
              title: Text(_label(l, notice.kind)),
              subtitle: Text(
                formatDigits(
                  dates.format(DateTime.parse(notice.time).toLocal()),
                  digits,
                ),
              ),
              trailing: notice.read
                  ? null
                  : IconButton(
                      tooltip: l.notificationInboxReadOne,
                      onPressed: _busy ? null : () => _mark(notice.id),
                      icon: const Icon(Icons.done),
                    ),
            ),
          if (!_atEnd && first.length == 30 && notices.isNotEmpty)
            TextButton(
              onPressed: _busy ? null : () => _more(notices.last.cursor),
              child: Text(l.notificationInboxMore),
            ),
        ],
      ),
    );
  }
}
