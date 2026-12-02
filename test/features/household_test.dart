import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talabatalbeit/core/errors/app_failure.dart';
import 'package:talabatalbeit/core/settings/settings_controller.dart';
import 'package:talabatalbeit/features/household/data/household_api.dart';
import 'package:talabatalbeit/features/household/data/household_providers.dart';
import 'package:talabatalbeit/features/household/presentation/household_gate.dart';
import 'package:talabatalbeit/features/household/presentation/household_page.dart';
import 'package:talabatalbeit/l10n/app_localizations.dart';

class _FakeHouseholdApi implements HouseholdApi {
  HouseholdInfo? household;
  List<HouseholdMember> members = [];
  Object? acceptError;
  String? createdCode;
  String? acceptedCode;
  String? createdHouseholdName;

  @override
  Future<HouseholdInfo?> fetchMyHousehold() async => household;
  @override
  Future<List<HouseholdMember>> fetchMembers(String householdId) async =>
      members;
  @override
  Future<List<HouseholdInvitation>> fetchInvitations(
    String householdId,
  ) async => [];
  @override
  Future<String> createHousehold(String name) async {
    createdHouseholdName = name;
    household = HouseholdInfo(
      id: 'h1',
      name: name,
      currency: 'AED',
      timezone: 'Asia/Dubai',
      role: 'owner',
    );
    return 'h1';
  }

  @override
  Future<String> createInvitation(String householdId) async =>
      createdCode ?? 'ABCD2345';
  @override
  Future<void> revokeInvitation(
    String householdId,
    String invitationId,
  ) async {}
  @override
  Future<String> acceptInvitation(String code) async {
    acceptedCode = code;
    if (acceptError != null) throw acceptError!;
    household = const HouseholdInfo(
      id: 'h1',
      name: 'Bayt',
      currency: 'AED',
      timezone: 'Asia/Dubai',
      role: 'member',
    );
    return 'h1';
  }

  @override
  Future<void> removeMember(String householdId, String userId) async {}
  @override
  Future<void> setMemberRole(
    String householdId,
    String userId,
    String role,
  ) async {}
  @override
  Future<void> leaveHousehold() async {}
  @override
  Future<void> registerDeviceToken(String token, String platform) async {}
}

Future<Widget> _wrap(Widget child, _FakeHouseholdApi api) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      householdApiProvider.overrideWithValue(api),
      membershipProvider.overrideWith((ref) async => api.household),
    ],
    child: MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: child,
    ),
  );
}

void main() {
  testWidgets('gate shows create and join cards', (tester) async {
    await tester.pumpWidget(
      await _wrap(const Scaffold(body: HouseholdGate()), _FakeHouseholdApi()),
    );
    await tester.pumpAndSettle();
    expect(find.text('إنشاء بيت جديد'), findsOneWidget);
    expect(find.text('الانضمام لبيت'), findsOneWidget);
  });

  testWidgets('joining with a bad code shows the localized error', (
    tester,
  ) async {
    final api = _FakeHouseholdApi()
      ..acceptError = const BackendFailure('invalid_or_expired_code');
    await tester.pumpWidget(
      await _wrap(const Scaffold(body: HouseholdGate()), api),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'كود الدعوة'),
      'WRONG123',
    );
    await tester.tap(find.text('انضمام'));
    await tester.pumpAndSettle();
    expect(api.acceptedCode, 'WRONG123');
    expect(find.text('الكود غلط أو منتهي'), findsOneWidget);
  });

  testWidgets('creating a household calls the API with its name', (
    tester,
  ) async {
    final api = _FakeHouseholdApi();
    await tester.pumpWidget(
      await _wrap(const Scaffold(body: HouseholdGate()), api),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'اسم البيت'),
      'بيتنا',
    );
    await tester.tap(find.text('إنشاء'));
    await tester.pumpAndSettle();
    expect(api.createdHouseholdName, 'بيتنا');
  });

  testWidgets('household page lists members with roles', (tester) async {
    final api = _FakeHouseholdApi()
      ..household = const HouseholdInfo(
        id: 'h1',
        name: 'بيتنا',
        currency: 'AED',
        timezone: 'Asia/Dubai',
        role: 'owner',
      )
      ..members = [
        const HouseholdMember(
          userId: 'u1',
          displayName: 'عبد الرحمن',
          role: 'owner',
          isMe: true,
        ),
        const HouseholdMember(
          userId: 'u2',
          displayName: 'سارة',
          role: 'member',
          isMe: false,
        ),
      ];
    await tester.pumpWidget(await _wrap(const HouseholdPage(), api));
    await tester.pumpAndSettle();
    expect(find.text('عبد الرحمن'), findsOneWidget);
    expect(find.text('سارة'), findsOneWidget);
    expect(find.text('المالك'), findsOneWidget);
    expect(find.text('عضو'), findsOneWidget);
    expect(find.text('دعوة جديدة'), findsOneWidget);
  });
}
