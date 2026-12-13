import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/settings/digits.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../../household/data/household_providers.dart';
import '../data/inventory_providers.dart';
import '../data/inventory_repository.dart';
import '../domain/inventory_records.dart';

final _tzReady = (() {
  tz_data.initializeTimeZones();
  return tz.UTC;
})();

(tz.Location, bool) _householdLocation(String? name) {
  final utc = _tzReady;
  try {
    if (name != null) return (tz.getLocation(name), false);
  } on tz.LocationNotFoundException {
    // The server uses UTC if a stored name is invalid too.
  }
  return (utc, true);
}

String _unit(AppLocalizations l, String unit) => switch (unit) {
  'piece' => l.inventoryPieces,
  'kg' => l.inventoryKg,
  'l' => l.inventoryL,
  _ => unit,
};

class InventoryPage extends ConsumerStatefulWidget {
  const InventoryPage({super.key});

  @override
  ConsumerState<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends ConsumerState<InventoryPage> {
  late final Timer _clock;
  bool _details = false;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  Future<void> _queue(
    InventoryRepository repo,
    Future<void> Function() operation,
  ) async {
    if (!mounted || ref.read(inventoryRepositoryProvider) != repo) return;
    try {
      await operation();
      unawaited(repo.sync());
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorGeneric)),
        );
      }
    }
  }

  Future<void> _addItem(InventoryRepository repo) async {
    final draft = await showDialog<(String, String)>(
      context: context,
      builder: (_) => const _ItemEditor(),
    );
    if (draft != null) {
      await _queue(repo, () => repo.addItem(draft.$1, draft.$2));
    }
  }

  Future<void> _editBatch(
    InventoryRepository repo,
    InventoryItem item,
    String today,
    _BatchMode mode, [
    InventoryBatch? batch,
  ]) async {
    final draft = await showDialog<(int, String?)>(
      context: context,
      builder: (_) => _BatchEditor(mode, today, batch),
    );
    if (draft == null) return;
    await _queue(
      repo,
      () => switch (mode) {
        _BatchMode.add => repo.addBatch(item.id, draft.$1, draft.$2),
        _BatchMode.use => repo.consume(batch!, draft.$1),
        _BatchMode.correct => repo.correct(
          batch!,
          draft.$1 - batch.quantity,
          draft.$2,
        ),
        _BatchMode.discard => throw StateError(
          "Discard has a separate confirmation",
        ),
      },
    );
  }

  Future<void> _discard(InventoryRepository repo, InventoryBatch batch) async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.inventoryDiscard),
        content: Text(l.inventoryDiscardPrompt),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.marketCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.inventoryDiscard),
          ),
        ],
      ),
    );
    if (confirmed == true) await _queue(repo, () => repo.discard(batch));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = ref.watch(inventoryRepositoryProvider);
    final membership = ref.watch(membershipProvider);
    final digits = ref.watch(settingsProvider).digits;
    final (location, usesUtc) = _householdLocation(membership.value?.timezone);
    final today = inventoryDate(tz.TZDateTime.now(location));
    final body = repo == null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: membership.isLoading
                  ? const CircularProgressIndicator()
                  : Text(l.inventorySetup),
            ),
          )
        : ref
              .watch(inventorySnapshotProvider)
              .when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(child: Text(l.errorGeneric)),
                data: (snapshot) => RefreshIndicator(
                  onRefresh: () async {
                    await repo.sync();
                  },
                  child: ListView(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      12,
                      16,
                      24,
                    ),
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: () => _addItem(repo),
                            icon: const Icon(Icons.add),
                            label: Text(l.inventoryAddItem),
                          ),
                          OutlinedButton(
                            onPressed: () =>
                                setState(() => _details = !_details),
                            child: Text(
                              _details
                                  ? l.inventorySummary
                                  : l.inventoryDetails,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(l.inventoryLastKnown),
                      Text(l.inventoryStockNeeded),
                      if (usesUtc) Text(l.inventoryUtcDates),
                      if (snapshot.pending.isNotEmpty ||
                          !snapshot.initialSyncComplete)
                        TextButton(
                          onPressed: () => repo.sync(),
                          child: Text(l.inventoryRetry),
                        ),
                      for (final pending in snapshot.pending)
                        Card(
                          child: ListTile(
                            title: Text(switch (pending.rejection) {
                              null => l.inventoryPending,
                              'stale' => l.inventoryStale,
                              'imported' => l.receiptStockDuplicate,
                              'duplicate' => l.inventoryDuplicate,
                              _ => l.inventoryRejected,
                            }),
                            subtitle: Text(_pendingLabel(l, snapshot, pending)),
                            trailing: pending.rejection == null
                                ? null
                                : IconButton(
                                    tooltip: l.inventoryRemoveDraft,
                                    icon: const Icon(Icons.close),
                                    onPressed: () => _queue(
                                      repo,
                                      () => repo.dismissRejected(pending.id),
                                    ),
                                  ),
                          ),
                        ),
                      if (snapshot.items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Text(
                            snapshot.initialSyncComplete
                                ? l.inventoryEmpty
                                : l.inventoryFirstSync,
                          ),
                        ),
                      for (final item in snapshot.items)
                        _item(l, repo, snapshot, item, today, digits),
                    ],
                  ),
                ),
              );
    return Scaffold(
      appBar: AppBar(title: Text(l.inventory)),
      body: SafeArea(child: body),
    );
  }

  String _pendingLabel(
    AppLocalizations l,
    InventorySnapshot snapshot,
    InventoryPending pending,
  ) {
    final p = pending.parameters;
    if (p['p_item'] case final InventoryJson item) {
      return item['name'] as String;
    }
    final target = p['p_batch'];
    final batch = target is String
        ? snapshot.batches.where((b) => b.id == target).firstOrNull
        : null;
    final itemId = target is InventoryJson
        ? target['item_id']
        : p['p_item'] ?? batch?.item;
    final name = snapshot.items.where((i) => i.id == itemId).firstOrNull?.name;
    final action = switch (pending.action) {
      'add_inventory_batch' => l.inventoryAddBatch,
      'import_receipt_line_stock' => l.receiptStockAdd,
      'consume_inventory' => l.inventoryUse,
      'discard_inventory_batch' => l.inventoryDiscard,
      _ => l.inventoryCorrect,
    };
    return name == null ? action : '$name: $action';
  }

  Widget _item(
    AppLocalizations l,
    InventoryRepository repo,
    InventorySnapshot snapshot,
    InventoryItem item,
    String today,
    DigitStyle digits,
  ) {
    final batches = snapshot.batches
        .where((b) => b.item == item.id && b.quantity > 0)
        .toList();
    final total = batches
        .where((b) => b.expiry == null || b.expiry!.compareTo(today) >= 0)
        .fold(0, (total, batch) => total + batch.quantity);
    final stock = total == 0
        ? l.inventoryOut
        : total <= 1000
        ? l.inventoryLow
        : l.inventoryHave;
    final quantity = l.inventoryBatchQuantity(
      formatDigits(formatThousandths(total), digits),
      _unit(l, item.unit),
    );
    return Card(
      child: ExpansionTile(
        key: PageStorageKey('inventory:${repo.household}:${item.id}'),
        title: Text(item.name),
        subtitle: Text(_details ? '$stock · $quantity' : stock),
        children: [
          for (final batch in batches)
            _batch(l, repo, item, batch, today, digits),
          if (batches.isEmpty) ListTile(title: Text(l.inventoryNoBatches)),
          ListTile(
            leading: const Icon(Icons.add_circle_outline),
            title: Text(l.inventoryAddBatch),
            onTap: () => _editBatch(repo, item, today, _BatchMode.add),
          ),
        ],
      ),
    );
  }

  Widget _batch(
    AppLocalizations l,
    InventoryRepository repo,
    InventoryItem item,
    InventoryBatch batch,
    String today,
    DigitStyle digits,
  ) {
    final expiry = batch.expiry;
    final day = expiry == null ? null : DateTime.parse('${expiry}T00:00:00Z');
    final days = day?.difference(DateTime.parse('${today}T00:00:00Z')).inDays;
    final label = day == null
        ? l.inventoryNoExpiry
        : l.inventoryExpiryDateValue(
            formatDigits(DateFormat.yMMMd(l.localeName).format(day), digits),
          );
    final warning = days == null
        ? null
        : days < 0
        ? l.inventoryExpired
        : days == 0
        ? l.inventoryToday
        : days <= 7
        ? l.inventorySoon
        : null;
    return ListTile(
      title: Text(
        _details
            ? '$label · ${l.inventoryBatchQuantity(formatDigits(formatThousandths(batch.quantity), digits), _unit(l, item.unit))}'
            : label,
      ),
      subtitle: warning == null ? null : Text(warning),
      trailing: PopupMenuButton<_BatchMode>(
        onSelected: (mode) => mode == _BatchMode.discard
            ? _discard(repo, batch)
            : _editBatch(repo, item, today, mode, batch),
        itemBuilder: (_) => [
          if (days == null || days >= 0)
            PopupMenuItem(value: _BatchMode.use, child: Text(l.inventoryUse)),
          PopupMenuItem(
            value: _BatchMode.correct,
            child: Text(l.inventoryCorrect),
          ),
          PopupMenuItem(
            value: _BatchMode.discard,
            child: Text(l.inventoryDiscard),
          ),
        ],
      ),
    );
  }
}

