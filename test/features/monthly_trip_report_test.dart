import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/market/report/monthly_trip_report.dart';

void main() {
  test('ends the December report at local midnight on New Year', () {
    expect(tripReportWindow(2026, 12, 'Asia/Dubai'), (
      DateTime.utc(2026, 11, 30, 20),
      DateTime.utc(2026, 12, 31, 20),
    ));
  });
  test('looks up each edge separately when the UTC offset changes', () {
    expect(tripReportWindow(2026, 3, 'America/New_York'), (
      DateTime.utc(2026, 3, 1, 5),
      DateTime.utc(2026, 4, 1, 4),
    ));
  });
}
