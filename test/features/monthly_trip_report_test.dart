import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/market/report/monthly_trip_report.dart';

void main() {
  test('parses exact net amount, coverage and stored names', () {
    final report = MonthlyTripAnalysis.fromJson({
      'completed': 4,
      'unnamed': 1,
      'priced': 2,
      'average_minor': '2375',
      'stores': [
        {'name': 'Corner', 'trips': 3},
      ],
    });
    expect(report.averageMinor, 2375);
    expect(report.completed, 4);
    expect(report.unnamed, 1);
    expect(report.priced, 2);
    expect(report.stores.single, (name: 'Corner', trips: 3));
  });
  test('does not turn a missing amount into a recorded zero', () {
    MonthlyTripAnalysis parse(String? average) => MonthlyTripAnalysis.fromJson({
      'completed': 1,
      'unnamed': 1,
      'priced': average == null ? 0 : 1,
      'average_minor': average,
      'stores': [],
    });
    expect(parse(null).averageMinor, isNull);
    expect(parse('0').averageMinor, 0);
  });
}
