import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/settings/digits.dart';
import '../../l10n/app_localizations.dart';

class PriceTrend extends StatelessWidget {
  const PriceTrend(this.rows, this.digits, this.currency, {super.key});
  final List<Map<String, dynamic>> rows;
  final DigitStyle digits;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final points = [
      for (final row in rows.reversed)
        (
          DateTime.parse('${row['purchased_on']}T00:00:00Z'),
          BigInt.parse(row['normalized_minor'] as String),
        ),
    ];
    if (points.length < 2) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final date = DateFormat.yMMMd(l.localeName)..useNativeDigits = false;
    final first = points.first.$1;
    final last = points.last.$1;
    final span = last.difference(first).inDays;
    String label(DateTime day) => formatDigits(date.format(day), digits);
    final rates = points.map((point) => point.$2);
    final low = rates.reduce((a, b) => a < b ? a : b);
    final high = rates.reduce((a, b) => a > b ? a : b);
    String amount(BigInt value) {
      final hundred = BigInt.from(100);
      return '${formatDigits('${value ~/ hundred}.${(value % hundred).toString().padLeft(2, '0')}', digits)} $currency';
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.priceTrendTitle, style: theme.textTheme.titleMedium),
            Text(l.priceTrendBasis),
            if (span == 0) ...[
              const SizedBox(height: 6),
              Text(l.priceTrendOneDay),
            ] else ...[
              const SizedBox(height: 10),
              Text(amount(high), style: theme.textTheme.bodySmall),
              ExcludeSemantics(
                child: CustomPaint(
                  painter: _PriceTrendPainter(
                    points,
                    Directionality.of(context) == TextDirection.rtl,
                    colors.primary,
                    colors.outlineVariant,
                  ),
                  child: const SizedBox(height: 96),
                ),
              ),
              if (low != high)
                Text(amount(low), style: theme.textTheme.bodySmall),
              const SizedBox(height: 6),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 4,
                children: [Text(label(first)), Text(label(last))],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PriceTrendPainter extends CustomPainter {
  const _PriceTrendPainter(this.points, this.rtl, this.color, this.grid);
  final List<(DateTime, BigInt)> points;
  final bool rtl;
  final Color color;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 6.0;
    final first = points.first.$1;
    final days = points.last.$1.difference(first).inDays;
    var low = points.first.$2;
    var high = low;
    for (final (_, rate) in points) {
      if (rate < low) low = rate;
      if (rate > high) high = rate;
    }
    final range = high - low;
    final width = (size.width - 2 * inset).clamp(0.0, double.infinity);
    final height = size.height - 2 * inset;
    final guide = Paint()..color = grid;
    for (final y in [inset, size.height / 2, size.height - inset]) {
      canvas.drawLine(Offset(inset, y), Offset(inset + width, y), guide);
    }
    final dot = Paint()..color = color;
    for (final (date, rate) in points) {
      final x = date.difference(first).inDays / days;
      final y = range == BigInt.zero ? 0.5 : (rate - low) / range;
      canvas.drawCircle(
        Offset(inset + width * (rtl ? 1 - x : x), inset + height * (1 - y)),
        4,
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(_PriceTrendPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.rtl != rtl ||
      oldDelegate.color != color ||
      oldDelegate.grid != grid;
}
