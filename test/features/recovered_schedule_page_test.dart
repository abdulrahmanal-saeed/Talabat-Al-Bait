import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:talabatalbeit/features/settings/data/task_backup.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/settings/presentation/recovered_schedule_page.dart';
import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    data.initializeTimeZones();
    await (FontLoader(
      'Cairo',
    )..addFont(rootBundle.load('assets/fonts/Cairo.ttf'))).load();
  });

  test('uses the household timezone rather than device time', () {
    expect(
      resolveRecoveredScheduleTime(
        tz.getLocation('Asia/Dubai'),
        2026,
        12,
        20,
        8,
        30,
        now: DateTime.utc(2026, 12, 18),
      ),
      DateTime.utc(2026, 12, 20, 4, 30),
    );
  });

  test('rejects nonexistent, repeated or past local times', () {
    final zone = tz.getLocation('America/New_York');
    final now = DateTime.utc(2026, 1, 1);
    expect(
      () => resolveRecoveredScheduleTime(zone, 2026, 3, 8, 2, 30, now: now),
      throwsFormatException,
    );
    expect(
      () => resolveRecoveredScheduleTime(zone, 2026, 11, 1, 1, 30, now: now),
      throwsFormatException,
    );
    expect(
      () => resolveRecoveredScheduleTime(zone, 2025, 12, 1, 10, 0, now: now),
      throwsFormatException,
    );
  });
  for (final language in ['ar', 'en']) {
    testWidgets(
      'explicitly confirms reviewed future household time ($language)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        const scope = (household: 'home', actor: 'owner');
        final instant = DateTime.utc(2035, 4, 1, 4, 30);
        final calls = <(TaskBackupScope, Object?, Object?, DateTime)>[];
        final container = ProviderContainer(
          overrides: [
            taskBackupScopeProvider.overrideWithValue(scope),
            recoveredSchedulesProvider(scope).overrideWith(
              (_) async => [
                {
                  'id': 'rice',
                  'name': 'Rice',
                  'timezone': 'Asia/Dubai',
                  'revision': 'original',
                },
              ],
            ),
            recoveredScheduleTimePickerProvider.overrideWithValue(
              (_, _) async => instant,
            ),
            resumeRecoveredScheduleProvider.overrideWithValue((
              active,
              row,
              selected,
            ) async {
              calls.add((active, row['id'], row['revision'], selected));
            }),
          ],
        );
        addTearDown(container.dispose);
        final l = lookupAppLocalizations(Locale(language));
        final boundaryKey = GlobalKey();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: RepaintBoundary(
              key: boundaryKey,
              child: MaterialApp(
                locale: Locale(language),
                theme: AppTheme.light(),
                debugShowCheckedModeBanner: false,
                localizationsDelegates: [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                home: const RecoveredSchedulePage(scope: scope),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));
        await tester.tap(find.text(l.recoveredSchedulesChoose));
        await tester.pumpAndSettle();
        expect(calls, isEmpty);
        expect(find.textContaining('Asia/Dubai'), findsWidgets);
        final dir = Platform.environment['TALABAT_BACKUP_RENDER_DIR'];
        if (dir != null) {
          await tester.runAsync(() async {
            final image =
                await (boundaryKey.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary)
                    .toImage();
            final data = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File('$dir/talabat-schedule-confirm-$language.png')
                .writeAsBytes(data.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.tap(find.text(l.marketCancel));
        await tester.pumpAndSettle();
        expect(calls, isEmpty);
        await tester.tap(find.text(l.recoveredSchedulesChoose));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.recoveredSchedulesStart));
        await tester.pumpAndSettle();
        expect(calls, [(scope, 'rice', 'original', instant)]);
      },
    );
  }
}
