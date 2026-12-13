import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/ids.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../data/market_models.dart';
import '../data/market_providers.dart';

/// Market tab (Phase 3): the active shopping list with name-only quick add,
/// catalog suggestions, priorities, grouping by category, purchase toggle,
/// and delete-with-undo. Local-first: every write lands in Drift instantly
/// and syncs when the backend is reachable.
class MarketPage extends ConsumerStatefulWidget {
  const MarketPage({super.key});

  @override
  ConsumerState<MarketPage> createState() => _MarketPageState();
}

final _selectedListIdProvider = StateProvider<String?>((ref) => null);

class _MarketPageState extends ConsumerState<MarketPage> {
  final _quickAddController = TextEditingController();
  final _quickAddFocus = FocusNode();

  @override
  void dispose() {
    _quickAddController.dispose();
    _quickAddFocus.dispose();
    super.dispose();
  }

  String get _myId => ref.read(authUserIdProvider).value ?? 'local';

  Future<void> _addItem(String name, {Product? fromProduct}) async {
    final hid = ref.read(householdIdProvider);
    final lists =
        ref.read(shoppingListsProvider).value ?? const <ShoppingList>[];
    final activeLists = lists.where((l) => !l.isArchived).toList();
    final selected = ref.read(_selectedListIdProvider);
    final listId = activeLists.any((l) => l.id == selected)
        ? selected
        : (activeLists.isEmpty ? null : activeLists.first.id);
    final trimmed = (fromProduct?.name ?? name).trim();
    if (hid == null || listId == null || trimmed.isEmpty) return;
    final now = DateTime.now().toUtc();
    await ref
        .read(marketRepositoryProvider)
        .addItem(
          ShoppingItem(
            id: newId(),
            householdId: hid,
            listId: listId,
            productId: fromProduct?.id,
            name: fromProduct?.name ?? trimmed,
            category: fromProduct?.category,
            unit: fromProduct?.defaultUnit,
            brand: fromProduct?.brand,
            store: fromProduct?.store,
            estimatedPrice:
                fromProduct?.estimatedPrice ?? fromProduct?.lastPrice,
            requestedBy: _myId,
            createdAt: now,
            updatedAt: now,
          ),
        );
    if (mounted) _quickAddController.clear();
    // Offline writes land in the outbox; the global sync badge shows the
    // pending count, so no per-add snackbar here.
  }

