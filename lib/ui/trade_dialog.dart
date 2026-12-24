import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../domain/catalog.dart';
import '../domain/formatting.dart';
import '../domain/input_validation.dart';
import '../domain/models.dart';
import '../domain/result.dart';
import 'theme.dart';
import 'widgets.dart';

class TradeReceipt {
  final TradeSide side;
  final String symbol;
  final int quantity;
  final int unitPrice;
  final int total;

  const TradeReceipt({
    required this.side,
    required this.symbol,
    required this.quantity,
    required this.unitPrice,
    required this.total,
  });
}

Future<TradeReceipt?> showTradeDialog({
  required BuildContext context,
  required GrainStockController controller,
  required TradeSide side,
  required String symbol,
}) {
  return showDialog<TradeReceipt>(
    context: context,
    builder: (_) =>
        TradeDialog(controller: controller, side: side, symbol: symbol),
  );
}

class TradeDialog extends StatefulWidget {
  final GrainStockController controller;
  final TradeSide side;
  final String symbol;

  const TradeDialog({
    super.key,
    required this.controller,
    required this.side,
    required this.symbol,
  });

  @override
  State<TradeDialog> createState() => _TradeDialogState();
}

class _TradeDialogState extends State<TradeDialog> {
  final TextEditingController _quantity = TextEditingController();
  Timer? _countdown;
  TradeQuote? _quote;
  String? _error;
  String? _expiryNotice;

  bool get _isBuy => widget.side == TradeSide.buy;

  @override
  void dispose() {
    _countdown?.cancel();
    _quantity.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _countdown?.cancel();
    _countdown = Timer.periodic(
      const Duration(milliseconds: 200),
      (_) => _checkExpiry(),
    );
  }

  void _stopCountdown() {
    _countdown?.cancel();
    _countdown = null;
  }

  void _checkExpiry() {
    final quote = _quote;
    if (quote == null) return;
    if (quote.isExpiredAt(widget.controller.now())) {
      final newPrice =
          widget.controller.state.prices[widget.symbol] ??
          grainBySymbol(widget.symbol)?.startingPrice ??
          0;
      _stopCountdown();
      if (!mounted) return;
      setState(() {
        _quote = null;
        _error = null;
        _expiryNotice =
            'Quote expired. New price: ${formatCoinAmount(newPrice)}. '
            'Review the order and confirm again.';
      });
    } else if (mounted) {
      setState(() {});
    }
  }

  void _review() {
    final parsed = parseQuantityInput(_quantity.text);
    switch (parsed) {
      case Err(:final message):
        setState(() {
          _error = message;
          _expiryNotice = null;
        });
      case Ok(:final value):
        final result = _isBuy
            ? widget.controller.createBuyQuote(widget.symbol, value)
            : widget.controller.createSellQuote(widget.symbol, value);
        switch (result) {
          case Err(:final message):
            setState(() {
              _error = message;
              _expiryNotice = null;
            });
          case Ok(:final value):
            setState(() {
              _quote = value;
              _error = null;
              _expiryNotice = null;
            });
            _startCountdown();
        }
    }
  }

  void _editQuantity() {
    _stopCountdown();
    setState(() {
      _quote = null;
      _error = null;
      _expiryNotice = null;
    });
  }

  void _confirm() {
    final quote = _quote;
    if (quote == null) return;
    final result = _isBuy
        ? widget.controller.confirmBuy(quote)
        : widget.controller.confirmSell(quote);
    switch (result) {
      case Ok():
        _stopCountdown();
        Navigator.of(context).pop(
          TradeReceipt(
            side: widget.side,
            symbol: quote.symbol,
            quantity: quote.quantity,
            unitPrice: quote.unitPrice,
            total: quote.total,
          ),
        );
      case Err(:final message):
        _stopCountdown();
        setState(() {
          _quote = null;
          _error = message;
          _expiryNotice = null;
        });
    }
  }

  void _appendDigit(String value) {
    _quantity.text = '${_quantity.text}$value';
    _quantity.selection = TextSelection.collapsed(
      offset: _quantity.text.length,
    );
    setState(() {
      _error = null;
      _expiryNotice = null;
    });
  }

  void _backspace() {
    final text = _quantity.text;
    if (text.isEmpty) return;
    _quantity.text = text.substring(0, text.length - 1);
    _quantity.selection = TextSelection.collapsed(
      offset: _quantity.text.length,
    );
    setState(() {
      _error = null;
      _expiryNotice = null;
    });
  }

