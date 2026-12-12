import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/ids.dart';
import '../../../core/money/money.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../budget/data/finance_providers.dart';
import '../../budget/data/finance_repository.dart';
import '../../budget/domain/finance_records.dart';
import '../../budget/presentation/finance_editor.dart';
import '../../household/data/household_providers.dart';
import '../data/market_models.dart';
import '../data/market_providers.dart';

/// Shopping Mode (Phase 3): a focused full-screen flow for the store trip.
/// Start a trip (store + optional budget), then tick items off with big
/// checkboxes, entering the actual price as you buy. Shows progress, the
/// estimated vs actual totals and the remaining trip budget. Local-first:
/// ticks and price entries write to Drift and sync when the backend is
/// reachable. Confirmed checkout totals are entered separately from estimates.
class ShoppingModePage extends ConsumerStatefulWidget {
  const ShoppingModePage({super.key});

  @override
  ConsumerState<ShoppingModePage> createState() => _ShoppingModePageState();
}

class _ShoppingModePageState extends ConsumerState<ShoppingModePage> {
  final _store = TextEditingController();
  final _budget = TextEditingController();
  bool _finishing = false;

  String get _myId => ref.read(authUserIdProvider).value ?? 'local';

  @override
  void dispose() {
    _store.dispose();
    _budget.dispose();
    super.dispose();
  }

  String _fmt(double amount) {
    final v = amount.abs();
    final s = v.truncateToDouble() == v
        ? v.toStringAsFixed(0)
        : v.toStringAsFixed(2);
    return amount < 0 ? '-$s' : s;
  }