  Future<void> _createList() async {
    final l = AppLocalizations.of(context);
    var draftName = '';
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.marketNewList),
        content: TextField(
          autofocus: true,
          onChanged: (value) => draftName = value,
          decoration: InputDecoration(hintText: l.marketListNameHint),
          onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l.marketCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(draftName.trim()),
            child: Text(l.marketCreate),
          ),
        ],
      ),
    );
    if (!mounted || name == null || name.isEmpty) return;
    final hid = ref.read(householdIdProvider);
    if (hid == null) return;
    final id = newId();
    final now = DateTime.now().toUtc();
    await ref
        .read(marketRepositoryProvider)
        .createList(
          ShoppingList(
            id: id,
            householdId: hid,
            name: name,
            createdBy: _myId,
            createdAt: now,
            updatedAt: now,
          ),
        );
    if (mounted) ref.read(_selectedListIdProvider.notifier).state = id;
  }

  Future<String> _listText(ShoppingList list) async {
    final items = await ref
        .read(marketRepositoryProvider)
        .watchItems(list.id)
        .first;
    return [
      list.name,
      for (final item in items)
        '${item.status == ShoppingItemStatus.purchased ? "[x]" : "[ ]"} '
            '${item.name} × ${item.quantity}'
            '${item.unit == null ? "" : " ${item.unit}"}',
    ].join('\n');
  }

  Future<void> _copyList(ShoppingList list) async {
    final text = await _listText(list);
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).marketListCopied)),
    );
  }

  Future<void> _shareList(ShoppingList list) async {
    final text = await _listText(list);
    if (!mounted) return;
    await SharePlus.instance.share(ShareParams(text: text));
  }

  Future<void> _reuseList(ShoppingList source) async {
    final hid = ref.read(householdIdProvider);
    final user = ref.read(authUserIdProvider).value;
    if (hid == null || user == null || source.householdId != hid) return;
    final repo = ref.read(marketRepositoryProvider);
    final items = await repo.watchItems(source.id).first;
    if (!mounted || ref.read(householdIdProvider) != hid) return;
    final now = DateTime.now().toUtc();
    final list = ShoppingList(
      id: newId(),
      householdId: hid,
      name: source.name,
      createdBy: user,
      createdAt: now,
      updatedAt: now,
    );
    await repo.reuseList(list, [
      for (final item in items)
        ShoppingItem(
          id: newId(),
          householdId: hid,
          listId: list.id,
          productId: item.productId,
          name: item.name,
          category: item.category,
          quantity: item.quantity,
          unit: item.unit,
          brand: item.brand,
          store: item.store,
          estimatedPrice: item.estimatedPrice,
          notes: item.notes,
          priority: item.priority,
          sortOrder: item.sortOrder,
          requestedBy: user,
          createdAt: now,
          updatedAt: now,
        ),
    ]);
    if (mounted) {
      ref.read(_selectedListIdProvider.notifier).state = list.id;
    }
  }

  Future<void> _previousLists(List<ShoppingList> lists) async {
    final l = AppLocalizations.of(context);
    final source = await showDialog<ShoppingList>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l.marketPreviousLists),
        children: [
          for (final list in lists)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(list),
              child: Text(list.name),
            ),
        ],
      ),
    );
    if (!mounted || source == null) return;
    await _reuseList(source);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // Keep the Realtime push and auto-sync alive while the tab is open.
    ref.watch(marketRealtimeProvider);
    ref.watch(marketAutoSyncProvider);
    final listsAsync = ref.watch(shoppingListsProvider);

    final lists = listsAsync.value ?? const <ShoppingList>[];
    final activeLists = lists.where((e) => !e.isArchived).toList();
    final selectedId = ref.watch(_selectedListIdProvider);
    final effectiveListId = activeLists.any((e) => e.id == selectedId)
        ? selectedId
        : (activeLists.isEmpty ? null : activeLists.first.id);

    final selectedList = effectiveListId == null
        ? null
        : activeLists.firstWhere((list) => list.id == effectiveListId);
    final archived = lists.where((list) => list.isArchived).toList();

    return Column(
      children: [
        // List selector
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: [
              if (ref.watch(backendEnabledProvider) &&
                  ref.watch(householdIdProvider) != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ActionChip(
                    avatar: const Icon(Icons.local_offer_outlined, size: 18),
                    label: Text(l.offersTitle),
                    onPressed: () => context.push('/market/offers'),
                  ),
                ),
              for (final list in activeLists)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(list.name),
                    selected: list.id == effectiveListId,
                    onSelected: (_) =>
                        ref.read(_selectedListIdProvider.notifier).state =
                            list.id,
                  ),
                ),
              ActionChip(
                avatar: const Icon(Icons.add, size: 18),
                label: Text(l.marketNewList),
                onPressed: _createList,
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8),
                child: ActionChip(
                  avatar: const Icon(Icons.repeat, size: 18),
                  label: Text(l.recurringTitle),
                  onPressed: () => context.push('/market/recurring'),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8),
                child: ActionChip(
                  avatar: const Icon(Icons.shopping_cart_outlined, size: 18),
                  label: Text(l.shoppingModeTitle),
                  onPressed: () => context.push('/market/shopping-mode'),
                ),
              ),
            ],
          ),
        ),
        if (selectedList != null || archived.isNotEmpty)
          Row(
            children: [
              if (archived.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _previousLists(archived),
                  icon: const Icon(Icons.history),
                  label: Text(l.marketPreviousLists),
                ),
              const Spacer(),
              if (selectedList != null)
                PopupMenuButton<String>(
                  tooltip: l.marketListActions,
                  onSelected: (action) async {
                    final repo = ref.read(marketRepositoryProvider);
                    switch (action) {
                      case 'copy':
                        await _copyList(selectedList);
                      case 'share':
                        await _shareList(selectedList);
                      case 'reuse':
                        await _reuseList(selectedList);
                      case 'archive':
                        await repo.archiveList(selectedList.id, true);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'copy', child: Text(l.marketCopyList)),
                    PopupMenuItem(
                      value: 'share',
                      child: Text(l.marketShareList),
                    ),
                    PopupMenuItem(
                      value: 'reuse',
                      child: Text(l.marketReuseList),
                    ),
                    PopupMenuItem(
                      value: 'archive',
                      child: Text(l.marketArchiveList),
                    ),
                  ],
                ),
            ],
          ),
        if (effectiveListId != null) ...[
          _QuickAddField(
            controller: _quickAddController,
            focusNode: _quickAddFocus,
            hint: l.marketQuickAddHint,
            onSubmit: _addItem,
          ),
          Expanded(child: _ItemsList(listId: effectiveListId)),
        ] else
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  listsAsync.isLoading ? '' : l.marketNoListsBody,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _QuickAddField extends ConsumerWidget {
  const _QuickAddField({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final Future<void> Function(String name, {Product? fromProduct}) onSubmit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productsProvider).value ?? const <Product>[];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: RawAutocomplete<Product>(
        textEditingController: controller,
        focusNode: focusNode,
        optionsBuilder: (value) {
          final q = value.text.trim().toLowerCase();
          if (q.isEmpty) return const <Product>[];
          final matches =
              products.where((p) => p.name.toLowerCase().contains(q)).toList()
                ..sort((a, b) => b.timesPurchased.compareTo(a.timesPurchased));
          return matches.take(5);
        },
        displayStringForOption: (p) => p.name,
        onSelected: (p) => onSubmit('', fromProduct: p),
        fieldViewBuilder: (ctx, ctrl, focus, onFieldSubmitted) => TextField(
          controller: ctrl,
          focusNode: focus,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: const Icon(Icons.add_shopping_cart),
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          onSubmitted: (v) => onSubmit(v),
        ),
        optionsViewBuilder: (ctx, select, options) => Align(
          alignment: AlignmentDirectional.topStart,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240, maxWidth: 320),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (ctx, i) {
                  final p = options.elementAt(i);
                  return ListTile(
                    dense: true,
                    title: Text(p.name),
                    subtitle: p.category == null ? null : Text(p.category!),
                    onTap: () => select(p),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemsList extends ConsumerWidget {
  const _ItemsList({required this.listId});

  final String listId;

  Future<void> _togglePurchased(WidgetRef ref, ShoppingItem item) async {
    final myId = ref.read(authUserIdProvider).value ?? 'local';
    final buying = item.status != ShoppingItemStatus.purchased;
    await ref
        .read(marketRepositoryProvider)
        .updateItem(
          item.copyWith(
            status: buying
                ? ShoppingItemStatus.purchased
                : ShoppingItemStatus.pending,
            purchasedBy: buying ? myId : null,
            purchasedAt: buying ? DateTime.now().toUtc() : null,
            clearPurchase: !buying,
          ),
        );
  }

  Future<void> _deleteWithUndo(
    BuildContext context,
    WidgetRef ref,
    ShoppingItem item,
  ) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(marketRepositoryProvider);
    await repo.deleteItem(item.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(l.marketItemDeleted(item.name)),
          action: SnackBarAction(
            label: l.marketUndo,
            onPressed: () => repo.restoreItem(item),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final itemsAsync = ref.watch(shoppingItemsProvider(listId));
    final items = itemsAsync.value ?? const <ShoppingItem>[];
    if (itemsAsync.isLoading && items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l.marketEmptyTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(l.marketEmptyBody, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    final pending = items
        .where((i) => i.status == ShoppingItemStatus.pending)
        .toList();
    final purchased = items
        .where((i) => i.status == ShoppingItemStatus.purchased)
        .toList();

    // Group pending by category, urgent first inside each group.
    final groups = <String, List<ShoppingItem>>{};
    for (final i in pending) {
      groups.putIfAbsent(i.category ?? '', () => []).add(i);
    }
    final groupNames = groups.keys.toList()
      ..sort((a, b) {
        if (a.isEmpty) return 1;
        if (b.isEmpty) return -1;
        return a.compareTo(b);
      });

    return ListView(
      padding: const EdgeInsets.only(bottom: 88),
      children: [
        for (final g in groupNames) ...[
          _SectionHeader(g.isEmpty ? l.marketCategoryOther : g),
          for (final item in groups[g]!) _itemTile(context, ref, l, item),
        ],
        if (purchased.isNotEmpty) ...[
          _SectionHeader(l.marketPurchasedSection(purchased.length)),
          for (final item in purchased) _itemTile(context, ref, l, item),
        ],
      ],
    );
  }

  Widget _itemTile(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    ShoppingItem item,
  ) {
    final bought = item.status == ShoppingItemStatus.purchased;
    final subtitleParts = <String>[
      if (item.quantity != 1) '${item.quantity}',
      if (item.unit != null) item.unit!,
      if (item.estimatedPrice != null) '${item.estimatedPrice}',
      if (item.notes != null && item.notes!.isNotEmpty) item.notes!,
    ];
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Theme.of(context).colorScheme.errorContainer,
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsetsDirectional.only(start: 16),
        child: const Icon(Icons.delete_outline),
      ),
      onDismissed: (_) => _deleteWithUndo(context, ref, item),
      child: ListTile(
        leading: Checkbox(
          value: bought,
          onChanged: (_) => _togglePurchased(ref, item),
        ),
        title: Text(
          item.name,
          style: bought
              ? const TextStyle(decoration: TextDecoration.lineThrough)
              : null,
        ),
        subtitle: subtitleParts.isEmpty
            ? null
            : Text(subtitleParts.join(' · ')),
        trailing: item.priority == ShoppingPriority.urgent
            ? Chip(
                label: Text(l.marketUrgent),
                visualDensity: VisualDensity.compact,
              )
            : null,
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (_) => _ItemEditSheet(item: item),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(title, style: Theme.of(context).textTheme.labelLarge),
    );
  }
}

class _ItemEditSheet extends ConsumerStatefulWidget {
  const _ItemEditSheet({required this.item});
  final ShoppingItem item;

  @override
  ConsumerState<_ItemEditSheet> createState() => _ItemEditSheetState();
}

class _ItemEditSheetState extends ConsumerState<_ItemEditSheet> {
  late final _name = TextEditingController(text: widget.item.name);
  late final _qty = TextEditingController(
    text: widget.item.quantity.toString(),
  );
  late final _unit = TextEditingController(text: widget.item.unit ?? '');
  late final _price = TextEditingController(
    text: widget.item.estimatedPrice?.toString() ?? '',
  );
  late final _notes = TextEditingController(text: widget.item.notes ?? '');
  late bool _urgent = widget.item.priority == ShoppingPriority.urgent;

  @override
  void dispose() {
    _name.dispose();
    _qty.dispose();
    _unit.dispose();
    _price.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    await ref
        .read(marketRepositoryProvider)
        .updateItem(
          widget.item.copyWith(
            name: name,
            quantity: double.tryParse(_qty.text.trim()) ?? 1,
            unit: _unit.text.trim().isEmpty ? null : _unit.text.trim(),
            clearUnit: _unit.text.trim().isEmpty,
            estimatedPrice: double.tryParse(_price.text.trim()),
            notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
            priority: _urgent
                ? ShoppingPriority.urgent
                : ShoppingPriority.normal,
            clearNotes: _notes.text.trim().isEmpty,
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.marketItemEditTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: l.marketQuickAddHint,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _qty,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l.marketQuantity,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _unit,
                  decoration: InputDecoration(
                    labelText: l.marketUnit,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _price,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: l.marketEstimatedPrice,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _notes,
            decoration: InputDecoration(
              labelText: l.marketNotes,
              border: const OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.marketUrgent),
            value: _urgent,
            onChanged: (v) => setState(() => _urgent = v),
          ),
          FilledButton(onPressed: _save, child: Text(l.marketSave)),
        ],
      ),
    );
  }
}
