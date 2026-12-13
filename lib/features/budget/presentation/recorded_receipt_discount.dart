import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/money.dart';
import '../../../core/settings/digits.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../household/data/household_providers.dart';
import '../data/finance_providers.dart';

typedef ReceiptDiscountKey = ({String home, String actor, String id});
typedef MonthDiscountKey = ({
  String home,
  String actor,
  String month,
  String currency,
});

bool _valid(Ref ref, String home, String actor) {
  final auth = ref.watch(authUserIdProvider);
  final membership = ref.watch(membershipProvider);
  return !auth.isLoading &&
      !auth.hasError &&
      auth.value == actor &&
      !membership.isLoading &&
      !membership.hasError &&
      membership.value?.id == home &&
      ref.watch(backendEnabledProvider);
}

final currentReceiptDiscountProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, ReceiptDiscountKey>((ref, key) async {
      if (!_valid(ref, key.home, key.actor)) {
        throw StateError('Receipt discount scope unavailable');
      }
      return ref
          .watch(supabaseClientProvider)
          .rpc<Map<String, dynamic>>(
            'read_receipt_discount',
            params: {'p_household': key.home, 'p_receipt': key.id},
          );
    });

final receiptDiscountMonthProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, MonthDiscountKey>((ref, key) async {
      if (!_valid(ref, key.home, key.actor)) {
        throw StateError('Receipt discount scope unavailable');
      }
      return ref
          .watch(supabaseClientProvider)
          .rpc<Map<String, dynamic>>(
            'monthly_recorded_receipt_discounts',
            params: {
              'p_household': key.home,
              'p_month': key.month,
              'p_currency': key.currency,
            },
          );
    });

/// The write path, isolated so tests and offline builds can replace it.
final recordReceiptDiscountActionProvider =
    Provider<
      Future<void> Function(
        String home,
        String receipt,
        int revision,
        String? amount,
      )
    >((ref) {
      return (home, receipt, revision, amount) => ref
          .read(supabaseClientProvider)
          .rpc<void>(
            'record_receipt_discount',
            params: {
              'p_household': home,
              'p_receipt': receipt,
              'p_expected_revision': revision,
              'p_amount': amount,
            },
          );
    });

class RecordedReceiptDiscount extends ConsumerStatefulWidget {
  const RecordedReceiptDiscount({
    super.key,
    required this.receipt,
    required this.currency,
    required this.digits,
  });
  final ReceiptDiscountKey receipt;
  final String currency;
  final DigitStyle digits;
  @override
  ConsumerState<RecordedReceiptDiscount> createState() =>
      _RecordedReceiptDiscountState();
}

class _RecordedReceiptDiscountState
    extends ConsumerState<RecordedReceiptDiscount> {
  bool _saving = false;
  Future<void> _edit(int revision, int? previous) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(financeRepositoryProvider);
    if (repo?.household != widget.receipt.home ||
        repo?.actor != widget.receipt.actor) {
      return;
    }
    final edited = await showDialog<({String? amount})>(
      context: context,
      builder: (_) =>
          _DiscountEditor(currency: widget.currency, previous: previous),
    );
    if (edited == null ||
        !mounted ||
        !identical(repo, ref.read(financeRepositoryProvider))) {
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(recordReceiptDiscountActionProvider)(
        widget.receipt.home,
        widget.receipt.id,
        revision,
        edited.amount,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.receiptDiscountCheckSave)));
      }
    } finally {
      if (mounted) {
        ref.invalidate(currentReceiptDiscountProvider(widget.receipt));
        ref.invalidate(receiptDiscountMonthProvider);
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = currentReceiptDiscountProvider(widget.receipt);
    final repo = ref.watch(financeRepositoryProvider);
    if (repo?.household != widget.receipt.home ||
        repo?.actor != widget.receipt.actor) {
      return const SizedBox.shrink();
    }
    final value = ref.watch(provider);
    final data = value.isLoading || value.hasError ? null : value.value;
    final minor = int.tryParse(data?['amount_minor']?.toString() ?? '');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(l.receiptDiscountTitle),
      subtitle: Text(
        data == null
            ? l.receiptDiscountUnavailable
            : minor == null
            ? l.receiptDiscountNotRecorded
            : formatDigits(
                Money.fromMinor(minor, currency: widget.currency).toString(),
                widget.digits,
              ),
      ),
      trailing: _saving || value.isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : IconButton(
              icon: Icon(data == null ? Icons.refresh : Icons.edit_outlined),
              tooltip: data == null ? l.retry : l.receiptDiscountEdit,
              onPressed: data == null
                  ? () => ref.invalidate(provider)
                  : () => _edit(data['revision'] as int, minor),
            ),
    );
  }
}

class _DiscountEditor extends StatefulWidget {
  const _DiscountEditor({required this.currency, required this.previous});
  final String currency;
  final int? previous;
  @override
  State<_DiscountEditor> createState() => _DiscountEditorState();
}

class _DiscountEditorState extends State<_DiscountEditor> {
  late final _amount = TextEditingController(
    text: widget.previous == null
        ? ''
        : Money.fromMinor(widget.previous!).toDecimalString(),
  );
  bool _invalid = false;
  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    try {
      final text = _amount.text.trim();
      final parsed = text.isEmpty
          ? null
          : Money.parseLocalized(text, currency: widget.currency);
      if (parsed != null &&
          (parsed.isNegative || parsed.minor > 99999999999999)) {
        throw const FormatException('Invalid receipt discount');
      }
      Navigator.pop(context, (amount: parsed?.toDecimalString()));
    } on FormatException {
      setState(() => _invalid = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l.receiptDiscountEdit),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.receiptDiscountScope),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            maxLength: 15,
            decoration: InputDecoration(
              labelText: l.receiptDiscountTitle,
              suffixText: widget.currency,
              errorText: _invalid ? l.receiptDiscountInvalid : null,
            ),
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

class MonthlyReceiptDiscounts extends ConsumerWidget {
  const MonthlyReceiptDiscounts({
    super.key,
    required this.reportKey,
    required this.digits,
  });
  final MonthDiscountKey reportKey;
  final DigitStyle digits;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final provider = receiptDiscountMonthProvider(reportKey);
    final value = ref.watch(provider);
    final data = value.isLoading || value.hasError ? null : value.value;
    final total = data?['total_minor']?.toString();
    String number(Object? input) => formatDigits('$input', digits);
    String amount(String minor) {
      final value = BigInt.parse(minor);
      final hundred = BigInt.from(100);
      return number(
        '${value ~/ hundred}.${(value % hundred).toString().padLeft(2, '0')} ${reportKey.currency}',
      );
    }

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(l.receiptDiscountMonthTitle),
      subtitle: Text(
        data == null
            ? l.receiptDiscountUnavailable
            : total == null
            ? l.receiptDiscountMonthEmpty
            : l.receiptDiscountCoverage(
                amount(total),
                number(data['recorded']),
                number(data['receipts']),
              ),
      ),
      trailing: value.isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : data == null
          ? IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: l.retry,
              onPressed: () => ref.invalidate(provider),
            )
          : null,
    );
  }
}