  Future<void> _startSession() async {
    final hid = ref.read(householdIdProvider);
    if (hid == null) return;
    final lists = ref.read(shoppingListsProvider).value ?? const [];
    final list = lists.where((l) => !l.isArchived).firstOrNull;
    final now = DateTime.now().toUtc();
    await ref
        .read(marketRepositoryProvider)
        .startSession(
          ShoppingSession(
            id: newId(),
            householdId: hid,
            listId: list?.id,
            store: _store.text.trim().isEmpty ? null : _store.text.trim(),
            tripBudget: double.tryParse(_budget.text.trim()),
            startedBy: _myId,
            startedAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<void> _finalize(ShoppingSession session) async {
    if (_finishing) return;
    final l = AppLocalizations.of(context);
    final market = ref.read(marketRepositoryProvider);
    final finance = ref.read(financeRepositoryProvider);
    final backend = ref.read(backendEnabledProvider);
    setState(() => _finishing = true);
    try {
      if (!backend) {
        await market.finalizeSession(session.id);
        return;
      }
      if (finance == null ||
          !finance.supportsWrites ||
          finance.household != session.householdId) {
        throw const StorageFailure();
      }
      final records =
          ref.read(financeSnapshotProvider).value?.records ??
          const <FinanceRecord>[];
      final eligible = <(FinanceRecord, FinanceRecord)>[];
      for (final expense in records.where(
        (r) => r.entity == FinanceEntity.expense,
      )) {
        if (expense.details['shopping_session_id'] != null) continue;
        final receipt = records
            .where(
              (r) =>
                  r.entity == FinanceEntity.receipt &&
                  r.id == expense.details['receipt_id'],
            )
            .firstOrNull;
        if (receipt != null) eligible.add((receipt, expense));
      }
      (FinanceRecord, FinanceRecord)? existing;
      if (eligible.isNotEmpty) {
        final choice = await showModalBottomSheet<int>(
          context: context,
          showDragHandle: true,
          builder: (ctx) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                ListTile(
                  title: Text(l.shoppingCheckoutNew),
                  onTap: () => Navigator.pop(ctx, -1),
                ),
                for (var i = 0; i < eligible.length; i++)
                  ListTile(
                    title: Text(eligible[i].$2.details['label'] as String),
                    subtitle: Text(
                      '${eligible[i].$1.details['purchased_on']} · ${Money.fromMinor(eligible[i].$1.amountMinor, currency: eligible[i].$1.details['currency'] as String)}',
                    ),
                    trailing: const Icon(Icons.receipt_long_outlined),
                    onTap: () => Navigator.pop(ctx, i),
                  ),
              ],
            ),
          ),
        );
        if (!mounted ||
            choice == null ||
            !_sameCheckoutScope(finance, session)) {
          return;
        }
        if (choice >= 0) existing = eligible[choice];
      }
      if (existing case (final receipt, final expense)) {
        final currency = receipt.details['currency'] as String;
        final amount = Money.fromMinor(receipt.amountMinor, currency: currency);
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l.shoppingCheckoutLinkReceipt),
            content: Text('${expense.details['label']} · $amount'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l.marketCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l.shoppingModeFinish),
              ),
            ],
          ),
        );
        if (confirmed != true || !_sameCheckoutScope(finance, session)) return;
        await finance.checkout(
          sessionId: session.id,
          amount: amount,
          date: DateTime.parse(receipt.details['purchased_on'] as String),
          label: expense.details['label'] as String,
          existingReceiptId: receipt.id,
        );
      } else {
        final currency = ref.read(membershipProvider).value?.currency;
        if (currency == null) throw const StorageFailure();
        final draft = await editFinances(
          context,
          FinanceForm.purchase,
          DateTime.now(),
          currency,
          initialDescription: session.store?.trim().isNotEmpty == true
              ? session.store!
              : l.shoppingCheckoutDescription,
          initialStore: session.store ?? '',
          checkout: true,
        );
        if (draft == null || !_sameCheckoutScope(finance, session)) return;
        await finance.checkout(
          sessionId: session.id,
          amount: draft.amount,
          date: draft.date,
          label: draft.description,
          category: draft.category,
          receipt: draft.receipt,
        );
      }
      if (mounted) unawaited(finance.sync());
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.errorGeneric)));
      }
    } finally {
      if (mounted) setState(() => _finishing = false);
    }
  }

  bool _sameCheckoutScope(FinanceRepository finance, ShoppingSession session) =>
      mounted &&
      ref.read(financeRepositoryProvider) == finance &&
      ref.read(activeSessionProvider).value?.id == session.id;

  Future<void> _toggle(ShoppingItem item, {required bool buying}) async {
    double? actualPrice;
    if (buying) {
      actualPrice = await showDialog<double>(
        context: context,
        builder: (_) => _ActualPriceDialog(item: item),
      );
      if (actualPrice == null) return; // cancelled
    }
    final now = DateTime.now().toUtc();
    await ref
        .read(marketRepositoryProvider)
        .updateItem(
          item.copyWith(
            status: buying
                ? ShoppingItemStatus.purchased
                : ShoppingItemStatus.pending,
            actualPrice: buying ? actualPrice : null,
            purchasedBy: buying ? _myId : null,
            purchasedAt: buying ? now : null,
            clearPurchase: !buying,
            clearActualPrice: !buying,
            updatedAt: now,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.watch(marketRealtimeProvider);
    if (ref.watch(backendEnabledProvider)) ref.watch(membershipProvider);
    final sessionAsync = ref.watch(activeSessionProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.shoppingModeTitle)),
      body: sessionAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (session) {
          if (session == null) return _buildStartForm(l10n);
          return _buildActiveSession(l10n, session);
        },
      ),
    );
  }

  Widget _buildStartForm(AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 24),
        Text(l10n.shoppingModeNoSession, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        TextField(
          controller: _store,
          decoration: InputDecoration(
            labelText: l10n.shoppingModeStoreHint,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _budget,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: l10n.shoppingModeBudgetHint,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _startSession,
          icon: const Icon(Icons.shopping_cart_outlined),
          label: Text(l10n.shoppingModeStartCta),
        ),
      ],
    );
  }

  Widget _buildActiveSession(AppLocalizations l10n, ShoppingSession session) {
    final listId = session.listId;
    final itemsAsync = listId == null
        ? const AsyncValue<List<ShoppingItem>>.data([])
        : ref.watch(shoppingItemsProvider(listId));
    final repo = ref.read(marketRepositoryProvider);
    final finance = ref.watch(financeSnapshotProvider).value;
    final checkout = finance?.checkouts[session.id];
    final locked = _finishing || checkout != null;
    return itemsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (items) {
        final pending = items
            .where((i) => i.status == ShoppingItemStatus.pending)
            .toList();
        final done = items
            .where((i) => i.status == ShoppingItemStatus.purchased)
            .toList();
        final estimated = items.fold<double>(
          0,
          (s, i) => s + (i.estimatedPrice ?? 0) * i.quantity,
        );
        final actual = done.fold<double>(
          0,
          (s, i) => s + (i.actualPrice ?? i.estimatedPrice ?? 0) * i.quantity,
        );
        final budget = session.tripBudget;
        final remaining = budget == null ? null : budget - actual;
        final overBudget = remaining != null && remaining < 0;

        Map<String?, List<ShoppingItem>> group(List<ShoppingItem> xs) {
          final m = <String?, List<ShoppingItem>>{};
          for (final i in xs) {
            m.putIfAbsent(i.category, () => []).add(i);
          }
          return m;
        }

        return Column(
          children: [
            Material(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: LinearProgressIndicator(
                            value: items.isEmpty
                                ? 0
                                : done.length / items.length,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          l10n.shoppingModeProgress(done.length, items.length),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 16,
                      children: [
                        Text(l10n.shoppingModeEstimated(_fmt(estimated))),
                        Text(l10n.shoppingModeActual(_fmt(actual))),
                        if (remaining != null)
                          Text(
                            l10n.shoppingModeRemaining(_fmt(remaining)),
                            style: TextStyle(
                              color: overBudget
                                  ? Theme.of(context).colorScheme.error
                                  : null,
                              fontWeight: overBudget ? FontWeight.bold : null,
                            ),
                          ),
                      ],
                    ),
                    if (overBudget)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          l10n.shoppingModeOverBudget,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final entry in group(pending).entries) ...[
                    _CategoryHeader(category: entry.key),
                    for (final item in entry.value)
                      _BigItemTile(
                        item: item,
                        onToggle: locked
                            ? null
                            : () => _toggle(item, buying: true),
                        fmt: _fmt,
                      ),
                  ],
                  if (done.isNotEmpty) ...[
                    _CategoryHeader(
                      category: null,
                      label: l10n.shoppingModeDoneSection(done.length),
                    ),
                    for (final item in done)
                      _BigItemTile(
                        item: item,
                        onToggle: locked
                            ? null
                            : () => _toggle(item, buying: false),
                        fmt: _fmt,
                      ),
                  ],
                ],
              ),
            ),
            if (checkout != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(switch (checkout) {
                  CheckoutSyncState.needsAttention =>
                    l10n.shoppingCheckoutNeedsAttention,
                  CheckoutSyncState.pending => l10n.shoppingCheckoutPending,
                }),
              ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: locked
                            ? null
                            : () => repo.setSessionStatus(
                                session,
                                session.status == ShoppingSessionStatus.paused
                                    ? ShoppingSessionStatus.active
                                    : ShoppingSessionStatus.paused,
                              ),
                        icon: Icon(
                          session.status == ShoppingSessionStatus.paused
                              ? Icons.play_arrow
                              : Icons.pause,
                        ),
                        label: Text(
                          session.status == ShoppingSessionStatus.paused
                              ? l10n.shoppingModeResume
                              : l10n.shoppingModePause,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: locked ? null : () => _finalize(session),
                        icon: const Icon(Icons.check),
                        label: Text(l10n.shoppingModeFinish),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({this.category, this.label});

  final String? category;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        label ?? category ?? '—',
        style: Theme.of(context).textTheme.titleSmall,
      ),
    );
  }
}

