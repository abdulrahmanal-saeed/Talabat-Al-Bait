import 'package:flutter_test/flutter_test.dart';
import 'package:talabatalbeit/features/prices/price_summary.dart';

Map<String, dynamic> line(String rate, [String? shop]) => {
  'normalized_minor': rate,
  'store': shop,
};

void main() {
  test('empty history has no comparison', () {
    expect(PriceSummary.fromRows([]), isNull);
  });

  test('compares latest, range and mean in displayed minor units', () {
    final result = PriceSummary.fromRows([
      line('625', 'Latest shop'),
      line('501', 'Lowest shop'),
      line('750', 'Other shop'),
      line('501', 'Lowest shop'),
    ])!;
    expect(result.count, 4);
    expect(result.latest, BigInt.from(625));
    expect(result.low, BigInt.from(501));
    expect(result.high, BigInt.from(750));
    expect(result.average, BigInt.from(594));
    expect(result.lowStore, 'Lowest shop');
  });

  test('does not award a cheapest store on ties or unknown names', () {
    expect(
      PriceSummary.fromRows([line('0', 'A'), line('0', 'B')])!.lowStore,
      isNull,
    );
    expect(
      PriceSummary.fromRows([line('0'), line('0', 'A')])!.lowStore,
      isNull,
    );
    expect(PriceSummary.fromRows([line('0', ' ')])!.lowStore, isNull);
  });

  test('the mean rounds a half cent up without overflow', () {
    final result = PriceSummary.fromRows([
      line('99999999999999999999999999'),
      line('99999999999999999999999998'),
    ])!;
    expect(result.average.toString(), '99999999999999999999999999');
  });
}
