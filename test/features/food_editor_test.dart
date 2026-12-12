import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/features/food/domain/food_models.dart';
import 'package:talabatalbeit/features/food/presentation/food_editor.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

void main() {
  for (final (language, direction, title, save) in [
    ('ar', TextDirection.rtl, 'أضف فكرة', 'حفظ'),
    ('en', TextDirection.ltr, 'Add an idea', 'Save'),
  ]) {
    testWidgets('phone-width food ideas in $language save with only a name', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      FoodEntry? draft;
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async =>
                    draft = await showFoodEditor(context, FoodKind.idea),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(Directionality.of(tester.element(find.text(title))), direction);
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'عدس');
      await tester.tap(find.text(save));
      await tester.pumpAndSettle();
      expect(draft?.name, 'عدس');
      expect(draft?.ingredients, isEmpty);
      expect(draft?.category, isNull);
      expect(tester.takeException(), isNull);
    });
  }
}
