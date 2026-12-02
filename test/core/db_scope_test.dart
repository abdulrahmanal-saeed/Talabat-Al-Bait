import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/core/database/scoped_database.dart';

void main() {
  test('dbScopeFor falls back to device_local without both ids', () {
    expect(dbScopeFor(), kDeviceLocalScope);
    expect(dbScopeFor(userId: 'u1'), kDeviceLocalScope);
    expect(dbScopeFor(householdId: 'h1'), kDeviceLocalScope);
  });

  test('dbScopeFor builds a per account+household scope', () {
    expect(dbScopeFor(userId: 'u1', householdId: 'h1'), 'user_u1_household_h1');
  });
}
