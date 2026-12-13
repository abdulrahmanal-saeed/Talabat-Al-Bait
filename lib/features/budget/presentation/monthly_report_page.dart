import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/money/money.dart';
import '../../../core/settings/digits.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../../food/data/food_providers.dart';
import '../../food/domain/monthly_meal_summary.dart';
import '../../household/data/household_providers.dart';
import '../../food/presentation/meal_estimate_history.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../tasks/monthly_task_report_section.dart';
import '../../inventory/presentation/stock_report_section.dart';
import '../../inventory/presentation/inventory_activity_section.dart';
import '../../market/report/monthly_trip_report.dart';
import '../../prices/monthly_price_report_section.dart';
import '../data/finance_providers.dart';
import 'finance_date_range_page.dart';
import '../domain/annual_comparison.dart';
import '../domain/monthly_report.dart';
import '../domain/monthly_receipt_summary.dart';
import 'recorded_receipt_discount.dart';
import '../domain/monthly_report_csv.dart';
import '../domain/monthly_report_xlsx.dart';
import '../domain/monthly_report_pdf.dart';

enum _ReportFormat { csv, xlsx, pdf }

final monthlyReportPdfShareProvider =
    Provider<Future<void> Function(MonthlyReportPdf)>(
      (ref) => (file) async {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile.fromData(file.bytes, mimeType: 'application/pdf')],
            fileNameOverrides: [file.filename],
          ),
        );
      },
    );

final monthlyReportShareProvider =
    Provider<Future<void> Function(MonthlyReportCsv)>(
      (ref) => (csv) async {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(utf8.encode(csv.text), mimeType: 'text/csv'),
            ],
            fileNameOverrides: [csv.filename],
          ),
        );
      },
    );

final monthlyReportWorkbookShareProvider =
    Provider<Future<void> Function(MonthlyReportXlsx)>(
      (ref) => (file) async {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(file.bytes, mimeType: MonthlyReportXlsx.mimeType),
            ],
            fileNameOverrides: [file.filename],
          ),
        );
      },
    );

typedef ReportMemberScope = ({String household, String actor});

final reportMemberNamesProvider = FutureProvider.autoDispose
    .family<Map<String, String>, ReportMemberScope>((ref, scope) async {
      final membership = ref.watch(membershipProvider);
      final auth = ref.watch(authUserIdProvider);
      final api = ref.watch(householdApiProvider);
      if (membership.isLoading ||
          membership.hasError ||
          auth.isLoading ||
          auth.hasError ||
          membership.value?.id != scope.household ||
          auth.value != scope.actor ||
          api == null) {
        return const {};
      }
      return {
        for (final member in await api.fetchMembers(scope.household))
          if (member.displayName.trim().isNotEmpty)
            member.userId: member.displayName.trim(),
      };
    });

final reportClockProvider = Provider<DateTime Function()>((_) => DateTime.now);

final _reportZoneLookup = (() {
  tz_data.initializeTimeZones();
  return tz.getLocation;
})();

DateTime? _householdDay(WidgetRef ref, String household) {
  final membership = ref.watch(membershipProvider);
  final member = membership.value;
  if (membership.isLoading || membership.hasError || member?.id != household) {
    return null;
  }
  try {
    return tz.TZDateTime.from(
      ref.watch(reportClockProvider)(),
      _reportZoneLookup(member!.timezone),
    );
  } on tz.LocationNotFoundException {
    return null;
  }
}

class MonthlyReportPage extends ConsumerWidget {
  const MonthlyReportPage({
    super.key,
    required this.month,
    required this.currency,
    required this.household,
    required this.actor,
  });

  final DateTime month;
  final String currency;
  final String household;
  final String actor;

