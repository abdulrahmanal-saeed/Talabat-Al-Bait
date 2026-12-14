import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:talabatalbeit/features/household/data/household_api.dart';
import 'package:talabatalbeit/features/household/data/household_providers.dart';
import 'package:talabatalbeit/features/notifications/notification_inbox.dart';
import 'package:talabatalbeit/features/notifications/notification_preferences.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

class _Api implements NotificationPreferencesApi {
  NotificationPreferences prefs = (
    revision: 'original',
    groupShopping: false,
    muted: {},
    start: const TimeOfDay(hour: 22, minute: 0),
    end: const TimeOfDay(hour: 7, minute: 0),
  );
  final writes = <NotificationPreferences>[];
  @override
  Future<NotificationPreferences> read(InboxScope scope) async => prefs;
  @override
  Future<void> save(InboxScope scope, NotificationPreferences values) async {
    expect(scope, (household: 'home', actor: 'actor'));
    writes.add(values);
    prefs = (
      revision: 'next',
      groupShopping: values.groupShopping,
      muted: values.muted,
      start: values.start,
      end: values.end,
    );
  }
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
  for (final lang in ['ar', 'en']) {
    testWidgets('notification settings stay draft until scoped save ($lang)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      final api = _Api();
      final locale = Locale(lang);
      final l = lookupAppLocalizations(locale);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            inboxScopeProvider.overrideWithValue((
              household: 'home',
              actor: 'actor',
            )),
            membershipProvider.overrideWith(
              (_) async => const HouseholdInfo(
                id: 'home',
                name: 'Home',
                currency: 'AED',
                timezone: 'Asia/Dubai',
                role: 'member',
              ),
            ),
            notificationPreferencesApiProvider.overrideWithValue(api),
          ],
          child: RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              locale: locale,
              theme: AppTheme.light(),
              localizationsDelegates: [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: const NotificationPreferencesPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final dir = Platform.environment['PREFS_CAPTURE_DIR'];
      if (dir != null) {
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('$dir/talabat-preferences-$lang.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      await tester.tap(find.text(l.notificationInboxShopping));
      await tester.tap(find.text(l.notificationShoppingUrgent));
      await tester.scrollUntilVisible(find.text(l.notificationEventTrip), 150);
      await tester.tap(find.text(l.notificationEventTrip));
      await tester.scrollUntilVisible(
        find.text(l.notificationEventMonthReport),
        145,
      );
      expect(find.text(l.notificationEventStockLow), findsOneWidget);
      expect(find.text(l.notificationEventStockExpiring), findsOneWidget);
      expect(find.text(l.notificationEventOfferExpiring), findsOneWidget);
      if (dir != null) {
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('$dir/talabat-summary-prefs-$lang.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      await tester.tap(find.text(l.notificationEventMonthReport));
      await tester.tap(find.text(l.notificationEventInvitation));
      await tester.scrollUntilVisible(find.text(l.notificationPrefsClear), 150);
      expect(
        find.text(l.notificationPrefsZone('\u2066Asia/Dubai\u2069')),
        findsOneWidget,
      );
      await tester.tap(find.text(l.notificationPrefsClear));
      await tester.pumpAndSettle();
      expect(api.writes, isEmpty);
      await tester.scrollUntilVisible(find.text(l.marketSave), 150);
      await tester.tap(find.text(l.marketSave));
      await tester.pumpAndSettle();
      expect(api.writes.single.muted, {
        'shopping_item_added',
        'shopping_urgent',
        'trip_completed',
        'month_report',
        'invitation_accepted',
      });
      expect(api.writes.single.revision, 'original');
      expect(api.writes.single.start, isNull);
    });
  }
}
