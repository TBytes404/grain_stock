import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../domain/formatting.dart';
import '../domain/input_validation.dart';
import '../domain/result.dart';
import 'theme.dart';
import 'widgets.dart';

class WalletScreen extends StatefulWidget {
  final GrainStockController controller;
  final VoidCallback onOpenSettings;

  const WalletScreen({
    super.key,
    required this.controller,
    required this.onOpenSettings,
  });

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final TextEditingController _amount = TextEditingController();
  String? _error;
  String? _success;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = parseDepositInput(_amount.text);
    switch (parsed) {
      case Err(:final message):
        setState(() {
          _error = message;
          _success = null;
        });
      case Ok(:final value):
        final result = widget.controller.deposit(_amount.text);
        switch (result) {
          case Ok():
            _amount.clear();
            setState(() {
              _error = null;
              _success = 'Added ${formatCoinAmount(value)} (simulated).';
            });
          case Err(:final message):
            setState(() {
              _error = message;
              _success = null;
            });
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state;
    final prefs = state.preferences;
    final hide = prefs.hideBalances;
    final parsed = _amount.text.trim().isEmpty
        ? null
        : parseDepositInput(_amount.text);

    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Padding(
            padding: pagePadding,
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Wallet',
                        style: TextStyle(
                          color: ink,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: widget.onOpenSettings,
                      style: TextButton.styleFrom(
                        foregroundColor: muted,
                        minimumSize: const Size(48, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text(
                        'Reset',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      const Text(
                        'Wallet balance',
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: .centerLeft,
                        child: Text(
                          gcText(hide, state.wallet),
                          key: const ValueKey('wallet-balance'),
                          style: const TextStyle(
                            color: ink,
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.8,
                            height: 1.1,
                          ),
                        ),
                      ),
                      if (prefs.showHelperText) ...[
                        const SizedBox(height: 4),
                        const Text(
                          '₹1 of simulated deposit = 1 coin.',
                          style: TextStyle(color: muted, fontSize: 11),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Add demo coins',
                  style: TextStyle(
                    color: ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (prefs.showHelperText) ...[
                  const SizedBox(height: 4),
                  const Text(
                    'Enter an amount in rupees. The coin preview updates as you type. '
                    'No payment is made.',
                    style: TextStyle(color: muted, fontSize: 12, height: 1.4),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  key: const ValueKey('deposit-input'),
                  controller: _amount,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  style: const TextStyle(color: ink, fontSize: 15),
                  decoration: const InputDecoration(
                    labelText: 'Amount in rupees (₹)',
                    prefixText: '₹ ',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) {
                    setState(() {
                      _error = null;
                      _success = null;
                    });
                  },
                  onSubmitted: (_) => _submit(),
                ),
                if (prefs.showHelperText) ...[
                  const SizedBox(height: 5),
                  const Text(
                    'Maximum 100,000 coins per transaction.',
                    style: TextStyle(color: muted, fontSize: 11),
                  ),
                ],
                if (parsed is Ok<int>) ...[
                  const SizedBox(height: 10),
                  Container(
                    key: const ValueKey('deposit-preview'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: surfaceRaised,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.swap_horiz, size: 18, color: muted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Preview: ${formatRupees(parsed.value)} → '
                            '${hide ? '•••• coins' : formatCoinAmount(parsed.value)}',
                            style: const TextStyle(
                              color: ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    key: const ValueKey('deposit-error'),
                    style: const TextStyle(
                      color: loss,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (_success != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _success!,
                    key: const ValueKey('deposit-success'),
                    style: const TextStyle(
                      color: gain,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton(
                  key: const ValueKey('deposit-submit'),
                  onPressed: _submit,
                  child: const Text('Add coins'),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    const Text(
                      'History',
                      style: TextStyle(
                        color: ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Newest first',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (state.history.isEmpty)
                  const EmptyStateCard(
                    icon: Icons.receipt_long_outlined,
                    title: 'No history yet',
                    message:
                        'Add demo coins or buy grain from the Market. '
                        'Your deposits, buys and sells will appear here, newest first.',
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < state.history.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          HistoryRow(
                            entry: state.history.reversed.elementAt(i),
                            hideBalances: hide,
                            showHelperText: prefs.showHelperText,
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
