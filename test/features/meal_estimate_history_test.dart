import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:talabatalbeit/core/settings/settings_controller.dart';
import 'package:talabatalbeit/features/food/domain/food_models.dart';
import 'package:talabatalbeit/features/food/domain/monthly_meal_summary.dart';
import 'package:talabatalbeit/features/food/presentation/meal_estimate_history.dart';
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
    testWidgets('lists only explicitly saved estimates ($lang)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final locale = Locale(lang);
      final l = lookupAppLocalizations(locale);
      final key = GlobalKey();
      const reportKey = (
        home: 'home',
        actor: 'actor',
        month: '2026-12-01',
        currency: 'AED',
      );
      final summary = MonthlyMealSummary([
        PlannedMeal(
          id: 'meal-a',
          entryId: 'entry-a',
          day: DateTime.utc(2026, 12, 12),
          slot: 'Dinner',
        ),
        PlannedMeal(
          id: 'meal-b',
          entryId: 'entry-b',
          day: DateTime.utc(2026, 12, 13),
          slot: 'Dinner',
        ),
      ], DateTime(2026, 12));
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
            monthlyMealEstimateProvider.overrideWith(
              (ref, _) async => [
                {
                  'meal_id': 'meal-a',
                  'revision': 2,
                  'ingredient_count': 3,
                  'total_minor': '1310',
                  'estimated_at': '2026-12-12',
                },
              ],
            ),
          ],
          child: MaterialApp(
            locale: locale,
            theme: AppTheme.light(),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: RepaintBoundary(
                key: key,
                child: Material(
                  color: AppTheme.light().scaffoldBackgroundColor,
                  child: MonthlyMealEstimates(
                    reportKey: reportKey,
                    month: DateTime(2026, 12),
                    summary: summary,
                    entries: {
                      'entry-a': FoodEntry(
                        id: 'entry-a',
                        kind: FoodKind.recipe,
                        name: lang == 'ar' ? 'أرز' : 'Rice',
                      ),
                      'entry-b': FoodEntry(
                        id: 'entry-b',
                        kind: FoodKind.recipe,
                        name: lang == 'ar' ? 'عدس' : 'Lentils',
                      ),
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.mealEstimateHistoryTitle));
      await tester.pumpAndSettle();
      expect(find.text(lang == 'ar' ? 'أرز' : 'Rice'), findsOneWidget);
      expect(find.text(lang == 'ar' ? 'عدس' : 'Lentils'), findsNothing);
      expect(find.text('13.10 AED'), findsOneWidget);
      expect(find.text(l.mealEstimateHistoryEmpty), findsNothing);
      expect(find.textContaining(l.mealEstimateHistoryTitle), findsOneWidget);
      final dir = Platform.environment['MEAL_ESTIMATE_HISTORY_CAPTURE_DIR'];
      if (dir != null) {
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final shot = await boundary.toImage();
          final bytes = await shot.toByteData(format: ui.ImageByteFormat.png);
          await File('$dir/talabat-meal-estimates-$lang.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          shot.dispose();
        });
      }
    });

    testWidgets('shows an empty, not zero, history ($lang)', (tester) async {
      final locale = Locale(lang);
      final l = lookupAppLocalizations(locale);
      const reportKey = (
        home: 'home',
        actor: 'actor',
        month: '2026-12-01',
        currency: 'AED',
      );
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
            monthlyMealEstimateProvider.overrideWith((ref, _) async => []),
          ],
          child: MaterialApp(
            locale: locale,
            theme: AppTheme.light(),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MonthlyMealEstimates(
                reportKey: reportKey,
                month: DateTime(2026, 12),
                summary: MonthlyMealSummary(const [], DateTime(2026, 12)),
                entries: const {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.mealEstimateHistoryTitle));
      await tester.pumpAndSettle();
      expect(find.text(l.mealEstimateHistoryEmpty), findsOneWidget);
      expect(find.text('0.00 AED'), findsNothing);
    });
  }
}