class _BigItemTile extends StatelessWidget {
  const _BigItemTile({
    required this.item,
    required this.onToggle,
    required this.fmt,
  });

  final ShoppingItem item;
  final VoidCallback? onToggle;
  final String Function(double) fmt;

  @override
  Widget build(BuildContext context) {
    final bought = item.status == ShoppingItemStatus.purchased;
    final qty = item.quantity.truncateToDouble() == item.quantity
        ? item.quantity.toStringAsFixed(0)
        : item.quantity.toStringAsFixed(1);
    final subtitle = [
      if (item.unit != null) '$qty ${item.unit}' else qty,
      if (bought && item.actualPrice != null) fmt(item.actualPrice!),
      if (!bought && item.estimatedPrice != null) fmt(item.estimatedPrice!),
    ].join(' · ');
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      leading: Checkbox(
        value: bought,
        onChanged: onToggle == null ? null : (_) => onToggle!(),
        visualDensity: VisualDensity.standard,
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      title: Text(
        item.name,
        style: TextStyle(
          fontSize: 18,
          decoration: bought ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: subtitle.isEmpty ? null : Text(subtitle),
      onTap: onToggle,
    );
  }
}

class _ActualPriceDialog extends StatefulWidget {
  const _ActualPriceDialog({required this.item});

  final ShoppingItem item;

  @override
  State<_ActualPriceDialog> createState() => _ActualPriceDialogState();
}

class _ActualPriceDialogState extends State<_ActualPriceDialog> {
  late final TextEditingController _price;

  @override
  void initState() {
    super.initState();
    _price = TextEditingController(
      text: widget.item.estimatedPrice?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.shoppingModeActualPriceTitle),
      content: TextField(
        controller: _price,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(hintText: widget.item.name),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context)
                  .pop(double.tryParse(_price.text.trim()) ?? 0),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    );
  }
}
