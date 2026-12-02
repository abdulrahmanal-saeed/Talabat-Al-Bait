import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talabatalbeit/core/errors/app_failure.dart';
import 'package:talabatalbeit/core/settings/settings_controller.dart';
import 'package:talabatalbeit/features/auth/data/auth_api.dart';
import 'package:talabatalbeit/features/auth/presentation/sign_in_page.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

class _FakeAuthApi implements AuthApi {
  Object? error;
  bool signInCalled = false;

  @override
  String? get currentUserId => null;
  @override
  String? get currentUserEmail => null;

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    signInCalled = true;
    if (error != null) throw error!;
  }

  @override
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async => true;

  @override
  Future<void> signOut() async {}
}

Future<Widget> _wrap(_FakeAuthApi api) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      authApiProvider.overrideWithValue(api),
    ],
    child: const MaterialApp(
      locale: Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: SignInPage(),
      ),
    ),
  );
}

void main() {
  testWidgets('renders email and password with the sign-in CTA', (
    tester,
  ) async {
    await tester.pumpWidget(await _wrap(_FakeAuthApi()));
    await tester.pumpAndSettle();
    expect(find.text('البريد الإلكتروني'), findsOneWidget);
    expect(find.text('كلمة السر'), findsOneWidget);
    expect(find.text('دخول'), findsOneWidget);
  });

  testWidgets('invalid credentials show a localized error', (tester) async {
    final api = _FakeAuthApi()
      ..error = const BackendFailure('invalid_credentials');
    await tester.pumpWidget(await _wrap(api));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'البريد الإلكتروني'),
      'a@b.c',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'كلمة السر'),
      'secret1',
    );
    await tester.tap(find.text('دخول'));
    await tester.pumpAndSettle();
    expect(api.signInCalled, isTrue);
    expect(find.text('البريد أو كلمة السر غلط'), findsOneWidget);
  });

  testWidgets('switching to sign-up reveals the name field', (tester) async {
    await tester.pumpWidget(await _wrap(_FakeAuthApi()));
    await tester.pumpAndSettle();
    expect(find.text('اسمك'), findsNothing);
    await tester.tap(find.text('أول مرة هنا؟ اعمل حساب جديد'));
    await tester.pumpAndSettle();
    expect(find.text('اسمك'), findsOneWidget);
    expect(find.text('إنشاء حساب'), findsOneWidget);
  });
}
