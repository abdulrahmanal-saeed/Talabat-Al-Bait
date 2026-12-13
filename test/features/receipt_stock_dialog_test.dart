import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:talabatalbeit/features/inventory/data/inventory_providers.dart';
import 'package:talabatalbeit/features/inventory/domain/inventory_records.dart';
import 'package:talabatalbeit/features/inventory/presentation/receipt_stock_dialog.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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
      'receipt quantity does not prefill stock quantity ($language)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        (InventoryItem, int, String?)? result;
        final item = InventoryItem(
          'rice',
          language == 'ar' ? 'أرز' : 'Rice',
          'kg',
        );
        final boundary = GlobalKey();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              inventorySnapshotProvider.overrideWith(
                (_) => Stream.value(InventorySnapshot([item], [], [])),
              ),
            ],
            child: RepaintBoundary(
              key: boundary,
              child: MaterialApp(
                locale: Locale(language),
                localizationsDelegates: [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light(),
                home: Scaffold(
                  body: Builder(
                    builder: (context) => TextButton(
                      onPressed: () async => result =
                          await showDialog<(InventoryItem, int, String?)>(
                            context: context,
                            builder: (_) => ReceiptStockDialog(item.name, '2'),
                          ),
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        final local = AppLocalizations.of(
          tester.element(find.byType(AlertDialog)),
        );
        final save = find.widgetWithText(FilledButton, local.receiptStockAdd);
        expect(tester.widget<FilledButton>(save).onPressed, isNull);
        await tester.tap(find.byType(DropdownButton<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('${item.name} (${local.inventoryKg})').last);
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          isEmpty,
        );
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(find.text(local.inventoryInvalid), findsOneWidget);
        await tester.enterText(
          find.byType(TextField),
          language == 'ar' ? '١٫٢٥' : '1.25',
        );
        await tester.pumpAndSettle();
        expect(find.text(local.inventoryInvalid), findsNothing);
        expect(find.text(local.receiptStockReference('2')), findsOneWidget);
        final path = Platform.environment['TALABAT_STOCK_RENDER_DIR'];
        if (path != null) {
          await tester.runAsync(() async {
            final render =
                boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await render.toImage();
            final data = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File('$path/talabat-receipt-stock-$language.png')
                .writeAsBytes(data.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(result, (item, 1250, null));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
