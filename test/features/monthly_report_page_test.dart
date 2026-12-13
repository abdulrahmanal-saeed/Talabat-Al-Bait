import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/core/settings/settings_controller.dart';
import 'package:talabatalbeit/features/budget/data/finance_providers.dart';
import 'package:talabatalbeit/features/budget/data/finance_repository.dart';
import 'package:talabatalbeit/features/budget/domain/finance_records.dart';
import 'package:talabatalbeit/features/budget/domain/monthly_report_csv.dart';
import 'package:talabatalbeit/features/budget/domain/monthly_report_xlsx.dart';
import 'package:talabatalbeit/features/budget/presentation/monthly_report_page.dart';
import 'package:talabatalbeit/features/food/data/food_providers.dart';
import 'package:talabatalbeit/features/food/data/food_repository.dart';
import 'package:talabatalbeit/features/food/domain/food_models.dart';
import 'package:talabatalbeit/features/market/report/monthly_trip_report.dart';
import 'package:talabatalbeit/features/prices/monthly_price_report_section.dart';
import 'package:talabatalbeit/features/tasks/task_providers.dart';
import 'package:talabatalbeit/features/tasks/task_repository.dart';
import 'package:talabatalbeit/features/household/data/household_api.dart';
import 'package:talabatalbeit/features/household/data/household_providers.dart';
import 'package:talabatalbeit/features/inventory/data/inventory_api.dart';
import 'package:talabatalbeit/features/inventory/presentation/inventory_activity_section.dart';
import 'package:talabatalbeit/features/inventory/data/inventory_providers.dart';
import 'package:talabatalbeit/features/inventory/data/inventory_repository.dart';
import 'package:talabatalbeit/features/inventory/domain/inventory_records.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

class _TaskApi implements TaskApi {
  @override
  Future<List<TaskJson>> changes(String household, int after) async => [];
  @override
  Future<void> submit(TaskJson request) async =>
      throw UnsupportedError('read only');
}

class _InventoryApi implements InventoryApi {
  @override
  Future<void> submit(String function, InventoryJson parameters) async =>
      throw UnsupportedError('read only');
  @override
  Future<List<InventoryChange>> changes(String household, int after) async =>
      [];
  @override
  Future<List<InventoryMovement>> movements(
    String household,
    String item,
  ) async => [];
}

