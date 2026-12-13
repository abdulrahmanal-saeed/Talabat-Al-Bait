import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:talabatalbeit/core/settings/digits.dart';
import 'package:talabatalbeit/core/sharing/confirmed_text_share.dart';
import 'package:talabatalbeit/features/budget/domain/finance_records.dart';
import 'package:talabatalbeit/features/budget/domain/receipt_share.dart';
import 'package:talabatalbeit/features/food/domain/food_models.dart';
import 'package:talabatalbeit/features/food/domain/recipe_share.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'Cairo',
    )..addFont(rootBundle.load('assets/fonts/Cairo.ttf'))).load();
  });
  test(
    'recipe payload keeps exact quantities but omits private notes and IDs',
    () {
      const entry = FoodEntry(
        id: 'private-id',
        kind: FoodKind.recipe,
        name: 'Rice',
        notes: 'private notes',
        ingredients: [FoodIngredient('Rice', 1250, IngredientUnit.g)],
        steps: 'Cook',
      );
      final text = recipeShareText(
        entry,
        DigitStyle.western,
        ingredientsTitle: 'Ingredients',
        stepsTitle: 'Steps',
        unitLabel: (unit) => unit.name,
      );
      expect(text, 'Rice\n\nIngredients\nRice · 12.50 g\n\nSteps\nCook');
      expect(text, isNot(contains('private')));
    },
  );
  test('receipt payload uses corrected metadata and confirmed total, never estimates', () {
    const receipt = FinanceRecord(FinanceEntity.receipt, 'secret-id', 2399, {
      'currency': 'AED',
      'receipt_date': '2026-12-02',
      'purchased_on': '2026-12-01',
      'store': 'Confirmed market',
      'original_store': 'Old store',
      'created_by': 'Private creator',
      'corrections': [
        {'reason': 'private reason'},
      ],
      'items': [
        {'name': 'Rice', 'quantity': '1.250', 'total_minor': 2399},
        {'name': 'Tea', 'quantity': '1.000'},
      ],
    });
    final text = confirmedReceiptShareText(
      receipt,
      DigitStyle.western,
      title: 'Receipt',
      dateLabel: 'Date',
      totalLabel: 'Total',
    );
    expect(
      text,
      'Receipt\nConfirmed market\nDate: 2026-12-02\nTotal: 23.99 AED\nRice × 1.250 · 23.99 AED\nTea × 1.000',
    );
    expect(text, isNot(contains('Private')));
  });
  for (final language in ['ar', 'en']) {
    testWidgets('reviews exact text before native share ($language)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final l = lookupAppLocalizations(Locale(language));
      final key = GlobalKey();
      final result = <bool>[];
      final text = language == 'ar'
          ? 'متجر تجريبي\nإجمالي الإيصال: 23.99 AED\nأرز × 1.250'
          : 'Test market\nTotal on receipt: 23.99 AED\nRice × 1.250';
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            locale: Locale(language),
            theme: AppTheme.light(),
            debugShowCheckedModeBanner: false,
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () async => result.add(
                      await confirmTextShare(
                        context,
                        l.shareReceiptSummary,
                        text,
                      ),
                    ),
                    child: Text(l.shareReceiptSummary),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.shareReceiptSummary));
      await tester.pumpAndSettle();
      expect(result, isEmpty);
      expect(find.text(text), findsOneWidget);
      final dir = Platform.environment['TALABAT_SHARE_RENDER_DIR'];
      if (dir != null) {
        await tester.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary)
                  .toImage();
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          await File('$dir/talabat-receipt-share-$language.png')
              .writeAsBytes(bytes.buffer.asUint8List());
          image.dispose();
        });
      }
      await tester.tap(find.text(l.marketCancel));
      await tester.pumpAndSettle();
      expect(result, [false]);
      await tester.tap(find.text(l.shareReceiptSummary));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.reportCsvChooseApp));
      await tester.pumpAndSettle();
      expect(result, [false, true]);
    });
  }
}
