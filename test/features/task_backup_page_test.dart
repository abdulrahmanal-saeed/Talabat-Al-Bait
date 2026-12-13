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
  test('stock backup needs both sections and preserves exact decimal text', () {
    final archive = <String, dynamic>{
      'format': 'talabat-household-inventory',
      'version': 1,
      'household_id': 'home',
      'signature': 'a' * 64,
      'items': [
        {'low_stock_threshold': '1.230'},
      ],
    };
    expect(
      () => parseTaskBackup(
        jsonEncode(archive),
        'home',
        group: BackupGroup.inventory,
      ),
      throwsFormatException,
    );
    archive['batches'] = [
      {
        'batch': {'quantity': '2.530'},
      },
    ];
    final parsed = parseTaskBackup(
      jsonEncode(archive),
      'home',
      group: BackupGroup.inventory,
    );
    expect((parsed['items'] as List).single['low_stock_threshold'], '1.230');
    expect((parsed['batches'] as List).single['batch']['quantity'], '2.530');
  });
  for (final language in ['ar', 'en']) {
    testWidgets('shopping export never opens restore ($language)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final l = lookupAppLocalizations(Locale(language));
      final archive = <String, dynamic>{
        'format': 'talabat-household-shopping-export',
        'version': 1,
        'household_id': 'home',
        'restorable': false,
        'lists': [],
      };
      final api = _Tasks(archive);
      final shared = <TaskBackupJson>[];
      final container = ProviderContainer(
        overrides: [
          taskBackupScopeProvider.overrideWith((ref) => ref.watch(_scope)),
          taskBackupApiProvider(BackupGroup.shopping).overrideWithValue(api),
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
              home: const TaskBackupPage(
                scope: (household: 'home', actor: 'owner'),
                group: BackupGroup.shopping,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text(l.taskBackupPick), findsNothing);
      expect(find.text(l.shoppingExportScope), findsOneWidget);
      await tester.tap(find.text(l.shoppingExportAction));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text(l.shoppingExportPrivacy), findsOneWidget);
      final dir = Platform.environment['TALABAT_BACKUP_RENDER_DIR'];
      if (dir != null) {
        await tester.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary)
                  .toImage();
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          await File('$dir/talabat-shopping-export-$language.png')
              .writeAsBytes(bytes.buffer.asUint8List());
          image.dispose();
        });
      }
      expect(shared, isEmpty);
      await tester.tap(find.text(l.reportCsvChooseApp));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(shared, [archive]);
      expect(api.tokens, isEmpty);
      expect(
        () => parseTaskBackup(
          jsonEncode(archive),
          'home',
          group: BackupGroup.shopping,
        ),
        throwsFormatException,
      );
    });
  }
  for (final group in BackupGroup.values.where((group) => group.canRestore)) {
    for (final language in ['ar', 'en']) {
      testWidgets(
        'preview, conflict guard and exact confirmation (${group.name}, $language)',
        (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final l = lookupAppLocalizations(Locale(language));
          final library = {
            ..._fixture,
            'format': 'talabat-household-${group.code}',
            group.records: [],
            if (group == BackupGroup.inventory) 'batches': [],
          };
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
            find.text((switch (group) {
              BackupGroup.tasks => l.taskBackupExport,
              BackupGroup.recipes => l.recipeBackupExport,
              BackupGroup.meals => l.mealBackupExport,
              BackupGroup.inventory => l.inventoryBackupExport,
              BackupGroup.budgets => l.budgetBackupExport,
              BackupGroup.expenses => l.expenseBackupExport,
              BackupGroup.receiptPurchases => l.receiptPurchaseBackupExport,
              BackupGroup.shoppingBackup => l.shoppingBackupExport,
              BackupGroup.trips => l.tripBackupExport,
              BackupGroup.recurring => l.recurringBackupExport,
              BackupGroup.shopping => throw StateError('Export only'),
            })),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          expect(
            find.text((switch (group) {
              BackupGroup.tasks => l.taskBackupPrivacy,
              BackupGroup.recipes => l.recipeBackupPrivacy,
              BackupGroup.meals => l.mealBackupPrivacy,
              BackupGroup.inventory => l.inventoryBackupPrivacy,
              BackupGroup.budgets => l.budgetBackupPrivacy,
              BackupGroup.expenses => l.expenseBackupPrivacy,
              BackupGroup.receiptPurchases => l.receiptPurchaseBackupPrivacy,
              BackupGroup.shoppingBackup => l.shoppingBackupPrivacy,
              BackupGroup.trips => l.tripBackupPrivacy,
              BackupGroup.recurring => l.recurringBackupPrivacy,
              BackupGroup.shopping => throw StateError('Export only'),
            })),
            findsOneWidget,
          );
          expect(shared, isEmpty);
          await tester.tap(find.text(l.marketCancel));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          expect(shared, isEmpty);
          await tester.tap(
            find.text((switch (group) {
              BackupGroup.tasks => l.taskBackupExport,
              BackupGroup.recipes => l.recipeBackupExport,
              BackupGroup.meals => l.mealBackupExport,
              BackupGroup.inventory => l.inventoryBackupExport,
              BackupGroup.budgets => l.budgetBackupExport,
              BackupGroup.expenses => l.expenseBackupExport,
              BackupGroup.receiptPurchases => l.receiptPurchaseBackupExport,
              BackupGroup.shoppingBackup => l.shoppingBackupExport,
              BackupGroup.trips => l.tripBackupExport,
              BackupGroup.recurring => l.recurringBackupExport,
              BackupGroup.shopping => throw StateError('Export only'),
            })),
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
            find.text((switch (group) {
              BackupGroup.tasks => l.taskBackupBlocked,
              BackupGroup.recipes => l.recipeBackupBlocked,
              BackupGroup.meals => l.mealBackupBlocked,
              BackupGroup.inventory => l.inventoryBackupBlocked,
              BackupGroup.budgets => l.budgetBackupBlocked,
              BackupGroup.expenses => l.expenseBackupBlocked,
              BackupGroup.receiptPurchases => l.receiptPurchaseBackupBlocked,
              BackupGroup.shoppingBackup => l.shoppingBackupBlocked,
              BackupGroup.trips => l.tripBackupBlocked,
              BackupGroup.recurring => l.recurringBackupBlocked,
              BackupGroup.shopping => throw StateError('Export only'),
            })),
            findsOneWidget,
          );
          expect(
            find.text((switch (group) {
              BackupGroup.tasks => l.taskBackupRestoreConfirm,
              BackupGroup.recipes => l.recipeBackupRestore,
              BackupGroup.meals => l.mealBackupRestore,
              BackupGroup.inventory => l.inventoryBackupRestore,
              BackupGroup.budgets => l.budgetBackupRestore,
              BackupGroup.expenses => l.expenseBackupRestore,
              BackupGroup.receiptPurchases => l.receiptPurchaseBackupRestore,
              BackupGroup.shoppingBackup => l.shoppingBackupRestore,
              BackupGroup.trips => l.tripBackupRestore,
              BackupGroup.recurring => l.recurringBackupRestore,
              BackupGroup.shopping => throw StateError('Export only'),
            })),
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
              (switch (group) {
                BackupGroup.tasks => l.taskBackupPreviewMissing,
                BackupGroup.recipes => l.recipeBackupMissing,
                BackupGroup.meals => l.mealBackupMissing,
                BackupGroup.inventory => l.inventoryBackupMissing,
                BackupGroup.budgets => l.budgetBackupMissing,
                BackupGroup.expenses => l.expenseBackupMissing,
                BackupGroup.receiptPurchases => l.receiptPurchaseBackupMissing,
                BackupGroup.shoppingBackup => l.shoppingBackupMissing,
                BackupGroup.trips => l.tripBackupMissing,
                BackupGroup.recurring => l.recurringBackupMissing,
                BackupGroup.shopping => throw StateError('Export only'),
              })(2),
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
            find.text((switch (group) {
              BackupGroup.tasks => l.taskBackupRestoreConfirm,
              BackupGroup.recipes => l.recipeBackupRestore,
              BackupGroup.meals => l.mealBackupRestore,
              BackupGroup.inventory => l.inventoryBackupRestore,
              BackupGroup.budgets => l.budgetBackupRestore,
              BackupGroup.expenses => l.expenseBackupRestore,
              BackupGroup.receiptPurchases => l.receiptPurchaseBackupRestore,
              BackupGroup.shoppingBackup => l.shoppingBackupRestore,
              BackupGroup.trips => l.tripBackupRestore,
              BackupGroup.recurring => l.recurringBackupRestore,
              BackupGroup.shopping => throw StateError('Export only'),
            })),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          expect(api.tokens, [null, null, 'verified']);
          expect(
            find.text(
              (switch (group) {
                BackupGroup.tasks => l.taskBackupRestored,
                BackupGroup.recipes => l.recipeBackupRestored,
                BackupGroup.meals => l.mealBackupRestored,
                BackupGroup.inventory => l.inventoryBackupRestored,
                BackupGroup.budgets => l.budgetBackupRestored,
                BackupGroup.expenses => l.expenseBackupRestored,
                BackupGroup.receiptPurchases => l.receiptPurchaseBackupRestored,
                BackupGroup.shoppingBackup => l.shoppingBackupRestored,
                BackupGroup.trips => l.tripBackupRestored,
                BackupGroup.recurring => l.recurringBackupRestored,
                BackupGroup.shopping => throw StateError('Export only'),
              })(2),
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
            find.text((switch (group) {
              BackupGroup.tasks => l.taskBackupRestoreConfirm,
              BackupGroup.recipes => l.recipeBackupRestore,
              BackupGroup.meals => l.mealBackupRestore,
              BackupGroup.inventory => l.inventoryBackupRestore,
              BackupGroup.budgets => l.budgetBackupRestore,
              BackupGroup.expenses => l.expenseBackupRestore,
              BackupGroup.receiptPurchases => l.receiptPurchaseBackupRestore,
              BackupGroup.shoppingBackup => l.shoppingBackupRestore,
              BackupGroup.trips => l.tripBackupRestore,
              BackupGroup.recurring => l.recurringBackupRestore,
              BackupGroup.shopping => throw StateError('Export only'),
            })),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          expect(api.tokens, [null, null, 'verified', null]);
        },
      );
    }
  }
}