  Future<void> _share(
    BuildContext context,
    WidgetRef ref,
    MonthlyReport report, {
    _ReportFormat format = _ReportFormat.csv,
  }) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(financeRepositoryProvider);
    if (repo?.household != household || repo?.actor != actor) return;
    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(switch (format) {
          _ReportFormat.csv => l.reportCsvShare,
          _ReportFormat.xlsx => l.reportXlsxShare,
          _ReportFormat.pdf => l.reportPdfShare,
        }),
        content: Text(l.reportCsvShareWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.marketCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.reportCsvChooseApp),
          ),
        ],
      ),
    );
    if (!context.mounted ||
        approved != true ||
        !identical(ref.read(financeRepositoryProvider), repo)) {
      return;
    }
    try {
      switch (format) {
        case _ReportFormat.csv:
          await ref.read(monthlyReportShareProvider)(MonthlyReportCsv(report));
        case _ReportFormat.xlsx:
          await ref.read(monthlyReportWorkbookShareProvider)(
            MonthlyReportXlsx(report),
          );
        case _ReportFormat.pdf:
          final font = await rootBundle.load('assets/fonts/Cairo.ttf');
          final file = await MonthlyReportPdf.build(
            report,
            l,
            font,
            monthLabel: DateFormat.yMMMM(l.localeName).format(month),
          );
          if (!context.mounted ||
              !identical(ref.read(financeRepositoryProvider), repo)) {
            return;
          }
          await ref.read(monthlyReportPdfShareProvider)(file);
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l.errorGeneric)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final repository = ref.watch(financeRepositoryProvider);
    final snapshot = ref.watch(financeSnapshotProvider);
    final digits = ref.watch(settingsProvider).digits;
    final date = DateFormat.yMMMM(Localizations.localeOf(context).languageCode);
    String money(int amount) => formatDigits(
      Money.fromMinor(amount, currency: currency).toString(),
      digits,
    );
    final permitted =
        repository?.household == household && repository?.actor == actor;
    final report =
        permitted &&
            !snapshot.isLoading &&
            !snapshot.hasError &&
            snapshot.hasValue
        ? MonthlyReport(
            snapshot.requireValue,
            month,
            currency,
            householdToday: _householdDay(ref, household),
          )
        : null;
    return Scaffold(
      appBar: AppBar(title: Text(l.monthReportTitle)),
      body: !permitted || snapshot.hasError
          ? Center(child: Text(l.monthReportUnavailable))
          : report == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
              children: [
                Text(
                  date.format(month),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(currency),
                const SizedBox(height: 8),
                Text(l.monthReportCache),
                if (report.expenseCount > 0)
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton.icon(
                        onPressed: () => _share(context, ref, report),
                        icon: const Icon(Icons.ios_share),
                        label: Text(l.reportCsvShare),
                      ),
                      TextButton.icon(
                        onPressed: () => _share(
                          context,
                          ref,
                          report,
                          format: _ReportFormat.xlsx,
                        ),
                        icon: const Icon(Icons.ios_share),
                        label: Text(l.reportXlsxShare),
                      ),
                      TextButton.icon(
                        onPressed: () => _share(
                          context,
                          ref,
                          report,
                          format: _ReportFormat.pdf,
                        ),
                        icon: const Icon(Icons.ios_share),
                        label: Text(l.reportPdfShare),
                      ),
                    ],
                  ),
                const Divider(),
                if (report.expenseCount == 0)
                  Text(l.monthReportEmpty)
                else
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.budgetMonthlySpend),
                    subtitle: Text(money(report.spentMinor)),
                  ),
                if (report.dailyAverage case final average?)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.reportDailySpendTitle),
                    subtitle: Text(
                      l.reportDailySpendValue(
                        money(average.minor),
                        formatDigits('${average.days}', digits),
                      ),
                    ),
                  ),
                if (report.limitMinor case final int limit) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.budgetLimit),
                    subtitle: Text(money(limit)),
                  ),
                  if (report.expenseCount > 0)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l.budgetRemaining),
                      subtitle: Text(money(report.remainingMinor!)),
                    ),
                ],
                if (report.utilizationPercent case final used?)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.monthReportLimitUse),
                    subtitle: Text(
                      l.monthReportPercent(formatDigits('$used', digits)),
                    ),
                  ),
                if (report.previousMinor case final int previous)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.monthReportPrevious),
                    subtitle: Text(money(previous)),
                  ),
                if (report.previousDifferenceMinor case final int difference)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.monthReportChange),
                    subtitle: Text(money(difference)),
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.reportRangeTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FinanceDateRangePage(
                        month: month,
                        currency: currency,
                        household: household,
                        actor: actor,
                      ),
                    ),
                  ),
                ),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(l.annualComparisonTitle),
                  children: [
                    _AnnualRows(
                      comparison: AnnualComparison(
                        snapshot.requireValue,
                        month,
                        currency,
                      ),
                      through: month,
                      money: money,
                    ),
                  ],
                ),
                if (report.byCategory.isNotEmpty) ...[
                  const Divider(),
                  Text(
                    l.monthReportCategories,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final category in report.byCategory.entries)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(category.key ?? l.monthReportUncategorized),
                      subtitle: Text(money(category.value)),
                    ),
                ],
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(l.receiptReportTitle),
                  children: [
                    _ReceiptSummaryRows(
                      summary: MonthlyReceiptSummary(
                        snapshot.requireValue,
                        month,
                        currency,
                      ),
                      digits: digits,
                    ),
                    MonthlyReceiptDiscounts(
                      reportKey: (
                        home: household,
                        actor: actor,
                        month:
                            '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}-01',
                        currency: currency,
                      ),
                      digits: digits,
                    ),
                  ],
                ),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(l.mealReportTitle),
                  children: [
                    _MealSummaryRows(
                      household: household,
                      actor: actor,
                      month: month,
                      digits: digits,
                    ),
                    Consumer(
                      builder: (context, ref, _) {
                        final entries = ref.watch(confirmedFoodEntriesProvider);
                        final meals = ref.watch(confirmedMealsProvider);
                        return entries.isLoading ||
                                entries.hasError ||
                                meals.isLoading ||
                                meals.hasError
                            ? Text(
                                AppLocalizations.of(context)
                                    .mealEstimateHistoryUnavailable,
                              )
                            : MonthlyMealEstimates(
                                reportKey: (
                                  home: household,
                                  actor: actor,
                                  month:
                                      '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}-01',
                                  currency: currency,
                                ),
                                month: month,
                                summary: MonthlyMealSummary(
                                  meals.requireValue,
                                  month,
                                ),
                                entries: entries.requireValue,
                              );
                      },
                    ),
                  ],
                ),
                MonthlyTripReportSection(
                  reportKey: (
                    household: household,
                    actor: actor,
                    year: month.year,
                    month: month.month,
                    currency: currency,
                  ),
                  digits: digits,
                ),
                MonthlyPriceReportSection(
                  reportKey: (
                    household: household,
                    actor: actor,
                    year: month.year,
                    month: month.month,
                    currency: currency,
                  ),
                  digits: digits,
                ),
                MonthlyTaskReportSection(
                  household: household,
                  actor: actor,
                  month: month,
                  digits: digits,
                ),
                InventoryActivitySection(
                  reportKey: (
                    household: household,
                    actor: actor,
                    year: month.year,
                    month: month.month,
                  ),
                  digits: digits,
                ),
                StockReportSection(
                  household: household,
                  actor: actor,
                  digits: digits,
                ),
                if (report.byRecorder.isNotEmpty)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(l.monthReportRecorders),
                    children: [
                      Text(l.monthReportRecordersScope),
                      Consumer(
                        builder: (context, ref, _) {
                          final members = ref.watch(
                            reportMemberNamesProvider((
                              household: household,
                              actor: actor,
                            )),
                          );
                          final names = members.isLoading || members.hasError
                              ? const <String, String>{}
                              : members.value ?? const <String, String>{};
                          final identified = <MapEntry<String, int>>[];
                          var unmatched = 0;
                          var hasUnmatched = false;
                          for (final row in report.byRecorder.entries) {
                            final name = row.key == actor
                                ? l.monthReportYou
                                : names[row.key];
                            if (name == null) {
                              hasUnmatched = true;
                              unmatched += row.value;
                            } else {
                              identified.add(MapEntry(name, row.value));
                            }
                          }
                          return Column(
                            children: [
                              for (final row in identified)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(row.key),
                                  subtitle: Text(money(row.value)),
                                ),
                              if (hasUnmatched)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(l.monthReportRecorderUnknown),
                                  subtitle: Text(money(unmatched)),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                if (report.byStore.isNotEmpty)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(l.monthReportStores),
                    children: [
                      for (final store in report.byStore.entries)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(store.key ?? l.monthReportUnknownStore),
                          subtitle: Text(money(store.value)),
                        ),
                    ],
                  ),
              ],
            ),
    );
  }
}

