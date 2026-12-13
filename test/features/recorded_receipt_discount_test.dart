import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/core/settings/digits.dart';
import 'package:talabatalbeit/core/settings/settings_controller.dart';
import 'package:talabatalbeit/features/budget/data/finance_providers.dart';
import 'package:talabatalbeit/features/budget/data/finance_repository.dart';
import 'package:talabatalbeit/features/budget/presentation/recorded_receipt_discount.dart';
import 'package:talabatalbeit/features/household/data/household_api.dart';
import 'package:talabatalbeit/features/household/data/household_providers.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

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

  for (final lang in ['ar', 'en']) {
    testWidgets('records, shows and clears an explicit discount ($lang)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final locale = Locale(lang);
      final l = lookupAppLocalizations(locale);
      var state = <String, dynamic>{'revision': 0, 'amount_minor': null};
      final writes = <(String, String, int, String?)>[];
      const key = (home: 'home', actor: 'm1', id: 'r1');
      const monthKey = (
        home: 'home',
        actor: 'm1',
        month: '2026-12-01',
        currency: 'AED',
      );
      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            membershipProvider.overrideWith(
              (ref) async => const HouseholdInfo(
                id: 'home',
                name: 'Home',
                currency: 'AED',
                timezone: 'Asia/Dubai',
                role: 'member',
              ),
            ),
            financeRepositoryProvider.overrideWithValue(
              FinanceRepository(db, null, 'home', 'm1'),
            ),
            currentReceiptDiscountProvider.overrideWith(
              (ref, _) async => state,
            ),
            receiptDiscountMonthProvider.overrideWith(
              (ref, _) async => {
                'receipts': 2,
                'recorded': state['amount_minor'] == null ? 0 : 1,
                'total_minor': state['amount_minor'],
              },
            ),
            recordReceiptDiscountActionProvider.overrideWithValue((
              home,
              receipt,
              revision,
              amount,
            ) async {
              writes.add((home, receipt, revision, amount));
              final minor = amount == null
                  ? null
                  : (double.parse(amount) * 100).round().toString();
              state = {'revision': revision + 1, 'amount_minor': minor};
            }),
          ],
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.light(),
            home: Scaffold(
              appBar: AppBar(title: Text(l.budgetReceipt)),
              body: RepaintBoundary(
                key: boundaryKey,
                child: ColoredBox(
                  color: AppTheme.light().scaffoldBackgroundColor,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        RecordedReceiptDiscount(
                          receipt: key,
                          currency: 'AED',
                          digits: lang == 'ar'
                              ? DigitStyle.arabicIndic
                              : DigitStyle.western,
                        ),
                        MonthlyReceiptDiscounts(
                          reportKey: monthKey,
                          digits: lang == 'ar'
                              ? DigitStyle.arabicIndic
                              : DigitStyle.western,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(l.receiptDiscountNotRecorded), findsWidgets);

      await tester.tap(find.byTooltip(l.receiptDiscountEdit));
      await tester.pumpAndSettle();
      expect(find.text(l.receiptDiscountScope), findsOneWidget);
      await tester.enterText(find.byType(TextField), '12.50');
      await tester.tap(find.text(l.marketSave));
      await tester.pumpAndSettle();
      expect(writes, [('home', 'r1', 0, '12.50')]);
      expect(find.text(l.receiptDiscountNotRecorded), findsNothing);
      final dir = Platform.environment['RECEIPT_DISCOUNT_CAPTURE_DIR'];
      if (dir != null) {
        await tester.runAsync(() async {
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final shot = await boundary.toImage();
          final bytes = await shot.toByteData(format: ui.ImageByteFormat.png);
          await File('$dir/talabat-receipt-discount-$lang.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          shot.dispose();
        });
      }

      await tester.tap(find.byTooltip(l.receiptDiscountEdit));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '');
      await tester.tap(find.text(l.marketSave));
      await tester.pumpAndSettle();
      expect(writes.last, ('home', 'r1', 1, null));
      expect(find.text(l.receiptDiscountNotRecorded), findsWidgets);
    });

    testWidgets('shows monthly coverage without guessing totals ($lang)', (
      tester,
    ) async {
      final locale = Locale(lang);
      final l = lookupAppLocalizations(locale);
      const key = (
        home: 'home',
        actor: 'm1',
        month: '2026-12-01',
        currency: 'AED',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            receiptDiscountMonthProvider.overrideWith(
              (ref, _) async => {
                'receipts': 2,
                'recorded': 1,
                'total_minor': '300',
              },
            ),
          ],
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.light(),
            home: Scaffold(
              body: MonthlyReceiptDiscounts(
                reportKey: key,
                digits: lang == 'ar'
                    ? DigitStyle.arabicIndic
                    : DigitStyle.western,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(l.receiptDiscountMonthTitle), findsOneWidget);
      final digits = lang == 'ar' ? DigitStyle.arabicIndic : DigitStyle.western;
      final expected = l.receiptDiscountCoverage(
        formatDigits('3.00 AED', digits),
        formatDigits('1', digits),
        formatDigits('2', digits),
      );
      expect(find.text(expected), findsOneWidget);
      expect(find.text(l.receiptDiscountNotRecorded), findsNothing);
    });
  }
}
