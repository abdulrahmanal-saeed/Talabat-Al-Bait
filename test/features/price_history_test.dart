import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:talabatalbeit/core/settings/settings_controller.dart';
import 'package:talabatalbeit/core/settings/digits.dart';
import 'package:talabatalbeit/features/prices/price_trend.dart';
import 'package:talabatalbeit/features/market/data/market_models.dart';
import 'package:talabatalbeit/features/prices/price_history.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

class _Settings extends SettingsController {
  @override
  AppSettings build() => const AppSettings();
}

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
  testWidgets('no time-series plot when all observations share one date', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: PriceTrend(
            [
              {'purchased_on': '2026-12-01', 'normalized_minor': '625'},
              {'purchased_on': '2026-12-01', 'normalized_minor': '500'},
            ],
            DigitStyle.western,
            'AED',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('These purchases are all from the same date.'),
      findsOneWidget,
    );
    final plot = find.descendant(
      of: find.byType(PriceTrend),
      matching: find.byType(ExcludeSemantics),
    );
    expect(plot, findsNothing);
  });
  for (final language in ['ar', 'en']) {
    testWidgets(
      'historic prices are labeled and currency is explicit ($language)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final name = language == 'ar' ? 'أرز' : 'Rice';
        final store = language == 'ar' ? 'متجر تجريبي' : 'Sample store';
        final key = GlobalKey();
        final product = Product(
          id: 'rice',
          householdId: 'home',
          name: name,
          createdBy: 'actor',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              settingsProvider.overrideWith(_Settings.new),
              priceProductsProvider.overrideWith(
                (_) => Stream.value([product]),
              ),
              recordedPricesProvider.overrideWith((_, query) async {
                expect(query, ('rice', 'AED', 'piece'));
                return [
                  {
                    'store': store,
                    'purchased_on': '2026-12-01',
                    'normalized_minor': '625',
                    'paid_minor': 1250,
                  },
                  {
                    'store': language == 'ar' ? 'متجر تاني' : 'Another store',
                    'purchased_on': '2026-11-30',
                    'normalized_minor': '500',
                    'paid_minor': 1000,
                  },
                ];
              }),
            ],
            child: RepaintBoundary(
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
                home: const PriceHistoryPage('AED'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final l = AppLocalizations.of(tester.element(find.byType(ListView)));
        expect(find.text(l.priceHistoricalOnly), findsOneWidget);
        await tester.tap(find.byType(DropdownButton<String>).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(name).last);
        await tester.pumpAndSettle();
        expect(find.text(store), findsOneWidget);
        expect(find.text(l.priceTrendTitle), findsOneWidget);
        expect(find.text(l.priceTrendBasis), findsOneWidget);
        expect(find.text(l.priceComparisonSample('2')), findsOneWidget);
        String rate(String amount) =>
            l.priceNormalized(amount, 'AED', l.priceOnePiece);
        expect(
          find.text(l.priceComparisonLatest(rate('6.25'))),
          findsOneWidget,
        );
        expect(
          find.text(l.priceComparisonAverage(rate('5.63'))),
          findsOneWidget,
        );
        expect(
          find.text(
            l.priceComparisonLowStore(
              language == 'ar' ? 'متجر تاني' : 'Another store',
            ),
          ),
          findsOneWidget,
        );
        expect(find.text(l.priceLinePaid('12.50 AED')), findsOneWidget);
        expect(
          find.text(l.priceNormalized('6.25', 'AED', l.priceOnePiece)),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        final path = Platform.environment['TALABAT_PRICE_RENDER_DIR'];
        if (path != null) {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final data = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File('$path/talabat-price-trend-$language.png')
                .writeAsBytes(data.buffer.asUint8List());
            image.dispose();
          });
        }
      },
    );
  }
}
