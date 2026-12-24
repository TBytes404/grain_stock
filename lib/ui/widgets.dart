import 'dart:math' as math;

import 'package:candlesticks/candlesticks.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/catalog.dart';
import '../domain/formatting.dart';
import '../domain/models.dart';
import 'price_chart.dart';
import 'theme.dart';

String gcText(bool hideBalances, num value) =>
    hideBalances ? '•••• coins' : formatCoinAmount(value);

String signedGcText(bool hideBalances, num value) =>
    hideBalances ? '•••• coins' : formatSignedGc(value);

Color pnlColor(BuildContext context, num value) {
  if (value > 0) return gain;
  if (value < 0) return loss;
  return muted;
}

class MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final Color? valueColor;

  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(label, style: const TextStyle(color: muted, fontSize: 12)),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? ink,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(subtitle!, style: const TextStyle(color: muted, fontSize: 11)),
          ],
        ],
      ),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(icon, size: 34, color: muted),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: ink,
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
            textAlign: .center,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: const TextStyle(color: muted, fontSize: 13, height: 1.4),
            textAlign: .center,
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

/// A flat section header used across the dark trading screens.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: ink,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: ink,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(48, 48),
              ),
              child: Text(action!, style: const TextStyle(fontSize: 13)),
            ),
        ],
      ),
    );
  }
}

class GrainAvatar extends StatelessWidget {
  final Grain grain;
  final double size;

  const GrainAvatar({super.key, required this.grain, this.size = 42});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${grain.name} icon',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _GrainIconPainter(grain.symbol)),
      ),
    );
  }
}

class _GrainIconPainter extends CustomPainter {
  final String symbol;

  _GrainIconPainter(this.symbol);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    canvas.drawCircle(center, radius, Paint()..color = surfaceRaised);
    canvas.drawCircle(
      center,
      radius - 0.5,
      Paint()
        ..color = hairline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final s = size.width / 44;
    final stroke = Paint()
      ..color = const Color(0xFFE7DFD0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = const Color(0xFFE7DFD0);

    switch (symbol) {
      case 'RICE':
        canvas.drawLine(Offset(15 * s, 32 * s), Offset(22 * s, 13 * s), stroke);
        for (final o in [
          Offset(15 * s, 24 * s),
          Offset(21 * s, 20 * s),
          Offset(18 * s, 16 * s),
        ]) {
          canvas.save();
          canvas.translate(o.dx, o.dy);
          canvas.rotate(-0.7);
          canvas.drawOval(
            Rect.fromCenter(center: Offset.zero, width: 7 * s, height: 3.5 * s),
            stroke,
          );
          canvas.restore();
        }
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(27 * s, 27 * s),
            width: 7 * s,
            height: 3.5 * s,
          ),
          stroke,
        );
      case 'WHEAT':
        canvas.drawLine(Offset(22 * s, 33 * s), Offset(22 * s, 12 * s), stroke);
        for (var i = 0; i < 3; i++) {
          final y = (16 + i * 5) * s;
          for (final dir in [-1.0, 1.0]) {
            canvas.drawOval(
              Rect.fromCenter(
                center: Offset((22 + dir * 3.4) * s, y),
                width: 4.6 * s,
                height: 6.8 * s,
              ),
              stroke,
            );
          }
        }
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(22 * s, 11 * s),
            width: 4.4 * s,
            height: 6.5 * s,
          ),
          stroke,
        );
      case 'MAIZE':
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(22 * s, 21 * s),
            width: 12 * s,
            height: 23 * s,
          ),
          stroke,
        );
        for (final dx in [-2.6, 0.0, 2.6]) {
          for (final dy in [-6.0, -1.0, 4.0]) {
            canvas.drawCircle(
              Offset((22 + dx) * s, (21 + dy) * s),
              1.05 * s,
              fill,
            );
          }
        }
        final leaf = Path()
          ..moveTo(22 * s, 30 * s)
          ..quadraticBezierTo(12 * s, 29 * s, 10 * s, 35 * s)
          ..quadraticBezierTo(17 * s, 35 * s, 22 * s, 30 * s);
        canvas.drawPath(leaf, stroke);
      case 'BARLEY':
        canvas.drawLine(Offset(22 * s, 34 * s), Offset(22 * s, 14 * s), stroke);
        for (var i = 0; i < 4; i++) {
          final y = (16 + i * 4) * s;
          canvas.drawLine(
            Offset(22 * s, y),
            Offset((22 - 8) * s, (y - 5) * s),
            stroke,
          );
          canvas.drawLine(
            Offset(22 * s, y),
            Offset((22 + 8) * s, (y - 5) * s),
            stroke,
          );
        }
        canvas.drawCircle(Offset(22 * s, 12 * s), 1.8 * s, fill);
      case 'SOYA':
        final pod = Path()
          ..moveTo(13 * s, 29 * s)
          ..quadraticBezierTo(18 * s, 11 * s, 32 * s, 15 * s)
          ..quadraticBezierTo(30 * s, 31 * s, 13 * s, 29 * s)
          ..close();
        canvas.drawPath(pod, stroke);
        for (final c in [
          Offset(19 * s, 24 * s),
          Offset(23 * s, 21 * s),
          Offset(27 * s, 19 * s),
        ]) {
          canvas.drawCircle(c, 2.1 * s, fill);
        }
      default:
        // MILLET: a small cluster of round seeds on a curved stem.
        final stem = Path()
          ..moveTo(20 * s, 34 * s)
          ..quadraticBezierTo(24 * s, 26 * s, 26 * s, 16 * s);
        canvas.drawPath(stem, stroke);
        for (final c in [
          Offset(16 * s, 17 * s),
          Offset(21 * s, 14 * s),
          Offset(26 * s, 13 * s),
          Offset(18 * s, 21 * s),
          Offset(24 * s, 20 * s),
          Offset(29 * s, 19 * s),
          Offset(22 * s, 25 * s),
        ]) {
          canvas.drawCircle(c, 2.3 * s, stroke);
        }
    }
  }

  @override
  bool shouldRepaint(covariant _GrainIconPainter oldDelegate) =>
      oldDelegate.symbol != symbol;
}