enum _BatchMode { add, use, correct, discard }

class _ItemEditor extends StatefulWidget {
  const _ItemEditor();
  @override
  State<_ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<_ItemEditor> {
  final _name = TextEditingController();
  String _selectedUnit = 'piece';
  bool _invalid = false;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l.inventoryAddItem),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: 120,
            decoration: InputDecoration(
              labelText: l.inventoryItemName,
              errorText: _invalid ? l.inventoryInvalid : null,
            ),
          ),
          DropdownButtonFormField<String>(
            initialValue: _selectedUnit,
            decoration: InputDecoration(labelText: l.inventoryUnit),
            items: [
              for (final unit in ['piece', 'kg', 'l'])
                DropdownMenuItem(value: unit, child: Text(_unit(l, unit))),
            ],
            onChanged: (unit) {
              if (unit != null) _selectedUnit = unit;
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.marketCancel),
        ),
        FilledButton(
          onPressed: () {
            if (_name.text.trim().isEmpty) {
              setState(() => _invalid = true);
              return;
            }
            Navigator.pop(context, (_name.text.trim(), _selectedUnit));
          },
          child: Text(l.marketSave),
        ),
      ],
    );
  }
}

class _BatchEditor extends StatefulWidget {
  const _BatchEditor(this.mode, this.today, this.batch);
  final _BatchMode mode;
  final String today;
  final InventoryBatch? batch;
  @override
  State<_BatchEditor> createState() => _BatchEditorState();
}

