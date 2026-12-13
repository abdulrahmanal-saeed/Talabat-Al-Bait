import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/finance_records.dart';
import '../../prices/price_history.dart';

enum FinanceForm { purchase, budget, adjustment }

class FinanceDraft {
  const FinanceDraft(
    this.amount,
    this.date,
    this.description,
    this.category,
    this.receipt,
    this.adjustment,
  );

  final Money amount;
  final DateTime date;
  final String description;
  final String? category;
  final FinanceJson? receipt;
  final String adjustment;
}

Future<FinanceDraft?> editFinances(
  BuildContext context,
  FinanceForm mode,
  DateTime initialDate,
  String currency, {
  String initialDescription = '',
  String initialStore = '',
  bool checkout = false,
}) => showModalBottomSheet<FinanceDraft>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => _FinanceEditor(
    mode,
    initialDate,
    currency,
    initialDescription,
    initialStore,
    checkout,
  ),
);

String adjustmentLabel(AppLocalizations l, String kind) => switch (kind) {
  'refund' => l.budgetRefund,
  'partial_refund' => l.budgetPartial,
  'return' => l.budgetReturn,
  _ => l.budgetCorrection,
};

class _FinanceEditor extends StatefulWidget {
  const _FinanceEditor(
    this.mode,
    this.initialDate,
    this.currency,
    this.initialDescription,
    this.initialStore,
    this.checkout,
  );

  final FinanceForm mode;
  final DateTime initialDate;
  final String currency;
  final String initialDescription;
  final String initialStore;
  final bool checkout;

  @override
  State<_FinanceEditor> createState() => _FinanceEditorState();
}

class _FinanceEditorState extends State<_FinanceEditor> {
  final _amount = TextEditingController();
  late final _description = TextEditingController(
    text: widget.initialDescription,
  );
  final _category = TextEditingController();
  late final _store = TextEditingController(text: widget.initialStore);
  late final _currency = TextEditingController(text: widget.currency);
  late DateTime _date = widget.initialDate;
  final _items = <FinanceJson>[];
  String _kind = 'partial_refund';
  bool _receipt = false;
  bool _invalid = false;