  void _clear() {
    _quantity.clear();
    setState(() {
      _error = null;
      _expiryNotice = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final grain = grainBySymbol(widget.symbol);
    final grainName = grain?.name ?? widget.symbol;

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        final prefs = state.preferences;
        final price = state.prices[widget.symbol] ?? grain?.startingPrice ?? 0;
        final parsedQty = parseQuantityInput(_quantity.text);
        final holding = state.holdings[widget.symbol];
        final owned = holding?.units ?? 0;
        final quote = _quote;

        return Dialog(
          insetPadding: const EdgeInsets.all(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          quote == null
                              ? '${_isBuy ? 'Buy' : 'Sell'} $grainName'
                              : 'Review ${_isBuy ? 'purchase' : 'sale'}',
                          style: const TextStyle(
                            color: ink,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, color: muted),
                        tooltip: 'Close',
                      ),
                    ],
                  ),
                  if (quote == null)
                    ..._buildEntry(
                      state: state,
                      prefs: prefs,
                      price: price,
                      parsedQty: parsedQty,
                      owned: owned,
                    )
                  else
                    ..._buildReview(state: state, quote: quote, owned: owned),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildEntry({
    required AppState state,
    required AppPreferences prefs,
    required int price,
    required Outcome<int> parsedQty,
    required int owned,
  }) {
    final quantity = switch (parsedQty) {
      Ok(:final value) => value,
      Err() => null,
    };
    final total = quantity == null ? null : quantity * price;

    return [
      Row(
        children: [
          const Expanded(
            child: Text(
              'Current price',
              style: TextStyle(color: muted, fontSize: 12),
            ),
          ),
          Text(
            gcText(prefs.hideBalances, price),
            style: const TextStyle(
              color: ink,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      if (prefs.showHelperText) ...[
        const SizedBox(height: 2),
        Text(
          _isBuy
              ? 'Whole units only. Price is held for 10 seconds when you review.'
              : 'Whole units only. You own $owned ${owned == 1 ? 'unit' : 'units'}.',
          style: const TextStyle(color: muted, fontSize: 11, height: 1.35),
        ),
      ],
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: hairline),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('trade-quantity-input'),
                controller: _quantity,
                keyboardType: TextInputType.number,
                textAlign: .center,
                textInputAction: TextInputAction.done,
                style: const TextStyle(
                  color: ink,
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
                decoration: const InputDecoration(
                  hintText: '0',
                  hintStyle: TextStyle(
                    color: muted,
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                  ),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 6),
                ),
                onChanged: (_) {
                  setState(() {
                    _error = null;
                    _expiryNotice = null;
                  });
                },
                onSubmitted: (_) => _review(),
              ),
            ),
            const Text('units', style: TextStyle(color: muted, fontSize: 12)),
          ],
        ),
      ),
      const SizedBox(height: 8),
      _Keypad(onDigit: _appendDigit, onBackspace: _backspace, onClear: _clear),
      const SizedBox(height: 10),
      if (total != null && quantity != null) ...[
        _InfoRow(
          label: _isBuy ? 'Total cost' : 'Estimated proceeds',
          value: gcText(prefs.hideBalances, total),
          emphasize: true,
        ),
        const SizedBox(height: 5),
        if (_isBuy) ...[
          _InfoRow(
            label: 'Available balance',
            value: gcText(prefs.hideBalances, state.wallet),
          ),
          const SizedBox(height: 4),
          _InfoRow(
            label: 'Balance after purchase',
            value: gcText(prefs.hideBalances, state.wallet - total),
            valueColor: state.wallet < total ? loss : null,
          ),
        ] else ...[
          _InfoRow(label: 'Units owned', value: '$owned'),
          const SizedBox(height: 4),
          _InfoRow(
            label: 'Units after sale',
            value: '${owned - quantity}',
            valueColor: quantity > owned ? loss : null,
          ),
        ],
      ] else if (_isBuy) ...[
        _InfoRow(
          label: 'Available balance',
          value: gcText(prefs.hideBalances, state.wallet),
        ),
      ] else ...[
        _InfoRow(label: 'Units owned', value: '$owned'),
      ],
      if (_expiryNotice != null) ...[
        const SizedBox(height: 10),
        _MessageBox(
          key: const ValueKey('trade-expiry-notice'),
          message: _expiryNotice!,
          icon: Icons.timer_off_outlined,
          color: surfaceRaised,
          textColor: ink,
        ),
      ],
      if (_error != null) ...[
        const SizedBox(height: 10),
        _MessageBox(
          key: const ValueKey('trade-error'),
          message: _error!,
          icon: Icons.error_outline,
          color: const Color(0xFF3A2224),
          textColor: const Color(0xFFFFC9CB),
        ),
      ],
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: FilledButton(
              key: const ValueKey('trade-review-button'),
              onPressed: _review,
              child: Text(_isBuy ? 'Review purchase' : 'Review sale'),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _buildReview({
    required AppState state,
    required TradeQuote quote,
    required int owned,
  }) {
    final prefs = state.preferences;
    final remaining = quote.remainingAt(widget.controller.now());
    final seconds = remaining.inMilliseconds <= 0
        ? 0
        : (remaining.inMilliseconds / 1000).ceil();
    final balanceAfter = _isBuy
        ? state.wallet - quote.total
        : state.wallet + quote.total;

    return [
      Container(
        key: const ValueKey('trade-hold-timer'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: surfaceRaised,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.lock_clock_outlined, size: 17, color: amber),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Price held for this order · ${seconds}s left',
                style: const TextStyle(
                  color: ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Container(
        height: 3,
        decoration: BoxDecoration(
          color: surfaceRaised,
          borderRadius: BorderRadius.circular(999),
        ),
        child: FractionallySizedBox(
          alignment: .centerLeft,
          widthFactor: (seconds / 10).clamp(0.0, 1.0),
          child: Container(
            decoration: BoxDecoration(
              color: amber,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
      _InfoRow(
        label: 'Held price',
        value: gcText(prefs.hideBalances, quote.unitPrice),
      ),
      const SizedBox(height: 8),
      _InfoRow(label: 'Quantity', value: '${quote.quantity}'),
      const SizedBox(height: 8),
      _InfoRow(
        label: _isBuy ? 'Total cost' : 'Estimated proceeds',
        value: gcText(prefs.hideBalances, quote.total),
        emphasize: true,
      ),
      const SizedBox(height: 8),
      _InfoRow(
        label: 'Balance afterwards',
        value: gcText(prefs.hideBalances, balanceAfter),
      ),
      if (!_isBuy) ...[
        const SizedBox(height: 8),
        _InfoRow(label: 'Units owned now', value: '$owned'),
      ],
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _editQuantity,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                textStyle: const TextStyle(fontSize: 13),
              ),
              child: const Text('Edit quantity'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: FilledButton(
              key: const ValueKey('trade-confirm-button'),
              onPressed: _confirm,
              child: Text(_isBuy ? 'Confirm purchase' : 'Confirm sale'),
            ),
          ),
        ],
      ),
    ];
  }
}

class _Keypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;

  const _Keypad({
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    Widget digit(String value) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: _KeyButton(
          key: ValueKey('keypad-$value'),
          onTap: () => onDigit(value),
          child: Text(
            value,
            style: const TextStyle(
              color: ink,
              fontSize: 21,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );

    Widget action(
      Key key,
      IconData icon,
      VoidCallback onTap,
      String semantic,
    ) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: _KeyButton(
          key: key,
          onTap: onTap,
          semanticLabel: semantic,
          child: Icon(icon, color: muted, size: 20),
        ),
      ),
    );

    return Column(
      children: [
        Row(children: [digit('1'), digit('2'), digit('3')]),
        const SizedBox(height: 5),
        Row(children: [digit('4'), digit('5'), digit('6')]),
        const SizedBox(height: 5),
        Row(children: [digit('7'), digit('8'), digit('9')]),
        const SizedBox(height: 5),
        Row(
          children: [
            action(
              const ValueKey('keypad-clear'),
              Icons.close,
              onClear,
              'Clear quantity',
            ),
            digit('0'),
            action(
              const ValueKey('keypad-backspace'),
              Icons.backspace_outlined,
              onBackspace,
              'Backspace',
            ),
          ],
        ),
      ],
    );
  }
}

class _KeyButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  final String? semanticLabel;

  const _KeyButton({
    super.key,
    required this.onTap,
    required this.child,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 46,
            width: double.infinity,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasize;
  final Color? valueColor;

  const _InfoRow({
    required this.label,
    required this.value,
    this.emphasize = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: .start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: muted, fontSize: 12),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? ink,
            fontSize: emphasize ? 17 : 13,
            fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _MessageBox extends StatelessWidget {
  final String message;
  final IconData icon;
  final Color color;
  final Color textColor;

  const _MessageBox({
    super.key,
    required this.message,
    required this.icon,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Icon(icon, size: 17, color: textColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: textColor, fontSize: 12, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
