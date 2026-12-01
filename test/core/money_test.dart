import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/core/money/money.dart';

void main() {
  test('parses and prints exactly', () {
    expect(Money.parse('12.5').minor, 1250);
    expect(Money.parse('0.05').toDecimalString(), '0.05');
    expect(Money.parse('-3.05').minor, -305);
  });
  test('rejects floats with >2 decimals and junk', () {
    expect(() => Money.parse('1.234'), throwsFormatException);
    expect(() => Money.parse('1e3'), throwsFormatException);
    expect(() => Money.parse(''), throwsFormatException);
  });
  test('0.1 + 0.2 is exactly 0.30', () {
    expect(
      (Money.parse('0.10') + Money.parse('0.20')).toDecimalString(),
      '0.30',
    );
  });
  test('allocate never loses a fils', () {
    final parts = Money.parse('10.00').allocate(3);
    expect(parts.map((m) => m.minor).toList(), [334, 333, 333]);
    expect(parts.fold<int>(0, (a, m) => a + m.minor), 1000);
    final neg = Money.parse('-10.00').allocate(3);
    expect(neg.fold<int>(0, (a, m) => a + m.minor), -1000);
  });
  test('currency mismatch throws', () {
    expect(
      () =>
          Money.parse('1', currency: 'AED') + Money.parse('1', currency: 'USD'),
      throwsArgumentError,
    );
  });
}
