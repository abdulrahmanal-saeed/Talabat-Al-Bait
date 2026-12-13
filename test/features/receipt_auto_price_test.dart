import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:talabatalbeit/features/budget/presentation/finance_editor.dart';
import 'package:talabatalbeit/features/market/data/market_models.dart';
import 'package:talabatalbeit/features/prices/price_history.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Cairo',
    )..addFont(rootBundle.load('assets/fonts/Cairo.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final language in ['ar', 'en']) {
    testWidgets(
      'receipt confirmation carries explicit price selection ($language)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final l = lookupAppLocalizations(Locale(language));
        final date = DateTime(2026, 12, 1);
        final product = language == 'ar' ? 'دقيق' : 'Flour';
        final name = language == 'ar' ? 'دقيق أبيض' : 'White flour';
        FinanceDraft? draft;
        final key = GlobalKey();
        Finder field(String label) => find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.labelText == label,
        );
        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              priceProductsProvider.overrideWith(
                (_) => Stream.value([
                  Product(
                    id: 'flour',
                    householdId: 'home',
                    name: product,
                    createdBy: 'member',
                    createdAt: date,
                    updatedAt: date,
                  ),
                ]),
              ),
            ],
            child: RepaintBoundary(
              key: key,
              child: MaterialApp(
                locale: Locale(language),
                debugShowCheckedModeBanner: false,
                localizationsDelegates: [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                theme: AppTheme.light(),
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: Builder(
                    builder: (context) => TextButton(
                      onPressed: () async => draft = await editFinances(
                        context,
                        FinanceForm.purchase,
                        date,
                        'AED',
                        initialDescription: name,
                      ),
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tap(find.text('Open'));
        await tester.enterText(field(l.budgetAmount), '20');
        await tap(find.text(l.budgetReceiptToggle));
        await tap(find.text(l.budgetLine));
        await tester.enterText(field(l.budgetLineName), name);
        await tester.enterText(field(l.marketQuantity), '2');
        await tester.enterText(field(l.budgetLineAmount), '12.5');
        await tester.pumpAndSettle();
        await tap(find.text(l.priceLinkLine));
        final dialog = find.byType(LinkPriceDialog);
        await tap(
          find
              .descendant(
                of: dialog,
                matching: find.byType(DropdownButton<String>),
              )
              .first,
        );
        await tap(find.text(product).last);
        await tester.enterText(field(l.pricePackageSize), '6');
        await tap(
          find.descendant(of: dialog, matching: find.text(l.marketSave)),
        );
        expect(find.text(l.priceSaveWithReceipt), findsOneWidget);
        expect(field(l.pricePaidLineRequired), findsOneWidget);
        expect(field(l.budgetLineAmount), findsNothing);
        final path = Platform.environment['TALABAT_PRICE_CONFIRM_RENDER_DIR'];
        if (path != null) {
          await tester.runAsync(() async {
            final render =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await render.toImage();
            final data = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File('$path/talabat-price-confirm-$language.png')
                .writeAsBytes(data.buffer.asUint8List());
            image.dispose();
          });
        }
        await tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(l.marketSave),
          ),
        );
        expect(draft, isNull);
        await tap(find.text(l.marketSave));
        expect(draft!.receipt!['items'], [
          {
            'name': name,
            'quantity': '2.00',
            'line_total': '12.50',
            'price_product': 'flour',
            'price_package_size': '6',
            'price_package_unit': 'piece',
          },
        ]);
      },
    );
  }
}
