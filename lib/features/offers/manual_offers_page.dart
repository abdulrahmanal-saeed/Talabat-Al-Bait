import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'offer_history_comparison.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/database/scoped_database.dart';
import '../../core/ids.dart';
import '../../core/money/money.dart';
import '../../core/settings/digits.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/supabase/supabase_providers.dart';
import '../../l10n/app_localizations.dart';
import '../budget/data/finance_providers.dart';
import '../budget/domain/finance_records.dart';
import '../household/data/household_providers.dart';
import '../inventory/domain/inventory_records.dart';
import '../market/data/market_models.dart';
import '../market/data/market_providers.dart';

final manualOffersProvider = FutureProvider.autoDispose
    .family<List<FinanceJson>, bool>((ref, archived) async {
      final household = ref.watch(activeHouseholdIdProvider);
      if (household == null || !ref.watch(backendEnabledProvider)) return [];
      final result = await ref
          .watch(supabaseClientProvider)
          .rpc<List<dynamic>>(
            'read_manual_offers',
            params: {'p_household': household, 'p_archived': archived},
          );
      return result.cast<FinanceJson>();
    });

class ManualOffersPage extends ConsumerStatefulWidget {
  const ManualOffersPage({super.key});
  @override
  ConsumerState<ManualOffersPage> createState() => _ManualOffersState();
}

class _ManualOffersState extends ConsumerState<ManualOffersPage> {
  bool _archived = false;

  Future<void> _addOffer(String currency) async {
    final repo = ref.read(financeRepositoryProvider);
    if (repo == null || !repo.supportsWrites) return;
    final draft = await showDialog<FinanceJson>(
      context: context,
      builder: (_) => _OfferEditor(currency),
    );
    if (!mounted ||
        draft == null ||
        ref.read(financeRepositoryProvider) != repo) {
      return;
    }
    final l = AppLocalizations.of(context);
    try {
      await repo.saveManualOffer(draft);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.offersQueued)));
      }
      await repo.sync();
      if (mounted && ref.read(financeRepositoryProvider) == repo) {
        ref.invalidate(manualOffersProvider);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.errorGeneric)));
      }
    }
  }

  Future<void> _addToList(FinanceJson offer) async {
    final household = ref.read(activeHouseholdIdProvider);
    final actor = ref.read(authUserIdProvider).value;
    if (household == null || actor == null) return;
    final l = AppLocalizations.of(context);
    final lists =
        (ref.read(shoppingListsProvider).value ?? const <ShoppingList>[])
            .where((row) => row.householdId == household && !row.isArchived)
            .toList();
    if (lists.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.offersNoList)));
      return;
    }
    final chosen = await showDialog<ShoppingList>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l.offersChooseList),
        children: [
          for (final list in lists)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, list),
              child: Text(list.name),
            ),
        ],
      ),
    );
    if (!mounted ||
        chosen == null ||
        household != ref.read(activeHouseholdIdProvider) ||
        actor != ref.read(authUserIdProvider).value) {
      return;
    }
    final current = ref.read(shoppingListsProvider).value;
    if (current?.any(
          (row) =>
              row.id == chosen.id &&
              row.householdId == household &&
              !row.isArchived,
        ) !=
        true) {
      return;
    }
    try {
      final now = DateTime.now().toUtc();
      await ref
          .read(marketRepositoryProvider)
          .addItem(
            ShoppingItem(
              id: newId(),
              householdId: household,
              listId: chosen.id,
              name: offer['product_name'] as String,
              store: offer['store'] as String,
              requestedBy: actor,
              createdAt: now,
              updatedAt: now,
            ),
          );
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.offersListSaved)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.errorGeneric)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final household = ref.watch(membershipProvider).value;
    final canCompare =
        ref.watch(activeHouseholdIdProvider) != null &&
        ref.watch(authUserIdProvider).value != null;
    final offers = ref.watch(manualOffersProvider(_archived));
    ref.watch(shoppingListsProvider);
    final digits = ref.watch(settingsProvider).digits;
    final sync = ref.watch(financeSnapshotProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(l.offersTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l.offersManualOnly),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (household != null)
                  FilledButton.icon(
                    onPressed: () => _addOffer(household.currency),
                    icon: const Icon(Icons.add),
                    label: Text(l.offersAdd),
                  ),
                OutlinedButton(
                  onPressed: () => setState(() => _archived = !_archived),
                  child: Text(_archived ? l.offersCurrent : l.offersArchive),
                ),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(manualOffersProvider(_archived)),
                  child: Text(l.offersRefresh),
                ),
              ],
            ),
            if ((sync?.pendingOffers ?? 0) > 0) Text(l.offersPending),
            if ((sync?.rejectedOffers ?? 0) > 0) Text(l.offersDraftRejected),
            if (_archived)
              Text(
                l.offersArchive,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            offers.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => Text(l.errorGeneric),
              data: (rows) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (rows.isEmpty)
                    Text(_archived ? l.offersNoArchive : l.offersEmpty),
                  if (rows.length == 100) Text(l.offersLatest),
                  for (final row in rows)
                    _card(context, l, row, digits, canCompare),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(
    BuildContext context,
    AppLocalizations l,
    FinanceJson row,
    DigitStyle digits,
    bool canCompare,
  ) {
    String money(int minor) => formatDigits(
      Money.fromMinor(minor, currency: row['currency'] as String).toString(),
      digits,
    );
    final paid = row['offer_minor'] as int;
    final original = row['original_minor'] as int?;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              row['product_name'] as String,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(row['store'] as String),
            Text(l.offersPriceLabel(money(paid))),
            if (original != null) ...[
              Text(l.offersOriginalLabel(money(original))),
              Text(l.offersSavings(money(original - paid))),
            ],
            if (row['starts_on'] case final String start)
              Text(l.offersStartsLabel(formatDigits(start, digits))),
            if (row['expires_on'] case final String end)
              Text(l.offersEndsLabel(formatDigits(end, digits))),
            if (row['state'] == 'upcoming') Text(l.offersNotStarted),
            if (row['state'] == 'expired') Text(l.offersExpired),
            if (row['notes'] case final String notes) Text(notes),
            if (row['source_link'] case final String link) ...[
              Text(l.offersUnverifiedSource),
              SelectableText(link),
            ],
            if (canCompare)
              TextButton(
                onPressed: () => showOfferComparison(context, ref, row, digits),
                child: Text(l.offersCompare),
              ),
            if (row['state'] != 'expired')
              TextButton(
                onPressed: () => _addToList(row),
                child: Text(l.offersToList),
              ),
          ],
        ),
      ),
    );
  }
}

