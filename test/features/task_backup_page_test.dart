import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/app/theme/app_theme.dart';
import 'package:talabatalbeit/features/settings/data/task_backup.dart';
import 'package:talabatalbeit/features/settings/presentation/task_backup_page.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

final _scope = StateProvider<TaskBackupScope?>(
  (_) => (household: 'home', actor: 'owner'),
);
final _fixture = <String, dynamic>{
  'format': 'talabat-household-tasks',
  'version': 1,
  'household_id': 'home',
  'tasks': [],
  'signature': 'a' * 64,
};

class _Tasks implements TaskBackupApi {
  _Tasks(this.fixture);
  final TaskBackupJson fixture;
  final tokens = <String?>[];
  int conflicts = 0;
  @override
  Future<TaskBackupJson> export(TaskBackupScope scope) async => fixture;
  @override
  Future<TaskBackupPreview> inspect(
    TaskBackupScope scope,
    TaskBackupJson backup, {
    String? token,
  }) async {
    tokens.add(token);
    return TaskBackupPreview({
      'missing': 2,
      'unchanged': 1,
      'conflicts': conflicts,
      'unavailable': 0,
      'restored': token == null ? 0 : 2,
      'preview': 'verified',
    });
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
  test(
    'rejects a backup from a different household or version before upload',
    () {
      expect(
        () => parseTaskBackup(jsonEncode(_fixture), 'other'),
        throwsFormatException,
      );
      expect(
        () => parseTaskBackup(jsonEncode({..._fixture, 'version': 2}), 'home'),
        throwsFormatException,
      );
      expect(() => parseTaskBackup('[]', 'home'), throwsFormatException);
      expect(
        () => parseTaskBackup(
          jsonEncode(_fixture),
          'home',
          group: BackupGroup.recipes,
        ),
        throwsFormatException,
      );
    },
  );
  for (final group in BackupGroup.values) {
    for (final language in ['ar', 'en']) {
      testWidgets(
        'preview, conflict guard and exact confirmation (${group.name}, $language)',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final l = lookupAppLocalizations(Locale(language));
          final recipes = group == BackupGroup.recipes;
          final library = recipes
              ? {..._fixture, 'format': 'talabat-household-food', 'entries': []}
              : _fixture;
          final api = _Tasks(library);
          final shared = <TaskBackupJson>[];
          final container = ProviderContainer(
            overrides: [
              taskBackupScopeProvider.overrideWith((ref) => ref.watch(_scope)),
              taskBackupApiProvider(group).overrideWithValue(api),
              taskBackupPickProvider.overrideWithValue(
                () async => jsonEncode(library),
              ),
              taskBackupShareProvider.overrideWithValue(
                (data) async => shared.add(data),
              ),
            ],
          );
          addTearDown(container.dispose);
          final key = GlobalKey();
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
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
                  home: TaskBackupPage(
                    scope: const (household: 'home', actor: 'owner'),
                    group: group,
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          await tester.tap(
            find.text((recipes ? l.recipeBackupExport : l.taskBackupExport)),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          expect(
            find.text((recipes ? l.recipeBackupPrivacy : l.taskBackupPrivacy)),
            findsOneWidget,
          );
          expect(shared, isEmpty);
          await tester.tap(find.text(l.marketCancel));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          expect(shared, isEmpty);
          await tester.tap(
            find.text((recipes ? l.recipeBackupExport : l.taskBackupExport)),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          await tester.tap(find.text(l.reportCsvChooseApp));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          expect(shared, hasLength(1));
          api.conflicts = 1;
          await tester.tap(find.text(l.taskBackupPick));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          expect(
            find.text((recipes ? l.recipeBackupBlocked : l.taskBackupBlocked)),
            findsOneWidget,
          );
          expect(
            find.text(
              (recipes ? l.recipeBackupRestore : l.taskBackupRestoreConfirm),
            ),
            findsNothing,
          );
          await tester.tap(find.text(l.marketCancel));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          api.conflicts = 0;
          await tester.tap(find.text(l.taskBackupPick));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          expect(
            find.text(
              (recipes ? l.recipeBackupMissing : l.taskBackupPreviewMissing)(2),
            ),
            findsOneWidget,
          );
          expect(api.tokens, [null, null]);
          final dir = Platform.environment['TALABAT_BACKUP_RENDER_DIR'];
          if (dir != null) {
            await tester.runAsync(() async {
              final boundary =
                  key.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary;
              final image = await boundary.toImage();
              final bytes = (await image.toByteData(
                format: ui.ImageByteFormat.png,
              ))!;
              await File('$dir/talabat-${group.name}-backup-$language.png')
                  .writeAsBytes(bytes.buffer.asUint8List());
              image.dispose();
            });
          }
          await tester.tap(
            find.text(
              (recipes ? l.recipeBackupRestore : l.taskBackupRestoreConfirm),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          expect(api.tokens, [null, null, 'verified']);
          expect(
            find.text(
              (recipes ? l.recipeBackupRestored : l.taskBackupRestored)(2),
            ),
            findsOneWidget,
          );
          await tester.tap(find.text(l.taskBackupPick));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          container.read(_scope.notifier).state = null;
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          await tester.tap(
            find.text(
              (recipes ? l.recipeBackupRestore : l.taskBackupRestoreConfirm),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          expect(api.tokens, [null, null, 'verified', null]);
        },
      );
    }
  }
}
