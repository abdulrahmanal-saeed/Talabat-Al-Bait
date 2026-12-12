import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/finance_records.dart';

Future<(String, DateTime, String)?> editReceiptMetadata(
  BuildContext context,
  FinanceRecord receipt,
) => showDialog<(String, DateTime, String)>(
  context: context,
  builder: (_) => _ReceiptMetadataEditor(receipt),
);

class _ReceiptMetadataEditor extends StatefulWidget {
  const _ReceiptMetadataEditor(this.receipt);
  final FinanceRecord receipt;

  @override
  State<_ReceiptMetadataEditor> createState() => _ReceiptMetadataEditorState();
}

class _ReceiptMetadataEditorState extends State<_ReceiptMetadataEditor> {
  late final _store = TextEditingController(
    text: widget.receipt.details['store'] as String?,
  );
  final _reason = TextEditingController();
  late DateTime _date = DateTime.parse(
    (widget.receipt.details['receipt_date'] ??
            widget.receipt.details['purchased_on'])
        as String,
  );
  bool _required = false;

  @override
  void dispose() {
    _store.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(_date.year < 1900 ? _date.year : 1900),
      lastDate: DateTime(_date.year > 2200 ? _date.year : 2200, 12, 31),
    );
    if (mounted && selected != null) setState(() => _date = selected);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.budgetEditReceipt),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.budgetReceiptMetadataOnly),
          const SizedBox(height: 16),
          TextField(
            controller: _store,
            maxLength: 120,
            decoration: InputDecoration(labelText: l.budgetStore),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.budgetReceiptDate),
            subtitle: Text(
              MaterialLocalizations.of(context).formatMediumDate(_date),
            ),
            trailing: const Icon(Icons.calendar_today_outlined),
            onTap: _pickDate,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reason,
            maxLength: 300,
            decoration: InputDecoration(
              labelText: l.budgetReason,
              errorText: _required ? l.budgetReceiptReasonRequired : null,
            ),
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
            if (_reason.text.trim().isEmpty) {
              setState(() => _required = true);
              return;
            }
            Navigator.pop(context, (
              _store.text.trim(),
              _date,
              _reason.text.trim(),
            ));
          },
          child: Text(l.marketSave),
        ),
      ],
    );
  }
}