class _OfferEditor extends StatefulWidget {
  const _OfferEditor(this.currency);
  final String currency;
  @override
  State<_OfferEditor> createState() => _OfferEditorState();
}

class _OfferEditorState extends State<_OfferEditor> {
  final _name = TextEditingController();
  final _store = TextEditingController();
  final _offer = TextEditingController();
  final _original = TextEditingController();
  final _source = TextEditingController();
  final _notes = TextEditingController();
  DateTime? _start;
  DateTime? _end;
  bool _invalid = false;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _store,
      _offer,
      _original,
      _source,
      _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pick(bool first) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (first ? _start : _end) ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (picked != null && mounted) {
      setState(() {
        if (first) {
          _start = picked;
        } else {
          _end = picked;
        }
      });
    }
  }

  void _save() {
    try {
      final name = _name.text.trim();
      final store = _store.text.trim();
      final source = _source.text.trim();
      final uri = Uri.tryParse(source);
      final offer = Money.parseLocalized(
        _offer.text,
        currency: widget.currency,
      );
      final original = _original.text.trim().isEmpty
          ? null
          : Money.parseLocalized(_original.text, currency: widget.currency);
      final start = _start;
      final end = _end;
      if (name.isEmpty ||
          store.isEmpty ||
          offer.minor < 0 ||
          offer.minor > 99999999999999 ||
          (original != null &&
              (original.minor < offer.minor ||
                  original.minor > 99999999999999)) ||
          (start != null && end != null && end.isBefore(start)) ||
          (source.isNotEmpty &&
              (uri == null ||
                  !uri.hasAuthority ||
                  uri.host.isEmpty ||
                  uri.userInfo.isNotEmpty ||
                  !['https', 'http'].contains(uri.scheme) ||
                  RegExp(r'\s').hasMatch(source)))) {
        throw const FormatException();
      }
      Navigator.pop(context, <String, dynamic>{
        'product_name': name,
        'store': store,
        'currency': widget.currency,
        'offer_price': offer.toDecimalString(),
        if (original != null) 'original_price': original.toDecimalString(),
        if (start != null) 'starts_on': inventoryDate(start),
        if (end != null) 'expires_on': inventoryDate(end),
        if (source.isNotEmpty) 'source_link': source,
        if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
      });
    } on FormatException {
      setState(() => _invalid = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const decimal = TextInputType.numberWithOptions(decimal: true);
    return AlertDialog(
      scrollable: true,
      title: Text(l.offersAdd),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            maxLength: 120,
            decoration: InputDecoration(labelText: l.inventoryItemName),
          ),
          TextField(
            controller: _store,
            maxLength: 120,
            decoration: InputDecoration(labelText: l.offersStore),
          ),
          TextField(
            controller: _offer,
            keyboardType: decimal,
            maxLength: 15,
            decoration: InputDecoration(
              labelText: l.offersPriceLabel(widget.currency),
            ),
          ),
          TextField(
            controller: _original,
            keyboardType: decimal,
            maxLength: 15,
            decoration: InputDecoration(
              labelText: l.offersOriginalLabel(widget.currency),
            ),
          ),
          for (final (start, date, label) in [
            (true, _start, l.offersStarts),
            (false, _end, l.offersEnds),
          ])
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => _pick(start),
                    child: Text(
                      date == null ? label : '$label: ${inventoryDate(date)}',
                    ),
                  ),
                ),
                if (date != null)
                  IconButton(
                    tooltip: l.close,
                    icon: const Icon(Icons.clear),
                    onPressed: () => setState(() {
                      if (start) {
                        _start = null;
                      } else {
                        _end = null;
                      }
                    }),
                  ),
              ],
            ),
          TextField(
            controller: _source,
            maxLength: 1000,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(labelText: l.offersSource),
          ),
          TextField(
            controller: _notes,
            maxLength: 500,
            decoration: InputDecoration(labelText: l.offersNotes),
          ),
          if (_invalid)
            Text(
              l.offersInvalid,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.marketCancel),
        ),
        FilledButton(onPressed: _save, child: Text(l.marketSave)),
      ],
    );
  }
}
