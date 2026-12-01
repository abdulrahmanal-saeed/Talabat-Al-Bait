import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/core/logging/app_logger.dart';
import 'package:talabatalbeit/core/settings/digits.dart';

void main() {
  test('logger redacts emails, JWTs and token values', () {
    final lines = <String>[];
    final log = AppLogger(sink: lines.add);
    log.info('user a@b.com token=abc123secret');
    // Built at runtime so no JWT-looking literal exists in the repo.
    final fakeJwt = [
      'eyJhbGciOiJIUzI1NiJ9',
      'eyJzdWIiOiIxMjM0NTY3ODkwIn0',
      'abcdefghijk',
    ].join('.');
    log.info('jwt $fakeJwt');
    expect(lines.join(' '), isNot(contains('a@b.com')));
    expect(lines.join(' '), isNot(contains('abc123secret')));
    expect(lines.join(' '), isNot(contains('eyJhbGci')));
  });
  test('digit styles', () {
    expect(formatDigits('12.50', DigitStyle.western), '12.50');
    expect(formatDigits('12.50', DigitStyle.arabicIndic), '١٢٫٥٠');
  });
}
