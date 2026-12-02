/// Exact money: integer minor units (fils for AED, 2 decimals). No doubles.
class Money implements Comparable<Money> {
  const Money._(this.minor, this.currency);

  /// Amount in minor units (1 AED = 100).
  final int minor;
  final String currency;

  static const _scale = 100;

  factory Money.fromMinor(int minor, {String currency = 'AED'}) =>
      Money._(minor, currency);

  /// Parses "12", "12.5", "12.50", "-3.05". Rejects more than 2 decimals,
  /// exponents and any non-decimal text (no float rounding ever happens).
  factory Money.parse(String text, {String currency = 'AED'}) {
    final m = RegExp(r'^(-)?(\d+)(?:\.(\d{1,2}))?$').firstMatch(text.trim());
    if (m == null) throw FormatException('Invalid money: $text');
    final whole = int.parse(m.group(2)!);
    final frac = int.parse((m.group(3) ?? '0').padRight(2, '0'));
    final v = whole * _scale + frac;
    return Money._(m.group(1) == null ? v : -v, currency);
  }

  /// Amount entry accepts both Arabic digit sets and the Arabic decimal mark.
  factory Money.parseLocalized(String text, {String currency = 'AED'}) {
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    const eastern = '۰۱۲۳۴۵۶۷۸۹';
    final normalized = text.trim().split('').map((char) {
      final arabicDigit = arabic.indexOf(char);
      if (arabicDigit >= 0) return '$arabicDigit';
      final easternDigit = eastern.indexOf(char);
      if (easternDigit >= 0) return '$easternDigit';
      return char == '٫' || char == ',' ? '.' : char;
    }).join();
    return Money.parse(normalized, currency: currency);
  }

  Money operator +(Money o) {
    _same(o);
    return Money._(minor + o.minor, currency);
  }

  Money operator -(Money o) {
    _same(o);
    return Money._(minor - o.minor, currency);
  }

  /// Multiplies by an integer quantity.
  Money times(int n) => Money._(minor * n, currency);

  /// Splits into [parts] with no lost fils: remainders go to the first parts.
  List<Money> allocate(int parts) {
    if (parts <= 0) throw ArgumentError.value(parts, 'parts');
    final base = minor ~/ parts;
    final rem = minor - base * parts;
    return [
      for (var i = 0; i < parts; i++)
        Money._(base + (i < rem.abs() ? rem.sign : 0), currency),
    ];
  }

  bool get isNegative => minor < 0;

  /// Plain decimal string with exactly 2 decimals, e.g. "12.50".
  String toDecimalString() {
    final abs = minor.abs();
    final s = '${abs ~/ _scale}.${(abs % _scale).toString().padLeft(2, '0')}';
    return minor < 0 ? '-$s' : s;
  }

  void _same(Money o) {
    if (o.currency != currency) {
      throw ArgumentError('Currency mismatch: $currency vs ${o.currency}');
    }
  }

  @override
  int compareTo(Money other) {
    _same(other);
    return minor.compareTo(other.minor);
  }

  @override
  bool operator ==(Object other) =>
      other is Money && other.minor == minor && other.currency == currency;

  @override
  int get hashCode => Object.hash(minor, currency);

  @override
  String toString() => '${toDecimalString()} $currency';
}
