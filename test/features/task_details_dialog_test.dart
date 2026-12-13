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
import 'package:talabatalbeit/features/tasks/task_details_dialog.dart';
import 'package:talabatalbeit/features/tasks/task_providers.dart';
import 'package:talabatalbeit/features/tasks/task_repository.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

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
      'optional details and two chosen household members ($language)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final key = GlobalKey();
        final l = lookupAppLocalizations(Locale(language));
        final rtl = language == 'ar';
        final title = rtl ? 'اسقي الزرع' : 'Water the plants';
        final first = rtl ? 'مريم' : 'Mariam';
        final second = rtl ? 'علي' : 'Ali';
        final note = rtl ? 'الزرعتين' : 'Both pots';
        TaskJson? result;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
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
                    userId: 'a',
                    displayName: first,
                    role: 'owner',
                    isMe: true,
                  ),
                  HouseholdMember(
                    userId: 'b',
                    displayName: second,
                    role: 'member',
                    isMe: false,
                  ),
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
                home: Scaffold(
                  body: Builder(
                    builder: (context) => TextButton(
                      onPressed: () async {
                        result = await showDialog<TaskJson>(
                          context: context,
                          builder: (_) => TaskDetailsDialog(
                            task: HouseholdTask(
                              'task',
                              title,
                              1,
                              false,
                              dueOn: '2026-12-14',
                              dueTime: '19:30',
                            ),
                            household: 'home',
                          ),
                        );
                      },
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        final box = find.byType(CheckboxListTile);
        await tester.ensureVisible(box.first);
        expect(tester.widget<CheckboxListTile>(box.first).value, isFalse);
        expect(tester.widget<CheckboxListTile>(box.last).value, isFalse);
        await tester.tap(box.first);
        await tester.ensureVisible(box.last);
        await tester.tap(box.last);
        await tester.enterText(find.byType(TextField).at(2), note);
        await tester.ensureVisible(box.last);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byTooltip(l.tasksClearDueTime));
        await tester.pumpAndSettle();
        final repeat = find.byType(DropdownButtonFormField<String>).last;
        await tester.ensureVisible(repeat);
        await tester.tap(repeat);
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.tasksRepeatCustom).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.marketSave));
        await tester.pumpAndSettle();
        expect(find.text(l.tasksRepeatDaysError), findsOneWidget);
        final days = find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.labelText == l.tasksRepeatDays,
        );
        await tester.ensureVisible(days);
        await tester.enterText(days, rtl ? '١٤' : '14');
        await tester.pumpAndSettle();
        expect(find.text(l.tasksRepeatDaysError), findsNothing);
        final path = Platform.environment['TALABAT_TASK_REPEAT_RENDER_DIR'];
        if (path != null) {
          await tester.runAsync(() async {
            final render =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await render.toImage();
            final data = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File('$path/talabat-task-repeat-$language.png')
                .writeAsBytes(data.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.ensureVisible(find.byTooltip(l.tasksClearDueTime));
        await tester.tap(find.byTooltip(l.tasksClearDueTime));
        await tester.pumpAndSettle();
        expect(find.byTooltip(l.tasksClearDueTime), findsNothing);
        await tester.tap(find.text(l.marketSave));
        await tester.pumpAndSettle();
        expect(result, {
          'title': title,
          'description': '',
          'notes': note,
          'category': '',
          'priority': '',
          'assignees': ['a', 'b'],
          'due_on': '2026-12-14',
          'due_time': null,
          'repeat_rule': 'custom',
          'repeat_days': 14,
        });
        expect(tester.takeException(), isNull);
      },
    );
  }
}