class _BatchEditorState extends State<_BatchEditor> {
  late final TextEditingController _quantity = TextEditingController(
    text: widget.mode == _BatchMode.correct
        ? formatThousandths(widget.batch!.quantity)
        : '1',
  );
  late String? _expiry = widget.batch?.expiry;
  bool _invalid = false;
  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final today = DateTime.parse(widget.today);
    final date = await showDatePicker(
      context: context,
      currentDate: today,
      initialDate: _expiry == null ? today : DateTime.parse(_expiry!),
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (date != null && mounted) setState(() => _expiry = inventoryDate(date));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final title = switch (widget.mode) {
      _BatchMode.add => l.inventoryAddBatch,
      _BatchMode.use => l.inventoryUse,
      _BatchMode.correct => l.inventoryCorrect,
      _BatchMode.discard => l.inventoryDiscard,
    };
    final expiry = _expiry;
    return AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _quantity,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l.inventoryQuantity,
              errorText: _invalid ? l.inventoryInvalid : null,
            ),
          ),
          if (widget.mode != _BatchMode.use) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _chooseDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(
                expiry == null
                    ? l.inventoryExpiry
                    : l.inventoryExpiryDateValue(
                        DateFormat.yMMMd(l.localeName)
                            .format(DateTime.parse(expiry)),
                      ),
              ),
            ),
            if (expiry != null)
              TextButton(
                onPressed: () => setState(() => _expiry = null),
                child: Text(l.inventoryClearExpiry),
              ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.marketCancel),
        ),
        FilledButton(
          onPressed: () {
            final quantity = parseThousandths(_quantity.text);
            final batch = widget.batch;
            if (quantity == null ||
                (quantity == 0 && widget.mode != _BatchMode.correct) ||
                (widget.mode == _BatchMode.use && quantity > batch!.quantity) ||
                (widget.mode == _BatchMode.correct &&
                    quantity == batch!.quantity &&
                    expiry == batch.expiry)) {
              setState(() => _invalid = true);
              return;
            }
            Navigator.pop(context, (quantity, expiry));
          },
          child: Text(l.marketSave),
        ),
      ],
    );
  }
}
