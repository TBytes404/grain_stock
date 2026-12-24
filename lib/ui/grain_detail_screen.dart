import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../domain/catalog.dart';
import '../domain/formatting.dart';
import '../domain/models.dart';
import 'price_chart.dart';
import 'theme.dart';
import 'trade_dialog.dart';
import 'widgets.dart';

class GrainDetailScreen extends StatefulWidget {
  final GrainStockController controller;
  final String symbol;

  const GrainDetailScreen({
    super.key,
    required this.controller,
    required this.symbol,
  });

  @override
  State<GrainDetailScreen> createState() => _GrainDetailScreenState();
}

class _GrainDetailScreenState extends State<GrainDetailScreen> {
  TradeReceipt? _receipt;

  Future<void> _openTrade(TradeSide side) async {
    final receipt = await showTradeDialog(
      context: context,
      controller: widget.controller,
      side: side,
      symbol: widget.symbol,
    );
    if (!mounted || receipt == null) return;
    setState(() => _receipt = receipt);
  }

  @override
  Widget build(BuildContext context) {
    final grain = grainBySymbol(widget.symbol);
    if (grain == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Grain')),
        body: const Center(child: Text('That grain is not available.')),
      );
    }

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        final prefs = state.preferences;
        final hide = prefs.hideBalances;
        final price = state.prices[widget.symbol] ?? grain.startingPrice;
        final change = price - grain.startingPrice;
        final changePercent = change / grain.startingPrice * 100;
        final holding = state.holdings[widget.symbol];
        final points =
            state.priceHistory[widget.symbol] ??
            [PricePoint(at: DateTime.now(), price: price)];
        final changeColor = change > 0
            ? gain
            : change < 0
            ? loss
            : muted;
        final hasHolding = holding != null && holding.units > 0;
        final receipt = _receipt;

