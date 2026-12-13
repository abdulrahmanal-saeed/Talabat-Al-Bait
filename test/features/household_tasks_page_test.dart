import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:talabatalbeit/core/database/app_database.dart';
import 'package:talabatalbeit/features/household/data/household_api.dart';
import 'package:talabatalbeit/features/household/data/household_providers.dart';
import 'package:talabatalbeit/features/tasks/household_tasks_page.dart';
import 'package:talabatalbeit/features/tasks/task_providers.dart';
import 'package:talabatalbeit/features/tasks/task_repository.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

class _Offline implements TaskApi, TaskHistoryApi {
  @override
  Future<List<TaskHistoryEntry>> history(String household, String id) async => [
    (
      completed: false,
      at: DateTime.utc(2026, 12, 13, 15, 30),
      actor: 'someone',
    ),
    (completed: true, at: DateTime.utc(2026, 12, 12, 10, 30), actor: 'actor'),
  ];
  @override
  Future<void> submit(TaskJson request) async => throw StateError('Offline');
  @override
  Future<List<TaskJson>> changes(String household, int after) async => [];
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
  test('queued title survives database reopen', () async {
    final dir = await Directory.systemTemp.createTemp('talabat-task-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/tasks.sqlite');
    final first = AppDatabase(NativeDatabase(file));
    final repo = TaskRepository(first, _Offline(), 'home', 'actor');
    await repo.create('Water plants');
    expect(await repo.sync(), isFalse);
    final op = (await repo.watch().first).pending.single;
    await expectLater(repo.dismiss(op.op), throwsStateError);
    await first.close();
    final second = AppDatabase(NativeDatabase(file));
    addTearDown(second.close);
    expect(
      (await TaskRepository(
        second,
        _Offline(),
        'home',
        'actor',
      ).watch().first).pending.single,
      op,
    );
    expect(
      (await TaskRepository(
        second,
        _Offline(),
        'home',
        'other',
      ).watch().first).pending,
      isEmpty,
    );
  });
  for (final language in ['ar', 'en']) {
    testWidgets('title-only capture while offline ($language)', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      final db = AppDatabase(NativeDatabase.memory());
      final repo = TaskRepository(db, _Offline(), 'home', 'actor');
      final l = lookupAppLocalizations(Locale(language));
      final title = language == 'ar' ? 'اسقي الزرع' : 'Water the plants';
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            taskRepositoryProvider.overrideWithValue(repo),
            membershipProvider.overrideWith(
              (_) async => const HouseholdInfo(
                id: 'home',
                name: 'Home',
                role: 'owner',
                currency: 'AED',
                timezone: 'Asia/Dubai',
              ),
            ),
            taskMembersProvider('home').overrideWith(
              (_) async => [
                HouseholdMember(
                  userId: 'actor',
                  displayName: language == 'ar' ? 'مريم' : 'Mariam',
                  role: 'owner',
                  isMe: true,
                ),
              ],
            ),
            taskSnapshotProvider.overrideWith(
              (_) => Stream.value((
                tasks: const [
                  HouseholdTask('existing', 'Recycling', 1, false),
                  HouseholdTask(
                    'later',
                    'Later',
                    1,
                    false,
                    dueOn: '2026-12-19',
                  ),
                  HouseholdTask(
                    'earlier',
                    'Earlier',
                    1,
                    false,
                    dueOn: '2026-12-14',
                    dueTime: '19:30',
                  ),
                  HouseholdTask(
                    'done',
                    'Done task',
                    1,
                    true,
                    dueOn: '2026-12-13',
                  ),
                ],
                pending: const <PendingTask>[],
                synced: true,
              )),
            ),
          ],
          child: RepaintBoundary(
            key: key,
            child: MaterialApp(
              locale: Locale(language),
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              localizationsDelegates: [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: const HouseholdTasksPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.tasksScheduled));
      await tester.pumpAndSettle();
      expect(find.text('Recycling'), findsNothing);
      expect(find.text('Done task'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Earlier')).dy,
        lessThan(tester.getTopLeft(find.text('Later')).dy),
      );
      await tester.tap(find.text(l.tasksScheduled));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l.tasksMoreActions).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.tasksHistory));
      await tester.pumpAndSettle();
      expect(find.text(l.tasksReopened), findsOneWidget);
      expect(find.textContaining(l.tasksMemberUnavailable), findsOneWidget);
      expect(
        find.textContaining(language == 'ar' ? 'مريم' : 'Mariam'),
        findsOneWidget,
      );
      final historyPath =
          Platform.environment['TALABAT_TASK_HISTORY_RENDER_DIR'];
      if (historyPath != null) {
        await tester.runAsync(() async {
          final render =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await render.toImage();
          final data = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          await File('$historyPath/talabat-task-history-$language.png')
              .writeAsBytes(data.buffer.asUint8List());
          image.dispose();
        });
      }
      await tester.tap(find.text(l.close));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.tasksAdd));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.marketSave));
      await tester.pumpAndSettle();
      expect(find.text(l.tasksTitleRequired), findsOneWidget);
      await tester.enterText(find.byType(TextField), title);
      await tester.pumpAndSettle();
      expect(find.text(l.tasksTitleRequired), findsNothing);
      final path = Platform.environment['TALABAT_TASKS_RENDER_DIR'];
      if (path != null) {
        await tester.runAsync(() async {
          final render =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await render.toImage();
          final data = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          await File('$path/talabat-task-add-$language.png')
              .writeAsBytes(data.buffer.asUint8List());
          image.dispose();
        });
      }
      await tester.tap(find.text(l.marketSave));
      await tester.pumpAndSettle();
      final raw = await db.select(db.outbox).getSingle();
      expect(raw.entity, 'household_task');
      expect(raw.action, 'create');
      expect(raw.payload, contains(title));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(db.close);
    });
  }
}
