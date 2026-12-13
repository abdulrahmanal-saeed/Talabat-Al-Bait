import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:talabatalbeit/core/settings/settings_controller.dart';
import 'package:talabatalbeit/core/database/scoped_database.dart';
import 'package:talabatalbeit/core/supabase/supabase_providers.dart';
import 'package:talabatalbeit/features/market/data/market_models.dart';
import 'package:talabatalbeit/features/offers/offer_history_comparison.dart';
import 'package:talabatalbeit/features/prices/price_history.dart';
import 'package:talabatalbeit/features/market/data/market_providers.dart';
import 'package:talabatalbeit/features/offers/manual_offers_page.dart';
import 'package:talabatalbeit/features/budget/data/finance_providers.dart';
import 'package:talabatalbeit/features/budget/domain/finance_records.dart';
import 'package:talabatalbeit/features/household/data/household_api.dart';
import 'package:talabatalbeit/features/household/data/household_providers.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

class _Settings extends SettingsController {
  @override
  AppSettings build() => const AppSettings();
}

class _House extends ActiveHouseholdId {
  @override
  String? build() => 'home';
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
  test('offer rates normalize exact equivalent packages before comparing', () {
    final expected = ('kg', BigInt.from(2500));
    expect(normalizeOfferRate(1250, 500000, 'g'), expected);
    expect(normalizeOfferRate(1250, 500, 'kg'), expected);
    expect(normalizeOfferRate(1250, 500000, 'ml'), ('l', BigInt.from(2500)));
    expect(normalizeOfferRate(5, 2000, 'piece'), ('piece', BigInt.from(3)));
    expect(() => normalizeOfferRate(5, 500, 'piece'), throwsArgumentError);
  });
  for (final language in ['ar', 'en']) {
    testWidgets(
      'saved offer amount, potential savings and expired archive ($language)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final key = GlobalKey();
        final name = language == 'ar' ? 'أرز' : 'Rice';
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              settingsProvider.overrideWith(_Settings.new),
              activeHouseholdIdProvider.overrideWith(_House.new),
              authUserIdProvider.overrideWith((_) => Stream.value('actor')),
              priceProductsProvider.overrideWith(
                (_) => Stream.value([
                  Product(
                    id: 'rice',
                    householdId: 'home',
                    name: name,
                    createdBy: 'actor',
                    createdAt: DateTime(2026),
                    updatedAt: DateTime(2026),
                  ),
                ]),
              ),
              recordedPricesProvider.overrideWith((_, query) async {
                expect(query, ('rice', 'AED', 'piece'));
                return [
                  {
                    'normalized_minor': '500',
                    'purchased_on': '2026-12-01',
                    'store': 'Past store',
                  },
                ];
              }),
              membershipProvider.overrideWith(
                (_) async => const HouseholdInfo(
                  id: 'home',
                  name: 'Sample home',
                  currency: 'AED',
                  timezone: 'Asia/Dubai',
                  role: 'owner',
                ),
              ),
              financeSnapshotProvider.overrideWith(
                (_) => Stream.value(const FinanceSnapshot()),
              ),
              shoppingListsProvider.overrideWith((_) => Stream.value(const [])),
              manualOffersProvider.overrideWith(
                (_, archived) async => [
                  {
                    'product_name': name,
                    'store': language == 'ar' ? 'متجر تجريبي' : 'Sample store',
                    'currency': 'AED',
                    'offer_minor': 1250,
                    'original_minor': 1525,
                    'state': archived ? 'expired' : 'saved',
                    'source_link': 'https://store.example/offer',
                  },
                ],
              ),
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
                home: const ManualOffersPage(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final l = AppLocalizations.of(tester.element(find.byType(ListView)));
        expect(find.text(l.offersManualOnly), findsOneWidget);
        expect(find.text(l.offersPriceLabel('12.50 AED')), findsOneWidget);
        expect(find.text(l.offersOriginalLabel('15.25 AED')), findsOneWidget);
        expect(find.text(l.offersSavings('2.75 AED')), findsOneWidget);
        expect(find.text(l.offersUnverifiedSource), findsOneWidget);
        await tester.tap(find.text(l.offersCompare));
        await tester.pumpAndSettle();
        expect(find.text(l.offersCompareHint), findsOneWidget);
        await tester.tap(find.byType(DropdownButton<String>).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(name).last);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField),
          language == 'ar' ? '٢' : '2',
        );
        await tester.tap(find.widgetWithText(FilledButton, l.offersCompare));
        await tester.pumpAndSettle();
        expect(
          find.text(
            l.offersPriceLabel(
              l.priceNormalized('6.25', 'AED', l.priceOnePiece),
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            l.offersLastRecorded(
              l.priceNormalized('5.00', 'AED', l.priceOnePiece),
            ),
          ),
          findsOneWidget,
        );
        expect(find.text('Past store'), findsOneWidget);
        final path = Platform.environment['TALABAT_OFFERS_RENDER_DIR'];
        if (path != null) {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final data = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File('$path/talabat-offer-comparison-$language.png')
                .writeAsBytes(data.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.tap(find.text(l.close));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.offersArchive));
        await tester.pumpAndSettle();
        expect(find.text(l.offersExpired), findsOneWidget);
        expect(find.text(l.offersToList), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