final _actor = StateProvider<String>((_) => 'm1');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    await (FontLoader(
      'Cairo',
    )..addFont(rootBundle.load('assets/fonts/Cairo.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final language in ['ar', 'en']) {
    testWidgets(
      'localized report uses confirmed data only and hides it on account change ($language)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(() => db.close());
        final key = GlobalKey();
        final locale = Locale(language);
        final l = lookupAppLocalizations(locale);
        final category = language == 'ar'
            ? 'مشتريات البيت'
            : 'Household groceries';
        final shares = <MonthlyReportCsv>[];
        final workbookShares = <MonthlyReportXlsx>[];
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            reportClockProvider.overrideWithValue(
              () => DateTime.utc(2027, 1, 11, 20, 30),
            ),
            membershipProvider.overrideWith(
              (ref) async => const HouseholdInfo(
                id: 'home',
                name: 'Home',
                currency: 'AED',
                timezone: 'Asia/Dubai',
                role: 'member',
              ),
            ),
            inventoryRepositoryProvider.overrideWith(
              (ref) => InventoryRepository(
                db,
                _InventoryApi(),
                'home',
                ref.watch(_actor),
              ),
            ),
            inventorySnapshotProvider.overrideWith(
              (ref) => Stream.value(
                const InventorySnapshot(
                  [],
                  [
                    InventoryBatch('past', 'item', 100, '2001-01-01', 1),
                    InventoryBatch('unknown', 'item', 250, null, 1),
                  ],
                  [],
                  initialSyncComplete: true,
                ),
              ),
            ),

            inventoryActivityProvider((
              household: 'home',
              actor: 'm1',
              year: 2027,
              month: 1,
            )).overrideWith(
              (_) async => const {
                'added': 4,
                'used': 2,
                'corrected': 0,
                'discarded': 3,
                'past_date_discards': 1,
                'discarded_products': 2,
              },
            ),

            priceMovementProvider((
              household: 'home',
              actor: 'm1',
              year: 2027,
              month: 1,
              currency: 'AED',
            )).overrideWith(
              (_) async => {
                'comparable': 1,
                'changes': [
                  {
                    'name': language == 'ar' ? 'أرز' : 'Rice',
                    'store': language == 'ar' ? 'سوق الحي' : 'Corner store',
                    'size': '0.5',
                    'unit': 'kg',
                    'before_minor': '933',
                    'after_minor': '1200',
                    'percent': '29',
                    'before_lines': 2,
                    'after_lines': 2,
                  },
                ],
              },
            ),
            monthlyTripAnalysisProvider((
              household: 'home',
              actor: 'm1',
              year: 2027,
              month: 1,
              currency: 'AED',
            )).overrideWith(
              (_) async => const MonthlyTripAnalysis(
                completed: 7,
                unnamed: 1,
                priced: 2,
                averageMinor: 2250,
                stores: [(name: 'Trip store', trips: 6)],
              ),
            ),

            taskRepositoryProvider.overrideWith(
              (ref) =>
                  TaskRepository(db, _TaskApi(), 'home', ref.watch(_actor)),
            ),
            taskSnapshotProvider.overrideWith(
              (ref) => Stream.value((
                synced: true,
                tasks: const [
                  HouseholdTask(
                    'done',
                    'Example',
                    1,
                    true,
                    dueOn: '2027-01-03',
                    repeatRule: 'monthly',
                  ),
                  HouseholdTask(
                    'open',
                    'Another',
                    1,
                    false,
                    dueOn: '2027-01-31',
                  ),
                ],
                pending: const <PendingTask>[
                  (op: 'o', id: 'draft', title: 'Unconfirmed', rejection: null),
                ],
              )),
            ),

            foodRepositoryProvider.overrideWith(
              (ref) => FoodRepository(db, null, 'home', ref.watch(_actor)),
            ),
            confirmedFavoriteIdsProvider.overrideWith(
              (_) => Stream.value({'food'}),
            ),
            confirmedFoodEntriesProvider.overrideWith(
              (_) => Stream.value({
                'food': FoodEntry(
                  id: 'food',
                  kind: FoodKind.recipe,
                  name: language == 'ar' ? 'أرز مطهو' : 'Cooked rice',
                ),
              }),
            ),
            confirmedMealsProvider.overrideWith(
              (ref) => Stream.value([
                PlannedMeal(
                  id: 'planned',
                  entryId: 'food',
                  day: DateTime.utc(2027, 1, 1),
                  slot: 'Lunch',
                ),
                PlannedMeal(
                  id: 'done',
                  entryId: 'food',
                  day: DateTime.utc(2027, 1, 2),
                  slot: 'Lunch',
                  cookedAt: DateTime.utc(2027, 1, 3),
                ),
              ]),
            ),

            reportMemberNamesProvider((household: 'home', actor: 'm1'))
                .overrideWith(
                  (_) async => {
                    'member-other': language == 'ar' ? 'سارة' : 'Sarah',
                  },
                ),
            monthlyReportWorkbookShareProvider.overrideWithValue(
              (file) async => workbookShares.add(file),
            ),
            monthlyReportShareProvider.overrideWithValue(
              (csv) async => shares.add(csv),
            ),
            financeRepositoryProvider.overrideWith(
              (ref) => FinanceRepository(db, null, 'home', ref.watch(_actor)),
            ),
            financeSnapshotProvider.overrideWith(
              (_) => Stream.value(
                FinanceSnapshot(
                  records: [
                    FinanceRecord(FinanceEntity.expense, 'a', 12605, {
                      'purchased_on': '2027-01-12',
                      'receipt_id': 'receipt',
                      'currency': 'AED',
                      'category': category,
                      'created_by': 'member-other',
                    }),
                    const FinanceRecord(FinanceEntity.expense, 'b', 2500, {
                      'purchased_on': '2027-01-01',
                      'currency': 'AED',
                    }),
                    const FinanceRecord(FinanceEntity.expense, 'c', 10000, {
                      'purchased_on': '2026-12-31',
                      'currency': 'AED',
                    }),
                    FinanceRecord(FinanceEntity.receipt, 'receipt', 12605, {
                      'currency': 'AED',
                      'store': language == 'ar' ? 'سوق الحي' : 'Corner store',
                      'purchased_on': '2027-01-12',
                      'items': const [
                        {'quantity': '10', 'name': 'Rice sample'},
                      ],
                    }),
                    const FinanceRecord(FinanceEntity.budget, 'limit', 30000, {
                      'month_start': '2027-01-01',
                      'currency': 'AED',
                      'category': '',
                    }),
                  ],
                  pendingPurchases: const [
                    {'amount': '98765.00', 'label': 'Private draft'},
                  ],
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: RepaintBoundary(
              key: key,
              child: MaterialApp(
                locale: locale,
                theme: AppTheme.light(),
                debugShowCheckedModeBanner: false,
                localizationsDelegates: [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                home: MonthlyReportPage(
                  month: DateTime(2027, 1),
                  currency: 'AED',
                  household: 'home',
                  actor: 'm1',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(l.monthReportTitle), findsOneWidget);
        expect(find.text(l.monthReportCache), findsOneWidget);
        expect(find.text(l.monthReportPrevious), findsOneWidget);
        expect(find.textContaining('98765'), findsNothing);
        expect(find.text(l.monthReportLimitUse), findsOneWidget);
        expect(find.text(l.reportDailySpendTitle), findsOneWidget);
        final dailyTile = tester.widget<ListTile>(
          find.ancestor(
            of: find.text(l.reportDailySpendTitle),
            matching: find.byType(ListTile),
          ),
        );
        expect(
          (dailyTile.subtitle! as Text).data,
          l.reportDailySpendValue('12.59 AED', '12'),
        );
        final dailyDir = Platform.environment['REPORT_DAILY_CAPTURE_DIR'];
        if (dailyDir != null) {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File('$dailyDir/talabat-daily-spending-$language.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.tap(find.text(l.reportXlsxShare));
        await tester.pumpAndSettle();
        expect(find.text(l.reportCsvShareWarning), findsOneWidget);
        expect(shares, isEmpty);
        await tester.tap(find.text(l.marketCancel));
        await tester.pumpAndSettle();
        expect(shares, isEmpty);
        await tester.tap(find.text(l.reportCsvShare));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.reportCsvChooseApp));
        await tester.pumpAndSettle();
        expect(shares.single.filename, 'talabat-finance-2027-01-AED.csv');
        expect(shares.single.text, contains('151.05'));
        expect(shares.single.text, isNot(contains('Private draft')));
        await tester.tap(find.text(l.reportXlsxShare));
        await tester.pumpAndSettle();
        expect(workbookShares, isEmpty);
        await tester.tap(find.text(l.reportCsvChooseApp));
        await tester.pumpAndSettle();
        expect(
          workbookShares.single.filename,
          'talabat-finance-2027-01-AED.xlsx',
        );
        expect(workbookShares.single.bytes.take(2), [0x50, 0x4b]);
        await tester.tap(find.text(l.reportPdfShare));
        await tester.pumpAndSettle();
        expect(find.text(l.reportPdfShare).hitTestable(), findsOneWidget);
        expect(find.text(l.reportCsvShareWarning), findsOneWidget);
        await tester.tap(find.text(l.marketCancel));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(find.text(l.reportRangeTitle), 110);
        await tester.tap(find.text(l.reportRangeTitle));
        await tester.pumpAndSettle();
        expect(find.text(l.reportRangeScope), findsOneWidget);
        expect(find.text(l.reportRangeChart), findsOneWidget);
        await tester.tap(find.text(l.reportRangePick));
        await tester.pumpAndSettle();
        expect(find.byType(DateRangePickerDialog), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        final sample = find.descendant(
          of: find.byType(Scrollable).last,
          matching: find.text('126.05 AED'),
        );
        expect(sample, findsOneWidget);
        await tester.tap(sample);
        await tester.pumpAndSettle();
        expect(find.textContaining('126.05 AED'), findsNWidgets(2));
        final rangeDir = Platform.environment['REPORT_RANGE_CAPTURE_DIR'];
        if (rangeDir != null) {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File('$rangeDir/talabat-finance-range-$language.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text(l.annualComparisonTitle),
          200,
        );
        await tester.tap(find.text(l.annualComparisonTitle));
        await tester.pumpAndSettle();
        final comparison = find.text(l.annualComparisonScope);
        await tester.ensureVisible(comparison);
        await tester.pumpAndSettle();
        expect(comparison, findsOneWidget);
        expect(find.textContaining(l.annualComparisonNoData), findsOneWidget);
        await tester.scrollUntilVisible(find.text(category), 120);
        expect(find.text(category), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(find.text(l.receiptReportTitle), 150);
        await tester.tap(find.text(l.receiptReportTitle));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text(l.receiptReportLineCount),
          120,
        );
        await tester.ensureVisible(find.text(l.receiptReportLineCount));
        await tester.pumpAndSettle();
        expect(find.text(l.receiptReportScope), findsOneWidget);
        expect(find.text(l.receiptReportCount), findsOneWidget);
        expect(find.text(l.receiptReportLineCount), findsOneWidget);
        await tester.ensureVisible(find.text(l.receiptReportDistinctNames));
        await tester.pumpAndSettle();
        expect(find.text(l.receiptReportDistinctNames), findsOneWidget);
        final namesDir = Platform.environment['RECEIPT_NAME_COUNT_CAPTURE_DIR'];
        if (namesDir != null) {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File('$namesDir/talabat-receipt-name-count-$language.png')
                .writeAsBytes(bytes.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.scrollUntilVisible(
          find.text(l.receiptFrequencyTitle),
          150,
        );
        await tester.tap(find.text(l.receiptFrequencyTitle));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text('Rice sample'), 100);
        expect(find.text('Rice sample'), findsOneWidget);
        await tester.drag(find.byType(ListView).first, const Offset(0, -220));
        await tester.pumpAndSettle();
        final frequencyDir = Platform.environment['TALABAT_REPORT_RENDER_DIR'];
        if (frequencyDir != null) {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File('$frequencyDir/talabat-receipt-frequency-$language.png')
                .writeAsBytes(bytes.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.scrollUntilVisible(find.text(l.mealReportTitle), 150);
        await tester.tap(find.text(l.mealReportTitle));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text(l.mealReportCooked), 120);
        await tester.ensureVisible(find.text(l.mealReportCooked));
        await tester.pumpAndSettle();
        expect(find.text(l.mealReportScope), findsOneWidget);
        expect(find.text(l.mealReportPlanned), findsOneWidget);
        expect(find.text(l.mealReportCooked), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text(l.mealFavoritesReportTitle),
          110,
        );
        await tester.tap(find.text(l.mealFavoritesReportTitle));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text(l.mealFavoritesReportScope),
          100,
        );
        expect(find.text(l.mealFavoritesReportScope), findsOneWidget);
        final favoritesDir =
            Platform.environment['REPORT_FAVORITES_CAPTURE_DIR'];
        if (favoritesDir != null) {
          await Scrollable.ensureVisible(
            tester.element(find.text(l.mealFavoritesReportScope)),
            alignment: .35,
          );
          await tester.pumpAndSettle();
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File('$favoritesDir/talabat-favorites-$language.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.scrollUntilVisible(
          find.text(l.mealFavoritesReportTitle),
          -100,
        );
        await tester.tap(find.text(l.mealFavoritesReportTitle));
        await tester.pumpAndSettle();
        final cookedName = find.text(
          language == 'ar' ? 'أرز مطهو' : 'Cooked rice',
        );
        await tester.scrollUntilVisible(cookedName, 100);
        expect(cookedName, findsOneWidget);
        await tester.drag(find.byType(ListView).first, const Offset(0, -230));
        await tester.pumpAndSettle();
        final mealsDir = Platform.environment['TALABAT_REPORT_RENDER_DIR'];
        if (mealsDir != null) {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File('$mealsDir/talabat-cooked-frequency-$language.png')
                .writeAsBytes(bytes.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.scrollUntilVisible(find.text(l.taskReportTitle), 150);
        await tester.tap(find.text(l.taskReportTitle));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text(l.taskReportRepeating), 120);
        await tester.ensureVisible(find.text(l.taskReportRepeating));
        await tester.pumpAndSettle();
        expect(find.text(l.taskReportScope), findsOneWidget);
        expect(find.text(l.tasksCompleted), findsOneWidget);
        expect(find.text(l.tasksOpen), findsOneWidget);
        expect(find.text('Unconfirmed'), findsNothing);
        await tester.scrollUntilVisible(find.text(l.tripReportTitle), -100);
        await tester.tap(find.text(l.tripReportTitle));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text(l.tripReportCompleted), 120);
        await tester.ensureVisible(find.text(l.tripReportCompleted));
        await tester.pumpAndSettle();
        expect(find.text(l.tripReportScope), findsOneWidget);
        expect(find.text('7'), findsOneWidget);
        await tester.scrollUntilVisible(find.text(l.tripReportAverage), 100);
        expect(
          find.text(l.tripReportAverageBasis('22.50 AED', '2', '7')),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(find.text('Trip store'), 120);
        expect(find.text('Trip store'), findsOneWidget);
        final tripDir = Platform.environment['REPORT_TRIP_CAPTURE_DIR'];
        if (tripDir != null) {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File('$tripDir/talabat-trip-analysis-$language.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.scrollUntilVisible(
          find.text(l.monthPriceChangesTitle),
          100,
        );
        await tester.tap(find.text(l.monthPriceChangesTitle));
        await tester.pumpAndSettle();
        final priceRates = find.text(
          l.monthPriceChangesRates('9.33 AED', '12.00 AED'),
        );
        await tester.scrollUntilVisible(priceRates, 100);
        expect(priceRates, findsOneWidget);
        expect(
          find.text(l.monthPriceChangesUp(l.monthReportPercent('29'))),
          findsOneWidget,
        );
        final priceDir = Platform.environment['REPORT_PRICE_CAPTURE_DIR'];
        if (priceDir != null) {
          await Scrollable.ensureVisible(
            tester.element(priceRates),
            alignment: .60,
          );
          await tester.pumpAndSettle();
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File('$priceDir/talabat-price-movement-$language.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.scrollUntilVisible(
          find.text(l.inventoryReportActivity),
          110,
        );
        await tester.tap(find.text(l.inventoryReportActivity));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text(l.inventoryReportActivityPast),
          120,
        );
        final discards = tester.widget<ListTile>(
          find.ancestor(
            of: find.text(l.inventoryReportActivityDiscarded),
            matching: find.byType(ListTile),
          ),
        );
        expect((discards.trailing! as Text).data, '3');
        final stockActivityDir =
            Platform.environment['REPORT_STOCK_ACTIVITY_CAPTURE_DIR'];
        if (stockActivityDir != null) {
          await Scrollable.ensureVisible(
            tester.element(find.text(l.inventoryReportActivityPast)),
            alignment: .88,
          );
          await tester.pumpAndSettle();
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File('$stockActivityDir/talabat-stock-activity-$language.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.scrollUntilVisible(find.text(l.stockReportTitle), 150);
        await tester.tap(find.text(l.stockReportTitle));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text(l.stockReportUnknown), 120);
        await tester.ensureVisible(find.text(l.stockReportUnknown));
        await tester.pumpAndSettle();
        expect(find.text(l.stockReportScope), findsOneWidget);
        expect(find.text(l.stockReportSoon), findsOneWidget);
        expect(find.text(l.stockReportPast), findsOneWidget);
        final renderDirectory =
            Platform.environment['TALABAT_REPORT_RENDER_DIR'];
        if (renderDirectory != null) {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final byteData = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File('$renderDirectory/talabat-stock-report-$language.png')
                .writeAsBytes(byteData.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.scrollUntilVisible(find.text(l.monthReportRecorders), 150);
        await tester.tap(find.text(l.monthReportRecorders));
        await tester.pumpAndSettle();
        final memberName = find.text(language == 'ar' ? 'سارة' : 'Sarah');
        await tester.scrollUntilVisible(memberName, 140);
        expect(memberName, findsOneWidget);
        await tester.scrollUntilVisible(
          find.text(l.monthReportRecorderUnknown),
          140,
        );
        expect(find.text(l.monthReportRecorderUnknown), findsOneWidget);
        expect(find.text('member-other'), findsNothing);
        await tester.drag(find.byType(ListView).first, const Offset(0, -230));
        await tester.pumpAndSettle();
        if (renderDirectory != null) {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File('$renderDirectory/talabat-member-report-$language.png')
                .writeAsBytes(bytes.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.scrollUntilVisible(find.text(l.monthReportStores), 150);
        await tester.tap(find.text(l.monthReportStores));
        await tester.pumpAndSettle();
        final storeName = find.text(
          language == 'ar' ? 'سوق الحي' : 'Corner store',
        );
        await tester.scrollUntilVisible(storeName, 140);
        expect(storeName, findsOneWidget);
        await tester.scrollUntilVisible(
          find.text(l.monthReportUnknownStore),
          140,
        );
        expect(find.text(l.monthReportUnknownStore), findsOneWidget);
        await tester.scrollUntilVisible(find.text(l.reportCsvShare), -200);
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.reportCsvShare));
        await tester.pumpAndSettle();
        container.read(_actor.notifier).state = 'm2';
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.reportCsvChooseApp));
        await tester.pumpAndSettle();
        expect(shares, hasLength(1));
        await tester.pumpAndSettle();
        expect(find.text(l.monthReportUnavailable), findsOneWidget);
        expect(find.text(category), findsNothing);
      },
    );
  }
}
