import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/ids.dart';
import '../../../core/settings/digits.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../../household/data/household_providers.dart';
import '../../market/data/market_models.dart';
import '../../market/data/market_providers.dart';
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

const _places = [
  'fridge',
  'freezer',
  'kitchen',
  'pantry',
  'bathroom',
  'cleaning',
  'custom',
];

String _placeLabel(AppLocalizations l, (String?, String?) location) =>
    switch (location.$1) {
      'fridge' => l.inventoryFridge,
      'freezer' => l.inventoryFreezer,
      'kitchen' => l.inventoryKitchen,
      'pantry' => l.inventoryPantry,
      'bathroom' => l.inventoryBathroom,
      'cleaning' => l.inventoryCleaning,
      'custom' => location.$2 ?? l.inventoryCustomLocation,
      _ => l.inventoryNoLocation,
    };

typedef _ItemDraft = (String, String, int?, (String?, String?), String);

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
    final draft = await showDialog<_ItemDraft>(
      context: context,
      builder: (_) => const _ItemEditor(),
    );
    if (draft != null) {
      await _queue(
        repo,
        () => repo.addItem(
          draft.$1,
          draft.$2,
          lowStockThreshold: draft.$3,
          storagePlace: draft.$4.$1,
          customPlace: draft.$4.$2,
          stockNote: draft.$5.isEmpty ? null : draft.$5,
        ),
      );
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
    if (repo != null && ref.watch(authUserIdProvider).value != null) {
      ref.watch(shoppingListsProvider);
    }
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
                      for (final entry in _groups(l, snapshot.items)) ...[
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: 8,
                            top: 12,
                            bottom: 3,
                          ),
                          child: Text(
                            _placeLabel(l, entry.key),
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        for (final item in entry.value)
                          _item(l, repo, snapshot, item, today, digits),
                      ],
                    ],
                  ),
                ),
              );
    return Scaffold(
      appBar: AppBar(title: Text(l.inventory)),
      body: SafeArea(child: body),
    );
  }

  Iterable<MapEntry<(String?, String?), List<InventoryItem>>> _groups(
    AppLocalizations l,
    List<InventoryItem> items,
  ) {
    final groups = <(String?, String?), List<InventoryItem>>{};
    for (final item in items) {
      (groups[item.location] ??= []).add(item);
    }
    return groups.entries.toList()..sort((a, b) {
      if (a.key.$1 == null) return b.key.$1 == null ? 0 : 1;
      if (b.key.$1 == null) return -1;
      return _placeLabel(
        l,
        a.key,
      ).toLowerCase().compareTo(_placeLabel(l, b.key).toLowerCase());
    });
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
    final threshold = item.lowStockThreshold;
    final stock = total == 0
        ? l.inventoryOut
        : threshold != null && total <= threshold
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
          if (item.stockNote case final note?)
            ListTile(title: Text(l.inventoryStockNote), subtitle: Text(note)),
          for (final batch in batches)
            _batch(l, repo, item, batch, today, digits),
          if (batches.isEmpty) ListTile(title: Text(l.inventoryNoBatches)),
          ListTile(
            leading: const Icon(Icons.add_circle_outline),
            title: Text(l.inventoryAddBatch),
            onTap: () => _editBatch(repo, item, today, _BatchMode.add),
          ),
          if ((total == 0 || (threshold != null && total <= threshold)) &&
              ref.watch(authUserIdProvider).value == repo.actor)
            ListTile(
              leading: const Icon(Icons.shopping_cart_outlined),
              title: Text(l.inventoryRestockShopping),
              onTap: () => _restock(repo, item),
            ),
          ListTile(
            leading: const Icon(Icons.history),
            title: Text(l.inventoryMovements),
            onTap: () => _movements(item),
          ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(l.inventoryEditItem),
            onTap: () => _editItem(repo, item),
          ),
        ],
      ),
    );
  }

  Future<void> _restock(InventoryRepository repo, InventoryItem item) async {
    if (ref.read(inventoryRepositoryProvider) != repo ||
        ref.read(authUserIdProvider).value != repo.actor) {
      return;
    }
    final l = AppLocalizations.of(context);
    void notice(String message) =>
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
    final available = ref.read(shoppingListsProvider);
    final active = available.value
        ?.where(
          (list) => list.householdId == repo.household && !list.isArchived,
        )
        .toList();
    if (active == null || available.hasError) {
      notice(l.inventoryShoppingListsUnavailable);
      return;
    }
    if (active.isEmpty) {
      notice(l.offersNoList);
      return;
    }
    final chosen = await showDialog<ShoppingList>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l.offersChooseList),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(l.inventoryRestockHint(item.name)),
          ),
          for (final list in active)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, list),
              child: Text(list.name),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l.marketCancel),
          ),
        ],
      ),
    );
    if (!mounted ||
        chosen == null ||
        ref.read(inventoryRepositoryProvider) != repo ||
        ref.read(authUserIdProvider).value != repo.actor) {
      return;
    }
    final current = ref.read(shoppingListsProvider);
    if (current.hasError ||
        current.value?.any(
              (list) =>
                  list.id == chosen.id &&
                  list.householdId == repo.household &&
                  !list.isArchived,
            ) !=
            true) {
      notice(l.inventoryShoppingListsUnavailable);
      return;
    }
    try {
      final now = DateTime.now().toUtc();
      await ref
          .read(marketRepositoryProvider)
          .addItem(
            ShoppingItem(
              id: newId(),
              householdId: repo.household,
              listId: chosen.id,
              name: item.name,
              requestedBy: repo.actor,
              createdAt: now,
              updatedAt: now,
            ),
          );
      if (mounted && ref.read(inventoryRepositoryProvider) == repo) {
        notice(l.offersListSaved);
      }
    } catch (_) {
      if (mounted && ref.read(inventoryRepositoryProvider) == repo) {
        notice(l.errorGeneric);
      }
    }
  }

  Future<void> _editItem(InventoryRepository repo, InventoryItem item) async {
    final draft = await showDialog<_ItemDraft>(
      context: context,
      builder: (_) => _ItemEditor(item: item),
    );
    if (draft != null) {
      await _queue(
        repo,
        () => repo.editItem(
          item,
          draft.$1,
          draft.$3,
          location: draft.$4,
          stockNote: draft.$5,
        ),
      );
    }
  }

  Future<void> _movements(InventoryItem item) async {
    final repo = ref.read(inventoryRepositoryProvider);
    if (repo == null) return;
    final history = repo.movements(item.id);
    final digits = ref.read(settingsProvider).digits;
    await showDialog<void>(
      context: context,
      builder: (context) {
        final l = AppLocalizations.of(context);
        String kindLabel(InventoryMovement m) => switch (m.kind) {
          'add' => l.inventoryAddBatch,
          'consume' => l.inventoryUse,
          'discard' => l.inventoryDiscard,
          _ => l.inventoryCorrect,
        };
        String displayExpiry(String? date) => date == null
            ? l.inventoryNoExpiry
            : formatDigits(
                DateFormat.yMMMd(l.localeName).format(DateTime.parse(date)),
                digits,
              );
        String movementDetails(InventoryMovement movement) => [
          formatDigits(
            DateFormat.yMMMd(l.localeName).add_Hm().format(movement.at),
            digits,
          ),
          if (movement.kind == 'correct' &&
              movement.previousExpiry != movement.resultingExpiry)
            l.inventoryExpiryChanged(
              displayExpiry(movement.previousExpiry),
              displayExpiry(movement.resultingExpiry),
            ),
          ?movement.reason,
        ].join('\n');
        return AlertDialog(
          scrollable: true,
          title: Text('${l.inventoryMovements} · ${item.name}'),
          content: FutureBuilder<List<InventoryMovement>?>(
            future: history,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final rows = snapshot.data;
              if (rows == null) return Text(l.inventoryMovementsOffline);
              if (rows.isEmpty) return Text(l.inventoryNoMovements);
              return SizedBox(
                width: 320,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l.inventoryRecentMovements),
                    for (final m in rows)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${kindLabel(m)} · ${l.inventoryBatchQuantity('\u2066${formatDigits(formatThousandths(m.delta), digits)}\u2069', _unit(l, item.unit))}',
                        ),
                        subtitle: Text(movementDetails(m)),
                      ),
                  ],
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.close),
            ),
          ],
        );
      },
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
  const _ItemEditor({this.item});
  final InventoryItem? item;
  @override
  State<_ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<_ItemEditor> {
  late final _name = TextEditingController(text: widget.item?.name ?? '');
  late final _threshold = TextEditingController(
    text: widget.item?.lowStockThreshold == null
        ? ''
        : formatThousandths(widget.item!.lowStockThreshold!),
  );
  late String _selectedUnit = widget.item?.unit ?? 'piece';
  late String _place = widget.item?.storagePlace ?? '';
  late final _customPlace = TextEditingController(
    text: widget.item?.customPlace,
  );
  late final _note = TextEditingController(text: widget.item?.stockNote);
  bool _invalidPlace = false;
  bool _invalid = false;
  bool _invalidThreshold = false;
  @override
  void dispose() {
    _name.dispose();
    _threshold.dispose();
    _customPlace.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.item == null ? l.inventoryAddItem : l.inventoryEditItem,
      ),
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
              for (final unit
                  in widget.item == null
                      ? ['piece', 'kg', 'l']
                      : [_selectedUnit])
                DropdownMenuItem(value: unit, child: Text(_unit(l, unit))),
            ],
            onChanged: widget.item == null
                ? (unit) {
                    if (unit != null) setState(() => _selectedUnit = unit);
                  }
                : null,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _threshold,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              if (_invalidThreshold) {
                setState(() => _invalidThreshold = false);
              }
            },
            decoration: InputDecoration(
              labelText: l.inventoryLowStockThreshold(_unit(l, _selectedUnit)),
              errorText: _invalidThreshold ? l.inventoryInvalid : null,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _place,
            decoration: InputDecoration(labelText: l.inventoryStorageLocation),
            isExpanded: true,
            items: [
              for (final place in ['', ..._places])
                DropdownMenuItem(
                  value: place,
                  child: Text(
                    _placeLabel(l, (place, null)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) => setState(() {
              _place = value ?? '';
              _invalidPlace = false;
            }),
          ),
          if (_place == 'custom') ...[
            const SizedBox(height: 12),
            TextField(
              controller: _customPlace,
              maxLength: 60,
              onChanged: (_) {
                if (_invalidPlace) setState(() => _invalidPlace = false);
              },
              decoration: InputDecoration(
                labelText: l.inventoryCustomLocationName,
                errorText: _invalidPlace
                    ? l.inventoryCustomLocationRequired
                    : null,
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            maxLength: 300,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(labelText: l.inventoryStockNote),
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
            final text = _threshold.text.trim();
            final threshold = text.isEmpty ? null : parseThousandths(text);
            if (text.isNotEmpty && (threshold == null || threshold <= 0)) {
              setState(() => _invalidThreshold = true);
              return;
            }
            final custom = _place == 'custom' ? _customPlace.text.trim() : null;
            if (custom != null && custom.isEmpty) {
              setState(() => _invalidPlace = true);
              return;
            }
            Navigator.pop(context, (
              _name.text.trim(),
              _selectedUnit,
              threshold,
              (_place.isEmpty ? null : _place, custom),
              _note.text.trim(),
            ));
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
