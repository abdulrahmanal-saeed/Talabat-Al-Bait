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
import 'package:talabatalbeit/features/budget/presentation/monthly_report_page.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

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
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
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
        expect(find.text(category), findsOneWidget);
        expect(find.textContaining('98765'), findsNothing);
        expect(find.text(l.monthReportLimitUse), findsOneWidget);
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
        expect(tester.takeException(), isNull);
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
            await File(
              '$renderDirectory/talabat-annual-comparison-$language.png',
            ).writeAsBytes(byteData.buffer.asUint8List());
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
        container.read(_actor.notifier).state = 'm2';
        await tester.pumpAndSettle();
        expect(find.text(l.monthReportUnavailable), findsOneWidget);
        expect(find.text(category), findsNothing);
      },
    );
  }
}
