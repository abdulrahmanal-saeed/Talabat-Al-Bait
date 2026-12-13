import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:talabatalbeit/core/settings/settings_controller.dart';
import 'package:talabatalbeit/features/notifications/notification_inbox.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

const _home = (household: 'home', actor: 'me');
final _scope = StateProvider<InboxScope?>((_) => _home);

class _Inbox implements NotificationInboxApi {
  final rows = <InboxNotice>[
    const InboxNotice(
      id: 'meal',
      kind: 'meal_planned',
      time: '2026-12-14T09:15:00Z',
      read: false,
    ),
    const InboxNotice(
      id: 'shop',
      kind: 'shopping_item_added',
      time: '2026-12-13T08:00:00Z',
      read: false,
    ),
    const InboxNotice(
      id: 'budget',
      kind: 'budget_threshold',
      time: '2026-12-11T16:00:00Z',
      read: true,
    ),
  ];
  final changes = <String?>[];
  @override
  Future<List<InboxNotice>> list(String household, InboxCursor? before) async =>
      [...rows];
  @override
  Future<int> unread(String household) async =>
      rows.where((n) => !n.read).length;
  @override
  Future<String?> kindFor(String household, String id) async {
    final matching = rows.where((row) => row.id == id);
    return matching.isEmpty ? null : matching.single.kind;
  }

  @override
  Future<void> markRead(String household, String? id) async {
    expect(household, 'home');
    changes.add(id);
    for (var i = 0; i < rows.length; i++) {
      final n = rows[i];
      if (id == null || n.id == id) {
        rows[i] = InboxNotice(id: n.id, kind: n.kind, time: n.time, read: true);
      }
    }
  }
}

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
    testWidgets(
      'recipient can mark one or all as read, then scope hides history ($lang)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final key = GlobalKey();
        final locale = Locale(lang);
        final l = lookupAppLocalizations(locale);
        final api = _Inbox();
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            inboxScopeProvider.overrideWith((ref) => ref.watch(_scope)),
            notificationInboxApiProvider.overrideWithValue(api),
          ],
        );
        addTearDown(container.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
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
                home: const NotificationInboxPage(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(l.notificationInboxMeal), findsOneWidget);
        expect(find.text(l.notificationInboxBudget), findsOneWidget);
        expect(find.byTooltip(l.notificationInboxReadOne), findsNWidgets(2));
        final dir = Platform.environment['INBOX_CAPTURE_DIR'];
        if (dir != null) {
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File('$dir/talabat-inbox-$lang.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.tap(find.byTooltip(l.notificationInboxReadOne).first);
        await tester.pumpAndSettle();
        expect(api.changes, ['meal']);
        expect(find.byTooltip(l.notificationInboxReadOne), findsOneWidget);
        await tester.tap(find.text(l.notificationInboxReadAll));
        await tester.pumpAndSettle();
        expect(api.changes, ['meal', null]);
        expect(find.byTooltip(l.notificationInboxReadOne), findsNothing);
        expect(find.text(l.notificationInboxReadAll), findsNothing);
        container.read(_scope.notifier).state = null;
        await tester.pumpAndSettle();
        expect(find.text(l.notificationInboxUnavailable), findsOneWidget);
        expect(find.text(l.notificationInboxMeal), findsNothing);
      },
    );
  }
}
