import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/scoped_database.dart';
import '../../../core/money/money.dart';
import '../../../core/settings/digits.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../../household/data/household_providers.dart';
import '../data/finance_providers.dart';
import '../data/finance_repository.dart';
import '../domain/finance_records.dart';
import 'finance_editor.dart';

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
    final addAdjustment = await showModalBottomSheet<bool>(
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
                  for (final item in receipt.details['items'] as List<dynamic>)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item['name'] as String),
                      subtitle: Text(
                        formatDigits(item['quantity'] as String, digits),
                      ),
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
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(l.budgetAdjust),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (mounted &&
        addAdjustment == true &&
        ref.read(financeRepositoryProvider) == repo) {
      await _write(repo, FinanceForm.adjustment, currency, expense: expense);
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
              onPressed: () => unawaited(repository.sync(retryRejected: true)),
              tooltip: l.retry,
              icon: const Icon(Icons.refresh),
            ),
          ),
        if (current.rejectedOperation case final id?)
          TextButton(
            onPressed: () => _cancelRejected(repository, id),
            child: Text(l.budgetCancelRejected),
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
