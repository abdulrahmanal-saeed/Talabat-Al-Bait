import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../data/inventory_providers.dart';
import '../domain/inventory_records.dart';

class ReceiptStockDialog extends ConsumerStatefulWidget {
  const ReceiptStockDialog(this.line, this.receiptQuantity, {super.key});
  final String line;
  final String receiptQuantity;

  @override
  ConsumerState<ReceiptStockDialog> createState() => _ReceiptStockDialogState();
}

class _ReceiptStockDialogState extends ConsumerState<ReceiptStockDialog> {
  final _quantity = TextEditingController();
  String? _id;
  DateTime? _expiry;
  bool _invalid = false;

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final snapshot = ref.watch(inventorySnapshotProvider);
    final items = snapshot.value?.items ?? const <InventoryItem>[];
    final selected = items.where((item) => item.id == _id).firstOrNull;
    String unitLabel(String unit) => switch (unit) {
      'piece' => l.inventoryPieces,
      'l' => l.inventoryL,
      'kg' => l.inventoryKg,
      _ => unit,
    };
    return AlertDialog(
      scrollable: true,
      title: Text(l.receiptStockAdd),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.line),
          Text(l.receiptStockReference(widget.receiptQuantity)),
          Text(l.receiptStockConfirm),
          if (snapshot.isLoading)
            const LinearProgressIndicator()
          else if (snapshot.hasError)
            Text(l.errorGeneric)
          else if (items.isEmpty)
            Text(l.receiptStockNoItems)
          else
            DropdownButton<String>(
              value: selected?.id,
              isExpanded: true,
              hint: Text(l.receiptStockChoose),
              items: [
                for (final item in items)
                  DropdownMenuItem(
                    value: item.id,
                    child: Text(
                      '${item.name} (${unitLabel(item.unit)})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (id) => setState(() {
                _id = id;
                _quantity.clear();
                _invalid = false;
              }),
            ),
          if (selected != null) ...[
            TextField(
              controller: _quantity,
              onChanged: (_) {
                if (_invalid) setState(() => _invalid = false);
              },
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText:
                    '${l.inventoryQuantity} (${unitLabel(selected.unit)})',
                errorText: _invalid ? l.inventoryInvalid : null,
              ),
            ),
            TextButton(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _expiry ?? DateTime.now(),
                  firstDate: DateTime(1900),
                  lastDate: DateTime(2200),
                );
                if (mounted && picked != null) setState(() => _expiry = picked);
              },
              child: Text(
                _expiry == null ? l.inventoryExpiry : inventoryDate(_expiry!),
              ),
            ),
            if (_expiry != null)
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
          onPressed: selected == null
              ? null
              : () {
                  final value = parseThousandths(_quantity.text);
                  if (value == null || value <= 0) {
                    setState(() => _invalid = true);
                    return;
                  }
                  Navigator.pop(context, (
                    selected,
                    value,
                    _expiry == null ? null : inventoryDate(_expiry!),
                  ));
                },
          child: Text(l.receiptStockAdd),
        ),
      ],
    );
  }
}