class _MealSummaryRows extends ConsumerWidget {
  const _MealSummaryRows({
    required this.household,
    required this.actor,
    required this.month,
    required this.digits,
  });
  final String household;
  final String actor;
  final DateTime month;
  final DigitStyle digits;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final repo = ref.watch(foodRepositoryProvider);
    if (repo?.household != household || repo?.actor != actor) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(l.mealReportUnavailable),
      );
    }
    final meals = ref.watch(confirmedMealsProvider);
    if (meals.hasError) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(l.mealReportUnavailable),
      );
    }
    if (meals.isLoading || !meals.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    final summary = MonthlyMealSummary(meals.requireValue, month);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.mealReportScope),
        if (summary.plannedCount == 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(l.mealReportEmpty),
          )
        else ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.mealReportPlanned),
            trailing: Text(formatDigits('${summary.plannedCount}', digits)),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.mealReportCooked),
            trailing: Text(formatDigits('${summary.cookedCount}', digits)),
          ),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(l.mealFavoritesReportTitle),
            children: [
              Consumer(
                builder: (context, ref, _) {
                  final preferences = ref.watch(confirmedFavoriteIdsProvider);
                  final entries = ref.watch(confirmedFoodEntriesProvider);
                  final prefs = preferences.isLoading || preferences.hasError
                      ? null
                      : preferences.value;
                  final names = entries.isLoading || entries.hasError
                      ? null
                      : entries.value;
                  final favorites = prefs == null || names == null
                      ? null
                      : summary.favoritePlannedNames(prefs, names);
                  final unresolved =
                      prefs != null &&
                      names != null &&
                      summary.plannedEntries.any(
                        (id) => prefs.contains(id) && !names.containsKey(id),
                      );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l.mealFavoritesReportScope),
                      if (favorites == null || unresolved)
                        Text(l.mealFavoritesReportUnavailable),
                      if (favorites != null && favorites.isEmpty && !unresolved)
                        Text(l.mealFavoritesReportEmpty),
                      for (final name in (favorites ?? const <String>[]).take(
                        10,
                      ))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(name),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
          if (summary.cookedCount > 0)
            Consumer(
              builder: (context, ref, _) {
                final entries = ref.watch(confirmedFoodEntriesProvider);
                final names = entries.isLoading || entries.hasError
                    ? null
                    : entries.value;
                final named = names == null
                    ? null
                    : summary.namedCookingFrequency(names);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l.mealFrequencyTitle,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(l.mealFrequencyScope),
                    if (named == null || named.isEmpty)
                      Text(l.mealFrequencyUnavailable)
                    else ...[
                      for (final row in named.take(5))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(row.key),
                          trailing: Text(formatDigits('${row.value}', digits)),
                        ),
                      if (named.length != summary.cookedByEntry.length)
                        Text(l.mealFrequencyUnavailable),
                    ],
                  ],
                );
              },
            ),
        ],
      ],
    );
  }
}

