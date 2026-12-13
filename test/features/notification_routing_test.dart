import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talabatalbeit/app/app.dart';
import 'package:talabatalbeit/core/notifications/notification_hint.dart';
import 'package:talabatalbeit/core/notifications/notification_service.dart';
import 'package:talabatalbeit/core/settings/settings_controller.dart';
import 'package:talabatalbeit/features/notifications/notification_inbox.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

const _home = (household: 'house', actor: 'person');
final _scope = StateProvider<InboxScope?>((_) => _home);

class _Api implements NotificationInboxApi {
  Completer<String?>? delayed;
  final marked = <String?>[];
  @override
  Future<String?> kindFor(String household, String id) async {
    expect(household, _home.household);
    if (id == 'foreign') return null;
    if (id == 'slow') return delayed!.future;
    return 'meal_planned';
  }

  @override
  Future<List<InboxNotice>> list(String household, InboxCursor? before) async =>
      [];
  @override
  Future<int> unread(String household) async => 0;
  @override
  Future<void> markRead(String household, String? id) async => marked.add(id);
}

void main() {
  testWidgets(
    'foreground and taps require verified inbox rows under current scope',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final events = StreamController<NotificationHint>.broadcast();
      addTearDown(events.close);
      final api = _Api();
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          for (final (path, label) in [
            ('/home', 'Home screen'),
            ('/food', 'Food screen'),
            ('/notifications', 'Inbox screen'),
          ])
            GoRoute(
              path: path,
              builder: (_, _) => Scaffold(body: Text(label)),
            ),
        ],
      );
      addTearDown(router.dispose);
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          inboxScopeProvider.overrideWith((ref) => ref.watch(_scope)),
          notificationHintsProvider.overrideWithValue(events.stream),
          notificationInboxApiProvider.overrideWithValue(api),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: RepaintBoundary(
            key: key,
            child: TalabatApp(router: router),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l = AppLocalizations.of(tester.element(find.text('Home screen')));
      events.add(const NotificationHint('foreign', open: true));
      await tester.pumpAndSettle();
      expect(api.marked, isEmpty);
      expect(find.text('Home screen'), findsOneWidget);
      events.add(const NotificationHint('foreground', open: false));
      await tester.pumpAndSettle();
      expect(find.text(l.notificationInboxGeneric), findsOneWidget);
      final dir = Platform.environment['NOTIFICATION_BANNER_CAPTURE_DIR'];
      if (dir != null) {
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('$dir/talabat-notification-banner.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      expect(api.marked, isEmpty);
      events.add(const NotificationHint('open', open: true));
      await tester.pumpAndSettle();
      expect(api.marked, ['open']);
      expect(find.text('Food screen'), findsOneWidget);
      router.go('/home');
      await tester.pumpAndSettle();
      api.delayed = Completer<String?>();
      events.add(const NotificationHint('slow', open: true));
      await tester.pump();
      container.read(_scope.notifier).state = (
        household: 'another',
        actor: 'other',
      );
      await tester.pump();
      api.delayed!.complete('meal_planned');
      await tester.pumpAndSettle();
      expect(api.marked, ['open']);
      expect(find.text('Home screen'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
