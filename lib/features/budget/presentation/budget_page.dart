import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/scoped_database.dart';
import '../../../core/money/money.dart';
import '../../../core/settings/digits.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/sharing/confirmed_text_share.dart';
import '../../../l10n/app_localizations.dart';
import '../../household/data/household_providers.dart';
import '../../inventory/data/inventory_providers.dart';
import '../../inventory/domain/inventory_records.dart';
import '../../inventory/presentation/receipt_stock_dialog.dart';
import '../../prices/price_history.dart';
import '../data/finance_providers.dart';
import '../data/finance_repository.dart';
import '../domain/finance_records.dart';
import '../domain/receipt_share.dart';
import 'finance_editor.dart';
import 'recorded_receipt_discount.dart';
import 'monthly_report_page.dart';
import 'receipt_metadata_editor.dart';

class BudgetPage extends ConsumerStatefulWidget {
  const BudgetPage({super.key});

  @override
  ConsumerState<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends ConsumerState<BudgetPage> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String? _currency;

  void _shift(int offset) =>
      setState(() => _month = DateTime(_month.year, _month.month + offset));

  String _money(int minor, String currency, DigitStyle digits) => formatDigits(
    Money.fromMinor(minor, currency: currency).toString(),
    digits,
  );

  Future<void> _write(
    FinanceRepository repo,
    FinanceForm mode,
    String currency, {
    FinanceRecord? expense,
  }) async {
    if (!repo.supportsWrites) return;
    final now = DateTime.now();
    final initial =
        mode == FinanceForm.purchase &&
            now.year == _month.year &&
            now.month == _month.month
        ? now
        : _month;
    final draft = await editFinances(context, mode, initial, currency);
    if (!mounted ||
        draft == null ||
        ref.read(financeRepositoryProvider) != repo) {
      return;
    }
    try {
      switch (mode) {
        case FinanceForm.purchase:
          await repo.addPurchase(
            amount: draft.amount,
            date: draft.date,
            label: draft.description,
            category: draft.category,
            receipt: draft.receipt,
          );
        case FinanceForm.budget:
          await repo.setLimit(initial, draft.amount, draft.category);
        case FinanceForm.adjustment:
          await repo.adjust(
            expense!.id,
            draft.adjustment,
            draft.amount,
            draft.description,
          );
      }
      unawaited(repo.sync());
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorGeneric)),
        );
      }
    }
  }

  Future<void> _cancelRejected(FinanceRepository repo, String id) async {
    final l = AppLocalizations.of(context);
    final cancel = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.budgetCancelRejected),
        content: Text(l.budgetCancelRejectedBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.marketCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.budgetCancelRejected),
          ),
        ],
      ),
    );
    if (!mounted ||
        cancel != true ||
        ref.read(financeRepositoryProvider) != repo) {
      return;
    }
    try {
      await repo.cancelRejected(id);
      unawaited(repo.sync());
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.errorGeneric)));
      }
    }
  }

  Future<void> _correctReceipt(
    FinanceRepository repo,
    FinanceRecord receipt,
  ) async {
    final draft = await editReceiptMetadata(context, receipt);
    if (!mounted ||
        draft == null ||
        ref.read(financeRepositoryProvider) != repo) {
      return;
    }
    try {
      await repo.correctReceipt(
        receiptId: receipt.id,
        expectedRevision: (receipt.details['metadata_revision'] as int?) ?? 0,
        store: draft.$1,
        receiptDate: draft.$2,
        reason: draft.$3,
      );
      unawaited(repo.sync());
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorGeneric)),
        );
      }
    }
  }

  Future<void> _reviewIssue(
    FinanceRepository repo,
    FinanceSnapshot snapshot,
    FinanceIssue issue,
    DigitStyle digits,
  ) async {
    final l = AppLocalizations.of(context);
    final parameters = issue.parameters;
    final purchase = parameters['p_purchase'] as FinanceJson?;
    final receipt = parameters['p_receipt'];
    final receiptId = receipt is FinanceJson ? receipt['id'] : receipt;
    final existingReceipt = snapshot.records
        .where((r) => r.entity == FinanceEntity.receipt && r.id == receiptId)
        .firstOrNull;
    final expenseMatches = snapshot.records.where(
      (r) =>
          r.entity == FinanceEntity.expense &&
          ((parameters['p_purchase_key'] != null &&
                  r.details['purchase_key'] == parameters['p_purchase_key']) ||
              (receiptId != null && r.details['receipt_id'] == receiptId) ||
              (parameters['p_shopping_session_id'] != null &&
                  r.details['shopping_session_id'] ==
                      parameters['p_shopping_session_id'])),
    );
    final explanation = switch (issue.reason) {
      'finance_rejected_stale_receipt' => l.budgetReceiptStale,
      'finance_rejected_amount' => l.budgetConflictAmount,
      'finance_rejected_conflict'
          when issue.action == 'record_receipt_line_price' =>
        l.priceDraftConflict,
      'finance_rejected_conflict' => l.budgetConflictLinks,
      _ => l.budgetRejectedInvalid,
    };
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text(l.budgetReviewIssue),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(explanation),
            const SizedBox(height: 12),
            if (purchase != null) ...[
              Text(l.budgetRequestedChange),
              Text(
                "${purchase['label']} · ${purchase['amount']} ${purchase['currency']} · ${purchase['purchased_on']}",
              ),
            ] else if (issue.action == 'correct_receipt_metadata') ...[
              Text(l.budgetRequestedChange),
              Text(
                "${parameters['p_store']} · ${parameters['p_receipt_date']}",
              ),
              Text(parameters['p_reason'] as String),
            ],
            if (existingReceipt != null) ...[
              const SizedBox(height: 12),
              Text(l.budgetReceipt),
              Text(
                "${existingReceipt.details['store'] ?? ''} · ${existingReceipt.details['receipt_date'] ?? existingReceipt.details['purchased_on']}",
              ),
            ],
            if (expenseMatches.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(l.budgetExistingExpenses),
              for (final expense in expenseMatches)
                Text(
                  "${expense.details['label']} · ${_money(expense.amountMinor, expense.details['currency'] as String, digits)} · ${expense.details['purchased_on']}",
                ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.close)),
          if (issue.reason != 'finance_rejected_stale_receipt')
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'retry'),
              child: Text(l.retry),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: Text(l.budgetCancelRejected),
          ),
        ],
      ),
    );
    if (!mounted || ref.read(financeRepositoryProvider) != repo) return;
    if (action == 'cancel') await _cancelRejected(repo, issue.id);
    if (action == 'retry') unawaited(repo.sync(retryRejected: true));
  }

  Future<void> _recordPrice(
    FinanceRepository repo,
    FinanceRecord receipt,
    FinanceJson line,
    String currency,
    DigitStyle digits,
  ) async {
    final draft = await showDialog<(String, String, String)>(
      context: context,
      builder: (context) => LinkPriceDialog(
        line['name'] as String,
        _money(line['total_minor'] as int, currency, digits),
        formatDigits(line['quantity'] as String, digits),
      ),
    );
    if (!mounted ||
        draft == null ||
        ref.read(financeRepositoryProvider) != repo) {
      return;
    }
    try {
      await repo.recordReceiptLinePrice(
        receipt: receipt.id,
        line: line['line_number'] as int,
        product: draft.$1,
        packageSize: draft.$2,
        packageUnit: draft.$3,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).priceDraftQueued),
          ),
        );
      }
      unawaited(repo.sync());
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorGeneric)),
        );
      }
    }
  }

  Future<void> _addReceiptStock(
    FinanceRecord receipt,
    FinanceJson line,
    DigitStyle digits,
  ) async {
    final repo = ref.read(inventoryRepositoryProvider);
    if (repo == null) return;
    final draft = await showDialog<(InventoryItem, int, String?)>(
      context: context,
      builder: (_) => ReceiptStockDialog(
        line['name'] as String,
        formatDigits(line['quantity'] as String, digits),
      ),
    );
    if (!mounted ||
        draft == null ||
        ref.read(inventoryRepositoryProvider) != repo) {
      return;
    }
    try {
      await repo.importReceiptLine(
        receipt.id,
        line['line_number'] as int,
        draft.$1,
        draft.$2,
        draft.$3,
      );
      unawaited(repo.sync());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).receiptStockQueued),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorGeneric)),
        );
      }
    }
  }

  Future<void> _details(
    FinanceRepository repo,
    FinanceSnapshot snapshot,
    FinanceRecord expense,
    String currency,
    DigitStyle digits,
  ) async {
    final receiptId = expense.details['receipt_id'];
    final receipts = snapshot.records.where(
      (row) => row.entity == FinanceEntity.receipt && row.id == receiptId,
    );
    final receipt = receipts.firstOrNull;
    final adjustments = snapshot.records.where(
      (row) =>
          row.entity == FinanceEntity.adjustment &&
          row.details['expense_id'] == expense.id,
    );
    final action = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        final l = AppLocalizations.of(context);
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .8,
            ),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 24),
              children: [
                Text(
                  expense.details['label'] as String,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(_money(expense.amountMinor, currency, digits)),
                if (receipt != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    l.budgetReceipt,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (receipt.details['store'] case final String store)
                    Text(store),
                  Text(l.budgetReceiptDate),
                  Text(
                    (receipt.details['receipt_date'] ??
                            receipt.details['purchased_on'])
                        as String,
                  ),
                  if (receipt.details['corrections']
                      case final List<dynamic> corrections) ...[
                    const SizedBox(height: 12),
                    Text(l.budgetReceiptHistory),
                    Text(l.budgetReceiptOriginal),
                    Text(
                      "${receipt.details['original_store'] ?? ''} · ${receipt.details['purchased_on']}",
                    ),
                    for (final correction in corrections)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          "${correction['store'] ?? ''} · ${correction['receipt_date']}",
                        ),
                        subtitle: Text(correction['reason'] as String),
                      ),
                  ],
                  RecordedReceiptDiscount(
                    receipt: (
                      home: repo.household,
                      actor: repo.actor,
                      id: receipt.id,
                    ),
                    currency: currency,
                    digits: digits,
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.ios_share),
                    onPressed: () => Navigator.of(context).pop('shareReceipt'),
                    label: Text(l.shareReceiptSummary),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop('receipt'),
                    child: Text(l.budgetEditReceipt),
                  ),
                  for (final item in receipt.details['items'] as List<dynamic>)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item['name'] as String),
                      subtitle: Text(
                        item['total_minor'] is int
                            ? '${formatDigits(item['quantity'] as String, digits)} · ${item['price_recorded'] == true ? l.priceSavedWithReceipt : l.priceLinkLine}'
                            : formatDigits(item['quantity'] as String, digits),
                      ),
                      leading: IconButton(
                        tooltip: l.receiptStockAdd,
                        onPressed: () =>
                            Navigator.of(context)
                                .pop(('stock', item as FinanceJson)),
                        icon: const Icon(Icons.inventory_2_outlined),
                      ),
                      onTap:
                          item['total_minor'] is int &&
                              item['price_recorded'] != true
                          ? () => Navigator.of(context).pop(item)
                          : null,
                      trailing: switch (item['total_minor']) {
                        final int total => Text(
                          _money(total, currency, digits),
                        ),
                        _ => null,
                      },
                    ),
                ],
                if (adjustments.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    l.budgetAdjustmentHistory,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final row in adjustments)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        adjustmentLabel(l, row.details['kind'] as String),
                      ),
                      subtitle: Text(row.details['reason'] as String),
                      trailing: Text(_money(row.amountMinor, currency, digits)),
                    ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop('adjust'),
                  child: Text(l.budgetAdjust),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || ref.read(financeRepositoryProvider) != repo) return;
    if (action == 'adjust') {
      await _write(repo, FinanceForm.adjustment, currency, expense: expense);
    }
    if (action is FinanceJson && receipt != null) {
      await _recordPrice(repo, receipt, action, currency, digits);
    }
    if (action case ('stock', final FinanceJson line) when receipt != null) {
      await _addReceiptStock(receipt, line, digits);
    }
    if (action == 'shareReceipt' && receipt != null) {
      await _shareReceipt(repo, receipt, digits);
    }
    if (action == 'receipt' && receipt != null) {
      await _correctReceipt(repo, receipt);
    }
  }

  Future<void> _shareReceipt(
    FinanceRepository repo,
    FinanceRecord receipt,
    DigitStyle digits,
  ) async {
    if (!mounted || ref.read(financeRepositoryProvider) != repo) return;
    final l = AppLocalizations.of(context);
    final text = confirmedReceiptShareText(
      receipt,
      digits,
      title: l.budgetReceipt,
      dateLabel: l.budgetReceiptDate,
      totalLabel: l.shareReceiptTotal,
    );
    if (text == null) return;
    final approved = await confirmTextShare(
      context,
      l.shareReceiptSummary,
      text,
    );
    if (!mounted || !approved || ref.read(financeRepositoryProvider) != repo) {
      return;
    }
    try {
      await ref.read(textShareProvider)(text);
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
    final repository = ref.watch(financeRepositoryProvider);
    final snapshot = ref.watch(financeSnapshotProvider);
    if (snapshot.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.errorGeneric),
            TextButton(
              onPressed: () {
                ref.invalidate(scopedDatabaseProvider);
                ref.invalidate(financeSnapshotProvider);
              },
              child: Text(l.retry),
            ),
          ],
        ),
      );
    }
    if (repository == null || snapshot.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!repository.supportsWrites) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(l.budgetBackendRequired),
        ),
      );
    }
    final current = snapshot.value ?? const FinanceSnapshot();
    final household = ref.watch(membershipProvider).value;
    final baseCurrency = household?.currency ?? 'AED';
    final available = {baseCurrency, ...current.currencies}.toList()..sort();
    final currency = available.contains(_currency) ? _currency! : baseCurrency;
    final canBudget = household?.role == 'owner' || household?.role == 'admin';
    final digits = ref.watch(settingsProvider).digits;
    final ledger = current.month(_month, currency);
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 24),
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => _shift(-1),
              tooltip: l.budgetPreviousMonth,
              icon: const BackButtonIcon(),
            ),
            Expanded(
              child: Text(
                DateFormat.yMMMM(Localizations.localeOf(context).languageCode)
                    .format(_month),
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              onPressed: () => _shift(1),
              tooltip: l.budgetNextMonth,
              icon: Transform.flip(flipX: true, child: const BackButtonIcon()),
            ),
          ],
        ),
        if (available.length > 1)
          DropdownButton<String>(
            value: currency,
            items: [
              for (final value in available)
                DropdownMenuItem(value: value, child: Text(value)),
            ],
            onChanged: (value) => setState(() => _currency = value),
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.budgetMonthlySpend),
          subtitle: Text(
            _money(ledger.spending().minor, currency, digits),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.history),
          title: Text(l.priceHistory),
          subtitle: Text(currency),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => PriceHistoryPage(currency)),
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.assessment_outlined),
          title: Text(l.monthReportTitle),
          onTap: () {
            final selectedMonth = _month;
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => MonthlyReportPage(
                  month: selectedMonth,
                  currency: currency,
                  household: repository.household,
                  actor: repository.actor,
                ),
              ),
            );
          },
        ),
        for (final budget in ledger.budgets)
          Builder(
            builder: (context) {
              final category = budget.details['category'] as String;
              final spent = ledger
                  .spending(category.isEmpty ? null : category)
                  .minor;
              final remaining = budget.amountMinor - spent;
              return Card(
                child: ListTile(
                  title: Text(
                    category.isEmpty ? l.budgetTotalCategory : category,
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l.budgetLimit} ${_money(budget.amountMinor, currency, digits)}',
                      ),
                      Text(
                        '${l.budgetRemaining} ${_money(remaining, currency, digits)}',
                      ),
                      if (remaining < 0)
                        Text(
                          l.budgetOver,
                          style: TextStyle(color: scheme.error),
                        )
                      else if (spent * 5 >= budget.amountMinor * 4)
                        Text(l.budgetNear),
                    ],
                  ),
                ),
              );
            },
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: () =>
                  _write(repository, FinanceForm.purchase, currency),
              icon: const Icon(Icons.add),
              label: Text(l.budgetAddExpense),
            ),
            if (canBudget)
              OutlinedButton(
                onPressed: () =>
                    _write(repository, FinanceForm.budget, currency),
                child: Text(l.budgetSetLimit),
              ),
          ],
        ),
        if (current.pending > 0)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              current.needsAttention ? l.budgetAttention : l.budgetPending,
            ),
            trailing: IconButton(
              onPressed: current.issue == null
                  ? () => unawaited(repository.sync(retryRejected: true))
                  : null,
              tooltip: l.retry,
              icon: const Icon(Icons.refresh),
            ),
          ),
        if (current.issue case final issue?)
          TextButton(
            onPressed: () => _reviewIssue(repository, current, issue, digits),
            child: Text(l.budgetReviewIssue),
          ),
        for (final draft in current.pendingPurchases)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(draft['label'] as String),
            subtitle: Text(l.budgetPending),
            trailing: Text(
              formatDigits(
                Money.parse(
                  draft['amount'] as String,
                  currency: draft['currency'] as String,
                ).toString(),
                digits,
              ),
            ),
          ),
        if (ledger.expenses.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text(l.budgetEmpty),
          ),
        for (final expense in ledger.expenses)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(expense.details['label'] as String),
            subtitle: Text(expense.details['purchased_on'] as String),
            trailing: Text(
              _money(ledger.effectiveMinor(expense), currency, digits),
            ),
            onTap: () =>
                _details(repository, current, expense, currency, digits),
          ),
      ],
    );
  }
}