class _ReceiptSummaryRows extends StatelessWidget {
  const _ReceiptSummaryRows({required this.summary, required this.digits});
  final MonthlyReceiptSummary summary;
  final DigitStyle digits;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.receiptReportScope),
        if (summary.receiptCount == 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(l.receiptReportEmpty),
          )
        else ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.receiptReportCount),
            trailing: Text(formatDigits('${summary.receiptCount}', digits)),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.receiptReportLineCount),
            trailing: Text(formatDigits('${summary.lineCount}', digits)),
          ),
          if (summary.namedProductCount > 0)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.receiptReportDistinctNames),
              trailing: Text(
                formatDigits('${summary.namedProductCount}', digits),
              ),
            ),
          if (summary.productFrequency.isNotEmpty ||
              summary.storeFrequency.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(l.receiptFrequencyTitle),
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(l.receiptFrequencyScope),
                ),
                if (summary.productFrequency.isNotEmpty) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(l.receiptFrequencyProducts),
                  ),
                  for (final row in summary.productFrequency.take(5))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(row.key),
                      trailing: Text(formatDigits('${row.value}', digits)),
                    ),
                ],
                if (summary.storeFrequency.isNotEmpty) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(l.receiptFrequencyStores),
                  ),
                  for (final row in summary.storeFrequency.take(5))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(row.key),
                      trailing: Text(formatDigits('${row.value}', digits)),
                    ),
                ],
              ],
            ),
        ],
      ],
    );
  }
}

class _AnnualRows extends StatelessWidget {
  const _AnnualRows({
    required this.comparison,
    required this.through,
    required this.money,
  });

  final AnnualComparison comparison;
  final DateTime through;
  final String Function(int) money;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final year = DateFormat.y(language);
    final current = year.format(through);
    final previous = year.format(DateTime(through.year - 1));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.annualComparisonScope),
        for (final row in comparison.months)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              DateFormat.MMMM(language)
                  .format(DateTime(through.year, row.month)),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.annualComparisonYearAmount(
                    current,
                    row.current == null
                        ? l.annualComparisonNoData
                        : money(row.current!),
                  ),
                ),
                Text(
                  l.annualComparisonYearAmount(
                    previous,
                    row.prior == null
                        ? l.annualComparisonNoData
                        : money(row.prior!),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
