import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_controller.dart';
import 'grain_detail_screen.dart';
import 'home_screen.dart';
import 'market_screen.dart';
import 'portfolio_screen.dart';
import 'settings_screen.dart';
import 'splash_screen.dart';
import 'theme.dart';
import 'wallet_screen.dart';
import 'widgets.dart';

class AppShell extends StatefulWidget {
  final GrainStockController controller;

  const AppShell({super.key, required this.controller});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  Timer? _startupTimer;
  bool _showStartupScreen = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.start();
    _startupTimer = Timer(startupScreenDuration, () {
      if (!mounted) return;
      setState(() => _showStartupScreen = false);
    });
  }

  @override
  void dispose() {
    _startupTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.controller.setAppActive(state == AppLifecycleState.resumed);
  }

  void _select(int index) {
    setState(() => _selectedIndex = index);
  }

  void _openGrain(String symbol) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            GrainDetailScreen(controller: widget.controller, symbol: symbol),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        if (_showStartupScreen) return const StartupScreen();

        final state = widget.controller.state;
        final prefs = state.preferences;
        final screenWidth = MediaQuery.sizeOf(context).width;
        final wide = screenWidth >= 800;
        final compactTitle = screenWidth < 360;

        final content = IndexedStack(
          index: _selectedIndex,
          children: [
            HomeScreen(
              key: const PageStorageKey('home'),
              controller: widget.controller,
              onOpenMarket: () => _select(1),
              onOpenWallet: () => _select(3),
              onOpenSettings: () => _select(4),
              onOpenGrain: _openGrain,
            ),
            MarketScreen(
              key: const PageStorageKey('market'),
              controller: widget.controller,
              onOpenGrain: _openGrain,
            ),
            PortfolioScreen(
              key: const PageStorageKey('portfolio'),
              controller: widget.controller,
              onOpenGrain: _openGrain,
              onGoToMarket: () => _select(1),
            ),
            WalletScreen(
              key: const PageStorageKey('wallet'),
              controller: widget.controller,
              onOpenSettings: () => _select(4),
            ),
            SettingsScreen(
              key: const PageStorageKey('settings'),
              controller: widget.controller,
            ),
          ],
        );

        final body = wide
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: _select,
                    labelType: NavigationRailLabelType.all,
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home),
                        label: Text('Home'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.show_chart_outlined),
                        selectedIcon: Icon(Icons.show_chart),
                        label: Text('Market'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.pie_chart_outline),
                        selectedIcon: Icon(Icons.pie_chart),
                        label: Text('Portfolio'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.account_balance_wallet_outlined),
                        selectedIcon: Icon(Icons.account_balance_wallet),
                        label: Text('Wallet'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.tune_outlined),
                        selectedIcon: Icon(Icons.tune),
                        label: Text('Settings'),
                      ),
                    ],
                  ),
                  const VerticalDivider(width: 1, thickness: 1),
                  Expanded(
                    child: Column(children: [Expanded(child: content)]),
                  ),
                ],
              )
            : Column(children: [Expanded(child: content)]);

        return Scaffold(
          appBar: AppBar(
            title: screenWidth < 180
                ? const SizedBox.shrink()
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(7),
                        child: Image.asset(
                          'assets/brand/grain_stock_icon.png',
                          key: const ValueKey('app-title-logo'),
                          width: compactTitle ? 24 : 30,
                          height: compactTitle ? 24 : 30,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                      SizedBox(width: compactTitle ? 6 : 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Grain Stock',
                            style: TextStyle(
                              fontSize: compactTitle ? 16 : 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      gcText(prefs.hideBalances, state.wallet),
                      key: const ValueKey('appbar-wallet'),
                      style: const TextStyle(
                        color: ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: body,
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _select,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.show_chart_outlined),
                      selectedIcon: Icon(Icons.show_chart),
                      label: 'Market',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.pie_chart_outline),
                      selectedIcon: Icon(Icons.pie_chart),
                      label: 'Portfolio',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.account_balance_wallet_outlined),
                      selectedIcon: Icon(Icons.account_balance_wallet),
                      label: 'Wallet',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.tune_outlined),
                      selectedIcon: Icon(Icons.tune),
                      label: 'Settings',
                    ),
                  ],
                ),
        );
      },
    );
  }
}
