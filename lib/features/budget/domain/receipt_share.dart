import '../../../core/money/money.dart';
import '../../../core/settings/digits.dart';
import 'finance_records.dart';

String? confirmedReceiptShareText(
  FinanceRecord receipt,
  DigitStyle digits, {
  required String title,
  required String dateLabel,
  required String totalLabel,
}) {
  final data = receipt.details;
  final currency = data['currency'];
  final date = data['receipt_date'] ?? data['purchased_on'];
  final items = data['items'];
  if (receipt.entity != FinanceEntity.receipt ||
      currency is! String ||
      date is! String ||
      items is! List) {
    return null;
  }
  String money(int minor) => formatDigits(
    Money.fromMinor(minor, currency: currency).toString(),
    digits,
  );
  return [
    title,
    if (data['store'] case final String store when store.trim().isNotEmpty)
      store,
    '$dateLabel: ${formatDigits(date, digits)}',
    '$totalLabel: ${money(receipt.amountMinor)}',
    for (final item in items)
      if (item case {
        'name': final String name,
        'quantity': final String quantity,
      })
        '$name × ${formatDigits(quantity, digits)}${item['total_minor'] is int ? ' · ${money(item['total_minor'] as int)}' : ''}',
  ].join('\n');
}
