import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:talabatalbeit/features/budget/domain/finance_records.dart';
import 'package:talabatalbeit/features/budget/presentation/receipt_metadata_editor.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

void main() {
  for (final (language, title, requiredReason, save, reasonLabel) in [
    (
      'en',
      'Correct receipt details',
      'Enter a reason for the correction.',
      'Save',
      'Reason',
    ),
    ('ar', 'تصحيح بيانات الفاتورة', 'اكتب سبب التصحيح.', 'حفظ', 'السبب'),
  ]) {
    testWidgets(
      'receipt correction requires a reason at phone width in $language',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        (String, DateTime, String)? result;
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
                  onPressed: () async => result = await editReceiptMetadata(
                    context,
                    const FinanceRecord(FinanceEntity.receipt, 'r1', 4237, {
                      'store': 'Test market',
                      'purchased_on': '2026-12-13',
                      'receipt_date': '2026-12-14',
                    }),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(find.text(title), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.text(title))),
          language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
        expect(find.byType(TextField), findsNWidgets(2));
        await tester.tap(find.text(save));
        await tester.pumpAndSettle();
        expect(find.text(requiredReason), findsOneWidget);
        final field = find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.labelText == reasonLabel,
        );
        await tester.enterText(field, 'Printed receipt date');
        await tester.tap(find.text(save));
        await tester.pumpAndSettle();
        expect(result, (
          'Test market',
          DateTime(2026, 12, 14),
          'Printed receipt date',
        ));
      },
    );
  }
}