        return Scaffold(
          appBar: AppBar(title: Text(grain.name)),
          body: Stack(
            children: [
              Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 760),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                            child: Column(
                              crossAxisAlignment: .stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: .start,
                                  children: [
                                    GrainAvatar(grain: grain, size: 42),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: .start,
                                        children: [
                                          Text(
                                            '${grain.name} · ${grain.symbol}',
                                            style: const TextStyle(
                                              color: muted,
                                              fontSize: 12,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: .centerLeft,
                                            child: Text(
                                              gcText(hide, price),
                                              key: const ValueKey(
                                                'detail-price',
                                              ),
                                              style: const TextStyle(
                                                color: ink,
                                                fontSize: 38,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: -0.8,
                                                height: 1.1,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: .end,
                                      children: [
                                        Text(
                                          formatPercent(changePercent),
                                          style: TextStyle(
                                            color: changeColor,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          hide
                                              ? '••••'
                                              : formatSignedGc(change),
                                          style: TextStyle(
                                            color: changeColor,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          hide
                                              ? 'Start •••• coins'
                                              : 'Start ${formatCoinAmount(grain.startingPrice)}',
                                          style: const TextStyle(
                                            color: muted,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Session price',
                                        style: TextStyle(
                                          color: ink,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${points.length} recorded '
                                      '${points.length == 1 ? 'point' : 'points'}',
                                      style: const TextStyle(
                                        color: muted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.fromLTRB(
                                    8,
                                    12,
                                    8,
                                    8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: surface,
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: SessionPriceChart(
                                    points: points,
                                    lineColor: amber,
                                  ),
                                ),
                                if (prefs.showHelperText) ...[
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Candles compare recorded demo price ticks; no volume data is simulated.',
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 14),
                                const Text(
                                  'Your holding',
                                  style: TextStyle(
                                    color: ink,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                if (!hasHolding)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Text(
                                      'You do not own any ${grain.name} yet.',
                                      style: const TextStyle(
                                        color: muted,
                                        fontSize: 13,
                                      ),
                                    ),
                                  )
                                else if (receipt == null) ...[
                                  _DetailRow(
                                    label: 'Units',
                                    value: '${holding.units}',
                                  ),
                                  _DetailRow(
                                    label: 'Average buy price',
                                    value: gcText(
                                      hide,
                                      holding.averageBuyPrice,
                                    ),
                                  ),
                                  _DetailRow(
                                    label: 'Market value',
                                    value: gcText(
                                      hide,
                                      holding.marketValue(price),
                                    ),
                                  ),
                                  _DetailRow(
                                    label: 'Cost basis',
                                    value: gcText(hide, holding.costBasis),
                                  ),
                                  _DetailRow(
                                    label: 'Unrealized P/L',
                                    value: signedGcText(
                                      hide,
                                      holding.unrealizedPl(price),
                                    ),
                                    valueColor: pnlColor(
                                      context,
                                      holding.unrealizedPl(price),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      color: background,
                      border: Border(top: BorderSide(color: hairline)),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 760),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: FilledButton(
                                    key: const ValueKey('buy-button'),
                                    onPressed: () => _openTrade(TradeSide.buy),
                                    child: const Text('Buy'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton(
                                    key: const ValueKey('sell-button'),
                                    onPressed: hasHolding
                                        ? () => _openTrade(TradeSide.sell)
                                        : null,
                                    child: const Text('Sell'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (receipt != null)
                Positioned.fill(
                  child: _SuccessOverlay(
                    receipt: receipt,
                    controller: widget.controller,
                    onDone: () => setState(() => _receipt = null),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SuccessOverlay extends StatelessWidget {
  final TradeReceipt receipt;
  final GrainStockController controller;
  final VoidCallback onDone;

  const _SuccessOverlay({
    required this.receipt,
    required this.controller,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final prefs = state.preferences;
    final hide = prefs.hideBalances;
    final grain = grainBySymbol(receipt.symbol);
    final name = grain?.name ?? receipt.symbol;
    final isBuy = receipt.side == TradeSide.buy;
    final verb = isBuy ? 'Bought' : 'Sold';
    final unit = receipt.quantity == 1 ? 'unit' : 'units';
    final amountText = hide ? '•••• coins' : formatCoinAmount(receipt.total);
    final message =
        '$verb ${receipt.quantity} $unit of $name for '
        '$amountText (simulated).';
    final holding = state.holdings[receipt.symbol];

    return ColoredBox(
      key: const ValueKey('success-screen'),
      color: background,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                Center(
                  child: SizedBox(
                    key: const ValueKey('success-check'),
                    width: 190,
                    height: 190,
                    child: CustomPaint(painter: _SuccessRingsPainter()),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  isBuy ? 'Purchase complete' : 'Sale complete',
                  textAlign: .center,
                  style: const TextStyle(
                    color: ink,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: .center,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      _SuccessRow(
                        label: 'Quantity',
                        value: '${receipt.quantity}',
                      ),
                      const Divider(height: 1),
                      _SuccessRow(
                        label: 'Price',
                        value: gcText(hide, receipt.unitPrice),
                      ),
                      const Divider(height: 1),
                      _SuccessRow(
                        label: 'Total',
                        value: gcText(hide, receipt.total),
                      ),
                      if (isBuy && holding != null) ...[
                        const Divider(height: 1),
                        _SuccessRow(
                          label: 'Average buy price',
                          value: gcText(hide, holding.averageBuyPrice),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton(
                  key: const ValueKey('success-done-button'),
                  onPressed: onDone,
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SuccessRow extends StatelessWidget {
  final String label;
  final String value;

  const _SuccessRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: muted, fontSize: 13),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: ink,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SuccessRingsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    for (final radius in [90.0, 70.0, 50.0]) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = amber.withValues(alpha: radius == 50 ? 0.16 : 0.07)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
    canvas.drawCircle(center, 32, Paint()..color = amber);
    final check = Paint()
      ..color = background
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(center.dx - 12, center.dy)
      ..lineTo(center.dx - 3, center.dy + 9)
      ..lineTo(center.dx + 13, center.dy - 9);
    canvas.drawPath(path, check);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: hairline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: muted, fontSize: 13),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? ink,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