/// Compact candlesticks for a grain's recorded session prices.
class SessionSparkline extends StatelessWidget {
  final List<PricePoint> points;
  final double width;
  final double height;

  const SessionSparkline({
    super.key,
    required this.points,
    this.width = 58,
    this.height = 28,
  });

  @override
  Widget build(BuildContext context) {
    final candles = candlesFromPricePoints(
      points,
      maxCandles: 10,
    ).reversed.toList(growable: false);
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _SparklinePainter(candles)),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<Candle> candles;

  _SparklinePainter(this.candles);

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty || size.isEmpty) return;
    var minPrice = candles.first.low;
    var maxPrice = candles.first.high;
    for (final candle in candles.skip(1)) {
      minPrice = math.min(minPrice, candle.low);
      maxPrice = math.max(maxPrice, candle.high);
    }
    final range = math.max(1, maxPrice - minPrice);
    const pad = 2.0;
    final plotWidth = size.width - pad * 2;
    final plotHeight = size.height - pad * 2;
    final slotWidth = plotWidth / candles.length;
    final bodyWidth = math.min(3.2, slotWidth * 0.7);

    double yAt(double price) =>
        pad + plotHeight * (1 - (price - minPrice) / range);

    for (var i = 0; i < candles.length; i++) {
      final candle = candles[i];
      final x = pad + slotWidth * (i + 0.5);
      final color = candle.isBull ? gain : loss;
      final paint = Paint()
        ..color = color
        ..strokeWidth = 1;
      final highY = yAt(candle.high);
      final lowY = yAt(candle.low);
      final openY = yAt(candle.open);
      final closeY = yAt(candle.close);

      canvas.drawLine(Offset(x, highY), Offset(x, lowY), paint);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(x, (openY + closeY) / 2),
          width: bodyWidth,
          height: math.max(1.4, (openY - closeY).abs()),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.candles != candles;
}

class HistoryRow extends StatelessWidget {
  final HistoryEntry entry;
  final bool hideBalances;
  final bool showHelperText;

  const HistoryRow({
    super.key,
    required this.entry,
    required this.hideBalances,
    required this.showHelperText,
  });

  @override
  Widget build(BuildContext context) {
    final (icon, title, detail, trailing, trailingColor) = switch (entry.type) {
      HistoryType.deposit => (
        Icons.add_circle_outline,
        'Simulated deposit',
        formatTimestamp(entry.at),
        hideBalances ? '•••• coins' : '+${formatCoinAmount(entry.amount)}',
        gain,
      ),
      HistoryType.buy => (
        Icons.south_west,
        'Bought ${entry.quantity} ${entry.symbol}',
        '${formatTimestamp(entry.at)} · ${gcText(hideBalances, entry.unitPrice ?? 0)} each · '
            'Total ${gcText(hideBalances, entry.amount)}',
        hideBalances ? '•••• coins' : '-${formatCoinAmount(entry.amount)}',
        loss,
      ),
      HistoryType.sell => (
        Icons.north_east,
        'Sold ${entry.quantity} ${entry.symbol}',
        '${formatTimestamp(entry.at)} · ${gcText(hideBalances, entry.unitPrice ?? 0)} each',
        hideBalances ? '•••• coins' : '+${formatCoinAmount(entry.amount)}',
        gain,
      ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: surfaceRaised,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 17, color: trailingColor),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (showHelperText) ...[
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 11,
                      height: 1.35,
                    ),
                  ),
                  if (entry.type == HistoryType.sell) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Realized ${signedGcText(hideBalances, entry.realizedPl ?? 0)}',
                      style: TextStyle(
                        color: pnlColor(context, entry.realizedPl ?? 0),
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            trailing,
            style: TextStyle(
              color: trailingColor,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
