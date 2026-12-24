import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import '../domain/result.dart';
import 'theme.dart';

class SettingsScreen extends StatelessWidget {
  final GrainStockController controller;

  const SettingsScreen({super.key, required this.controller});

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset Grain Stock?'),
        content: const Text(
          'Wallet, holdings, history, prices, charts and your display switches '
          'will return to the starting state. This cannot be undone.',
          style: TextStyle(color: muted, fontSize: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: loss,
              foregroundColor: ink,
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final result = controller.reset();
    if (!context.mounted) return;
    switch (result) {
      case Ok():
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Demo reset to the starting state.')),
        );
      case Err(:final message):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final prefs = state.preferences;

    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: pagePadding,
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                const Text(
                  'Settings',
                  style: TextStyle(
                    color: ink,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Saved on this device.',
                  style: TextStyle(color: muted, fontSize: 12),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Display',
                  style: TextStyle(
                    color: ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Material(
                  color: surface,
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      _SettingSwitch(
                        key: const ValueKey('setting-hide-balances'),
                        title: 'Hide balances',
                        subtitle: 'Show •••• instead of coin amounts',
                        value: prefs.hideBalances,
                        onChanged: (value) => controller.updatePreferences(
                          (current) => current.copyWith(hideBalances: value),
                        ),
                      ),
                      const Divider(height: 1),
                      _SettingSwitch(
                        key: const ValueKey('setting-sparklines'),
                        title: 'Sparklines',
                        subtitle: 'Show mini session charts in the Market',
                        value: prefs.showSparklines,
                        onChanged: (value) => controller.updatePreferences(
                          (current) => current.copyWith(showSparklines: value),
                        ),
                      ),
                      const Divider(height: 1),
                      _SettingSwitch(
                        key: const ValueKey('setting-helper-text'),
                        title: 'Helper text',
                        subtitle: 'Show explanatory notes under key figures',
                        value: prefs.showHelperText,
                        onChanged: (value) => controller.updatePreferences(
                          (current) => current.copyWith(showHelperText: value),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Reset',
                  style: TextStyle(
                    color: ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: .stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.restart_alt, color: loss, size: 22),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Start the demo over',
                              style: TextStyle(
                                color: ink,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Reset returns your wallet to '
                        '${prefs.hideBalances ? '•••• coins' : '5,000 coins'} and clears '
                        'all holdings, history and recorded charts. Every grain '
                        'price goes back to its starting price, and the display '
                        'switches return to their defaults.',
                        style: const TextStyle(
                          color: muted,
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'You will be asked to confirm first. Navigating away '
                        'or refreshing never resets your progress.',
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        key: const ValueKey('reset-button'),
                        style: FilledButton.styleFrom(
                          backgroundColor: loss,
                          foregroundColor: ink,
                        ),
                        onPressed: () => _confirmReset(context),
                        icon: const Icon(Icons.restart_alt),
                        label: const Text('Reset demo'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingSwitch extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingSwitch({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      title: Text(
        title,
        style: const TextStyle(
          color: ink,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: muted, fontSize: 11, height: 1.35),
      ),
      activeThumbColor: background,
      activeTrackColor: amber,
      inactiveThumbColor: muted,
      inactiveTrackColor: surfaceRaised,
    );
  }
}
