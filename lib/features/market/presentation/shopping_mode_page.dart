import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/ids.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../data/market_models.dart';
import '../data/market_providers.dart';

/// Shopping Mode (Phase 3): a focused full-screen flow for the store trip.
/// Start a trip (store + optional budget), then tick items off with big
/// checkboxes, entering the actual price as you buy. Shows progress, the
/// estimated vs actual totals and the remaining trip budget. Local-first:
/// ticks and price entries write to Drift and sync when the backend is
/// reachable; finalize is a server RPC and needs connectivity.
class ShoppingModePage extends ConsumerStatefulWidget {
  const ShoppingModePage({super.key});

  @override
  ConsumerState<ShoppingModePage> createState() => _ShoppingModePageState();
}

class _ShoppingModePageState extends ConsumerState<ShoppingModePage> {
  final _store = TextEditingController();
  final _budget = TextEditingController();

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
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(marketRepositoryProvider).finalizeSession(session.id);
    } on NetworkFailure {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.shoppingModeFinalizeFailed)),
        );
      }
    }
  }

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
                        onToggle: () => _toggle(item, buying: true),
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
                        onToggle: () => _toggle(item, buying: false),
                        fmt: _fmt,
                      ),
                  ],
                ],
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => repo.setSessionStatus(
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
                        onPressed: () => _finalize(session),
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
  final VoidCallback onToggle;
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
        onChanged: (_) => onToggle(),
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
