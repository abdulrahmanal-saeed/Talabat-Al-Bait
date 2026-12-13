import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:talabatalbeit/core/settings/settings_controller.dart';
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
            await File('$path/talabat-offers-$language.png')
                .writeAsBytes(data.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.tap(find.text(l.offersArchive));
        await tester.pumpAndSettle();
        expect(find.text(l.offersExpired), findsOneWidget);
        expect(find.text(l.offersToList), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