  @override
  void dispose() {
    for (final controller in [
      _amount,
      _description,
      _category,
      _store,
      _currency,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Money? _parse() {
    try {
      return Money.parseLocalized(
        _amount.text,
        currency: _currency.text.trim().toUpperCase(),
      );
    } on FormatException {
      return null;
    }
  }

  void _save() {
    final money = _parse();
    final description = _description.text.trim();
    final category = _category.text.trim();
    final negativeAllowed =
        widget.mode == FinanceForm.adjustment && _kind == 'correction';
    if (money == null ||
        money.minor == 0 ||
        (!negativeAllowed && money.isNegative) ||
        money.minor.abs() > (widget.checkout ? 9999999999 : 99999999999999) ||
        !RegExp(r'^[A-Z]{3}$').hasMatch(money.currency) ||
        (widget.mode != FinanceForm.budget && description.isEmpty)) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop(
      FinanceDraft(
        money,
        _date,
        description,
        category.isEmpty ? null : category,
        _receipt ? {'store': _store.text.trim(), 'items': _items} : null,
        _kind,
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (mounted && picked != null) setState(() => _date = picked);
  }

  Future<void> _addLine() async {
    final line = await showDialog<FinanceJson>(
      context: context,
      builder: (context) => const _ReceiptItemDialog(),
    );
    if (mounted && line != null) setState(() => _items.add(line));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final purchase = widget.mode == FinanceForm.purchase;
    final adjustment = widget.mode == FinanceForm.adjustment;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(switch (widget.mode) {
                FinanceForm.purchase =>
                  widget.checkout
                      ? l.shoppingCheckoutTitle
                      : l.budgetAddExpense,
                FinanceForm.budget => l.budgetSetLimit,
                FinanceForm.adjustment => l.budgetAdjust,
              }, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (adjustment)
                DropdownButtonFormField<String>(
                  initialValue: _kind,
                  items: [
                    for (final kind in [
                      'refund',
                      'partial_refund',
                      'return',
                      'correction',
                    ])
                      DropdownMenuItem(
                        value: kind,
                        child: Text(adjustmentLabel(l, kind)),
                      ),
                  ],
                  onChanged: (value) => setState(() => _kind = value ?? _kind),
                ),
              if (purchase || adjustment)
                TextField(
                  controller: _description,
                  maxLength: adjustment ? 300 : 120,
                  decoration: InputDecoration(
                    labelText: adjustment ? l.budgetReason : l.budgetLabel,
                    counterText: '',
                  ),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                maxLength: 16,
                decoration: InputDecoration(
                  labelText: widget.checkout
                      ? l.shoppingCheckoutConfirmedTotal
                      : l.budgetAmount,
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              if (purchase)
                TextField(
                  controller: _currency,
                  maxLength: 3,
                  decoration: InputDecoration(
                    labelText: l.budgetCurrency,
                    counterText: '',
                  ),
                ),
              const SizedBox(height: 12),
              if (!adjustment)
                TextField(
                  controller: _category,
                  maxLength: 60,
                  decoration: InputDecoration(
                    labelText: l.budgetCategory,
                    counterText: '',
                  ),
                ),
              const SizedBox(height: 12),
              if (purchase) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.budgetDate),
                  subtitle: Text(
                    MaterialLocalizations.of(context).formatMediumDate(_date),
                  ),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: _pickDate,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.budgetReceiptToggle),
                  value: _receipt,
                  onChanged: (value) => setState(() => _receipt = value),
                ),
                if (_receipt) ...[
                  TextField(
                    controller: _store,
                    maxLength: 120,
                    decoration: InputDecoration(
                      labelText: l.budgetStore,
                      counterText: '',
                    ),
                  ),
                  for (var i = 0; i < _items.length; i++)
                    ListTile(
                      title: Text(_items[i]['name'] as String),
                      subtitle: _items[i].containsKey('price_product')
                          ? Text(l.priceSaveWithReceipt)
                          : null,
                      trailing: IconButton(
                        tooltip: l.budgetRemoveLine,
                        onPressed: () => setState(() => _items.removeAt(i)),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  if (_items.length < 40)
                    TextButton(onPressed: _addLine, child: Text(l.budgetLine)),
                ],
              ],
              if (_invalid)
                Text(
                  adjustment ? l.budgetInvalidAdjustment : l.budgetInvalid,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              FilledButton(onPressed: _save, child: Text(l.marketSave)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReceiptItemDialog extends StatefulWidget {
  const _ReceiptItemDialog();

  @override
  State<_ReceiptItemDialog> createState() => _ReceiptItemDialogState();
}

class _ReceiptItemDialogState extends State<_ReceiptItemDialog> {
  final _name = TextEditingController();
  final _quantity = TextEditingController();
  final _amount = TextEditingController();
  bool _invalid = false;
  (String, String, String)? _price;

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _matchPrice() async {
    try {
      final name = _name.text.trim();
      final amount = Money.parseLocalized(_amount.text);
      final quantity = Money.parseLocalized(_quantity.text);
      if (name.isEmpty || amount.isNegative || quantity.minor <= 0) {
        setState(() => _invalid = true);
        return;
      }
      final match = await showDialog<(String, String, String)>(
        context: context,
        builder: (_) => LinkPriceDialog(
          name,
          amount.toDecimalString(),
          quantity.toDecimalString(),
        ),
      );
      if (mounted && match != null) {
        setState(() {
          _price = match;
          _invalid = false;
        });
      }
    } on FormatException {
      setState(() => _invalid = true);
    }
  }

  void _save() {
    try {
      final name = _name.text.trim();
      final quantity = Money.parseLocalized(_quantity.text);
      final amount = _amount.text.trim().isEmpty
          ? null
          : Money.parseLocalized(_amount.text);
      if (name.isEmpty ||
          quantity.minor <= 0 ||
          quantity.minor > 99999999999 ||
          (amount != null &&
              (amount.isNegative || amount.minor > 99999999999999))) {
        setState(() => _invalid = true);
        return;
      }
      Navigator.of(context).pop({
        'name': name,
        'quantity': quantity.toDecimalString(),
        if (amount != null) 'line_total': amount.toDecimalString(),
        if (_price case final price?) ...{
          'price_product': price.$1,
          'price_package_size': price.$2,
          'price_package_unit': price.$3,
        },
      });
    } on FormatException {
      setState(() => _invalid = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.budgetLine),
      scrollable: true,
      content: Column(
        children: [
          TextField(
            controller: _name,
            onChanged: (_) {
              setState(() {
                _price = null;
                _invalid = false;
              });
            },
            maxLength: 120,
            decoration: InputDecoration(
              labelText: l.budgetLineName,
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _quantity,
            onChanged: (_) {
              setState(() {
                _price = null;
                _invalid = false;
              });
            },
            maxLength: 12,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l.marketQuantity,
              counterText: '',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            onChanged: (_) {
              setState(() {
                _price = null;
                _invalid = false;
              });
            },
            maxLength: 16,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: _price == null
                  ? l.budgetLineAmount
                  : l.pricePaidLineRequired,
              counterText: '',
            ),
          ),
          if (_price == null)
            TextButton(onPressed: _matchPrice, child: Text(l.priceLinkLine)),
          if (_price != null) ...[
            const SizedBox(height: 12),
            Text(l.priceSaveWithReceipt),
            TextButton.icon(
              onPressed: () => setState(() => _price = null),
              icon: const Icon(Icons.clear),
              label: Text(l.priceRemoveFromReceipt),
            ),
          ],
          if (_invalid) Text(l.errorGeneric),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.marketCancel),
        ),
        FilledButton(onPressed: _save, child: Text(l.marketSave)),
      ],
    );
  }
}
