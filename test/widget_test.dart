import 'package:candlesticks/candlesticks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grain_stock/app_controller.dart';
import 'package:grain_stock/data/memory_key_value_store.dart';
import 'package:grain_stock/data/state_repository.dart';
import 'package:grain_stock/domain/catalog.dart';
import 'package:grain_stock/domain/models.dart';
import 'package:grain_stock/domain/result.dart';
import 'package:grain_stock/domain/serialization.dart';
import 'package:grain_stock/domain/trading.dart';
import 'package:grain_stock/domain/wallet.dart';
import 'package:grain_stock/main.dart';
import 'package:grain_stock/ui/price_chart.dart';
import 'package:grain_stock/ui/splash_screen.dart';
import 'package:grain_stock/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

final DateTime t0 = DateTime(2026, 12, 23, 12);

AppState _setPrice(AppState state, String symbol, int price) {
  final existing = state.priceHistory[symbol]!;
  final nextAt = existing.last.at.add(const Duration(seconds: 5));
  return state.copyWith(
    prices: {...state.prices, symbol: price},
    priceHistory: {
      ...state.priceHistory,
      symbol: [...existing, PricePoint(at: nextAt, price: price)],
    },
  );
}

AppState _workedExampleState() {
  var state = startingState(t0);
  state = (deposit(state, 1000, t0) as Ok<AppState>).value;
  state = (confirmBuy(
    state,
    (createBuyQuote(state, 'RICE', 2, t0) as Ok<TradeQuote>).value,
    t0,
  ) as Ok<AppState>).value;
  state = _setPrice(state, 'RICE', 130);
  state = (confirmSell(
    state,
    (createSellQuote(
      state,
      'RICE',
      1,
      t0.add(const Duration(seconds: 6)),
    ) as Ok<TradeQuote>).value,
    t0.add(const Duration(seconds: 7)),
  ) as Ok<AppState>).value;
  return state;
}

AppState _holdingTwoRiceState() {
  var state = startingState(t0);
  state = (deposit(state, 1000, t0) as Ok<AppState>).value;
  state = (confirmBuy(
    state,
    (createBuyQuote(state, 'RICE', 2, t0) as Ok<TradeQuote>).value,
    t0,
  ) as Ok<AppState>).value;
  state = _setPrice(state, 'RICE', 130);
  return state;
}

AppState _lossExampleState() {
  var state = startingState(t0);
  state = (confirmBuy(
    state,
    (createBuyQuote(state, 'RICE', 2, t0) as Ok<TradeQuote>).value,
    t0,
  ) as Ok<AppState>).value;
  state = _setPrice(state, 'RICE', 100);
  final soldAt = t0.add(const Duration(seconds: 6));
  state = (confirmSell(
    state,
    (createSellQuote(state, 'RICE', 1, soldAt) as Ok<TradeQuote>).value,
    soldAt,
  ) as Ok<AppState>).value;
  return state;
}

class TestEnv {
  final MemoryKeyValueStore store;
  final FakeClock clock;
  final ScriptedRandom random;
  final StateRepository repository;
  final GrainStockController controller;

  TestEnv({
    required this.store,
    required this.clock,
    required this.random,
    required this.repository,
    required this.controller,
  });
}

Future<TestEnv> pumpGrainStock(
  WidgetTester tester, {
  Size size = const Size(1200, 900),
  AppState? initialSavedState,
  List<double> randomValues = const [],
  bool waitForStartup = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final store = MemoryKeyValueStore();
  addTearDown(store.dispose);
  if (initialSavedState != null) {
    store.write(storageKey, encodeState(initialSavedState));
  }
  final clock = FakeClock(t0);
  final random = ScriptedRandom(randomValues);
  final repository = StateRepository(
    store: store,
    clock: clock,
    random: random,
  );
  final controller = GrainStockController(
    repository: repository,
    clock: clock,
    enableTicker: false,
  );
  await tester.pumpWidget(GrainStockApp(controller: controller));
  if (waitForStartup) {
    await tester.pump(startupScreenDuration);
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return TestEnv(
    store: store,
    clock: clock,
    random: random,
    repository: repository,
    controller: controller,
  );
}

Future<void> _goTo(WidgetTester tester, String label) async {
  final finder = find.text(label);
  expect(finder, findsWidgets);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

Future<void> _openRiceDetail(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('grain-card-RICE')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('start or resume: damaged save recovers without blocking', (
    tester,
  ) async {
    final store = MemoryKeyValueStore();
    addTearDown(store.dispose);
    store.write(storageKey, '{broken save data');
    final clock = FakeClock(t0);
    final repo = StateRepository(
      store: store,
      clock: clock,
      random: ScriptedRandom([]),
    );
    final controller = GrainStockController(
      repository: repo,
      clock: clock,
      enableTicker: false,
    );
    await tester.pumpWidget(GrainStockApp(controller: controller));
    await tester.pump(startupScreenDuration);
    await tester.pumpAndSettle();

    expect(find.text('Grain Stock'), findsOneWidget);
    expect(find.byKey(const ValueKey('app-title-logo')), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
      'Grain Stock',
    );
    expect(
      find.text('Grain prices update about every 5 seconds'),
      findsNothing,
    );
    expect(find.text('Demo'), findsNothing);
    expect(find.text('5,000 coins'), findsWidgets);
    expect(find.text('Rice'), findsOneWidget);
    expect(find.byKey(const ValueKey('grain-card-RICE')), findsOneWidget);
  });

  testWidgets('shows branded loading screen before opening the app', (
    tester,
  ) async {
    await pumpGrainStock(tester, waitForStartup: false);

    expect(find.byKey(const ValueKey('startup-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('startup-logo')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Grain Stock'), findsOneWidget);

    await tester.pump(startupScreenDuration);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('startup-screen')), findsNothing);
    expect(find.text('Total account value'), findsOneWidget);
  });

  testWidgets('saved progress is restored on resume', (tester) async {
    await pumpGrainStock(tester, initialSavedState: _workedExampleState());
    expect(find.text('5,890 coins'), findsWidgets);
    await _goTo(tester, 'Portfolio');
    expect(
      find.byKey(const ValueKey('portfolio-account-value')),
      findsOneWidget,
    );
    expect(find.text('6,020 coins'), findsOneWidget);
  });

  testWidgets('add coins validates input, previews coins and records history', (
    tester,
  ) async {
    await pumpGrainStock(tester);
    await _goTo(tester, 'Wallet');
    expect(find.text('₹1 of simulated deposit = 1 coin.'), findsOneWidget);
    expect(find.text('Demo only, no real money'), findsNothing);
    expect(find.text('Maximum 100,000 coins per transaction.'), findsOneWidget);
    expect(find.byKey(const ValueKey('deposit-preview')), findsNothing);
    expect(find.text('No history yet'), findsOneWidget);
    expect(
      find.textContaining('deposits, buys and sells will appear here'),
      findsOneWidget,
    );

    for (final invalid in ['', 'abc', '0', '-5', '1.5', '100001']) {
      await tester.enterText(
        find.byKey(const ValueKey('deposit-input')),
        invalid,
      );
      await tester.tap(find.byKey(const ValueKey('deposit-submit')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('deposit-error')),
        findsOneWidget,
        reason: 'should reject "$invalid"',
      );
      expect(find.text('5,000 coins'), findsWidgets);
    }

    await tester.enterText(find.byKey(const ValueKey('deposit-input')), '1000');
    await tester.pump();
    expect(find.byKey(const ValueKey('deposit-preview')), findsOneWidget);
    expect(find.text('Preview: ₹1,000 → 1,000 coins'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('deposit-submit')));
    await tester.pumpAndSettle();
    expect(find.text('6,000 coins'), findsWidgets);
    expect(find.byKey(const ValueKey('deposit-success')), findsOneWidget);
    expect(find.text('Simulated deposit'), findsOneWidget);
    expect(find.text('+1,000 coins'), findsOneWidget);
    expect(find.textContaining('Payment successful'), findsNothing);
    expect(find.textContaining('paid'), findsNothing);
  });

  testWidgets('market search, sort and grain detail chart', (tester) async {
    var state = startingState(t0);
    state = _setPrice(state, 'RICE', 130); // +8.33%
    state = _setPrice(state, 'WHEAT', 90); // -5.26%
    state = _setPrice(state, 'MAIZE', 80); // +6.67%
    await pumpGrainStock(tester, initialSavedState: state);

    // Search by name and by symbol.
    await tester.enterText(find.byKey(const ValueKey('market-search')), 'soy');
    await tester.pump();
    expect(find.byKey(const ValueKey('grain-card-SOYA')), findsOneWidget);
    expect(find.byKey(const ValueKey('grain-card-RICE')), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('market-search')), 'RIC');
    await tester.pump();
    expect(find.byKey(const ValueKey('grain-card-RICE')), findsOneWidget);
    expect(find.byKey(const ValueKey('grain-card-SOYA')), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('market-search')), 'zzz');
    await tester.pump();
    expect(find.textContaining('No grains match'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('market-search')), '');
    await tester.pump();

    // Sort by price ascending: Barley (65) before Rice (130) before Soya (140).
    await tester.tap(find.text('Price'));
    await tester.pump();
    final barleyY = tester
        .getTopLeft(find.byKey(const ValueKey('grain-card-BARLEY')))
        .dy;
    final riceY = tester
        .getTopLeft(find.byKey(const ValueKey('grain-card-RICE')))
        .dy;
    final soyaY = tester
        .getTopLeft(find.byKey(const ValueKey('grain-card-SOYA')))
        .dy;
    expect(barleyY, lessThan(riceY));
    expect(riceY, lessThan(soyaY));

    // Sort by % change ascending: Wheat (-5.26%) before Rice (+8.33%).
    await tester.tap(find.text('% Change'));
    await tester.pump();
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('grain-card-WHEAT'))).dy,
      lessThan(
        tester.getTopLeft(find.byKey(const ValueKey('grain-card-RICE'))).dy,
      ),
    );

    // Sort by name: Barley before Wheat before Rice.
    await tester.tap(find.text('Name'));
    await tester.pump();
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('grain-card-BARLEY'))).dy,
      lessThan(
        tester.getTopLeft(find.byKey(const ValueKey('grain-card-WHEAT'))).dy,
      ),
    );

    // Grain detail shows session-only chart, holding and no range buttons.
    await _openRiceDetail(tester);
    expect(find.byType(SessionPriceChart), findsOneWidget);
    expect(find.byType(Candlesticks), findsOneWidget);
    expect(find.text('2 recorded points'), findsOneWidget);
    expect(
      find.textContaining('Candles compare recorded demo'),
      findsOneWidget,
    );
    expect(find.text('You do not own any Rice yet.'), findsOneWidget);
    for (final label in ['1D', '1W', '1M', '1Y', '24H']) {
      expect(find.text(label), findsNothing);
    }
    final sell = tester.widget<OutlinedButton>(
      find.byKey(const ValueKey('sell-button')),
    );
    expect(sell.onPressed, isNull);
  });

  testWidgets('buy: validation, review quote and confirmation', (tester) async {
    await pumpGrainStock(tester);
    await _openRiceDetail(tester);
    await tester.tap(find.byKey(const ValueKey('buy-button')));
    await tester.pumpAndSettle();
    expect(find.text('Buy Rice'), findsWidgets);

    for (final invalid in ['', '0', '-1', '1.5', 'abc']) {
      await tester.enterText(
        find.byKey(const ValueKey('trade-quantity-input')),
        invalid,
      );
      await tester.tap(find.byKey(const ValueKey('trade-review-button')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('trade-error')),
        findsOneWidget,
        reason: 'should reject "$invalid"',
      );
    }

    // Not enough balance is blocked.
    await tester.enterText(
      find.byKey(const ValueKey('trade-quantity-input')),
      '100',
    );
    await tester.pump();
    expect(find.text('12,000 coins'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('trade-review-button')));
    await tester.pump();
    expect(find.textContaining('Not enough coins'), findsOneWidget);
    expect(find.byKey(const ValueKey('trade-confirm-button')), findsNothing);

    // Valid order shows total, balance and quote confirmation.
    await tester.enterText(
      find.byKey(const ValueKey('trade-quantity-input')),
      '2',
    );
    await tester.pump();
    expect(find.text('240 coins'), findsOneWidget);
    expect(find.text('4,760 coins'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('trade-review-button')));
    await tester.pump();
    expect(find.byKey(const ValueKey('trade-confirm-button')), findsOneWidget);
    expect(find.text('Price held for this order · 10s left'), findsOneWidget);
    expect(find.text('Held price'), findsOneWidget);
    expect(find.text('240 coins'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('trade-confirm-button')));
    await tester.pumpAndSettle();
    expect(
      find.text('Bought 2 units of Rice for 240 coins (simulated).'),
      findsOneWidget,
    );
    expect(find.text('2'), findsWidgets);
    expect(find.text('Average buy price'), findsOneWidget);
    expect(find.text('120 coins'), findsWidgets);

    // Reflects in portfolio and history.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _goTo(tester, 'Portfolio');
    expect(find.byKey(const ValueKey('holding-RICE')), findsOneWidget);
    expect(find.text('5,000 coins'), findsWidgets); // account value unchanged
    await _goTo(tester, 'Wallet');
    expect(find.text('Bought 2 RICE'), findsOneWidget);
    expect(find.text('-240 coins'), findsOneWidget);
  });

  testWidgets(
    'quote is held for 10 seconds, then requires confirmation again',
    (tester) async {
      final env = await pumpGrainStock(
        tester,
        randomValues: List.filled(12, 0.999999),
      );
      await _openRiceDetail(tester);
      await tester.tap(find.byKey(const ValueKey('buy-button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('trade-quantity-input')),
        '1',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('trade-review-button')));
      await tester.pump();
      expect(find.text('120 coins'), findsWidgets);

      // Price updates while the quote is held; the quote keeps 120 coins.
      env.clock.advance(const Duration(seconds: 5));
      env.controller.tick();
      await tester.pump();
      expect(env.controller.state.prices['RICE'], 122);

      // At 10 seconds the quote expires and shows the new price.
      env.clock.advance(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump();
      expect(find.byKey(const ValueKey('trade-confirm-button')), findsNothing);
      expect(find.byKey(const ValueKey('trade-expiry-notice')), findsOneWidget);
      expect(
        find.textContaining('Quote expired. New price: 122 coins.'),
        findsOneWidget,
      );
      expect(find.text('Current price'), findsOneWidget);
      expect(find.text('122 coins'), findsWidgets);

      // Must review and confirm again at the new price.
      await tester.tap(find.byKey(const ValueKey('trade-review-button')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('trade-confirm-button')),
        findsOneWidget,
      );
      expect(find.text('122 coins'), findsWidgets);
      expect(find.textContaining('122 coins'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('trade-confirm-button')));
      await tester.pumpAndSettle();
      expect(env.controller.state.wallet, 5000 - 122);
      expect(env.controller.state.holdings['RICE']!.averageBuyPrice, 122);
    },
  );

  testWidgets(
    'held quote price is honoured before expiry even if price moves',
    (tester) async {
      final env = await pumpGrainStock(
        tester,
        randomValues: List.filled(12, 0.999999),
      );
      await _openRiceDetail(tester);
      await tester.tap(find.byKey(const ValueKey('buy-button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('trade-quantity-input')),
        '1',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('trade-review-button')));
      await tester.pump();

      env.clock.advance(const Duration(seconds: 5));
      env.controller.tick();
      await tester.pump();
      expect(env.controller.state.prices['RICE'], 122);
      // The held quote still shows 120 GC and confirms at 120 GC.
      await tester.tap(find.byKey(const ValueKey('trade-confirm-button')));
      await tester.pumpAndSettle();
      expect(env.controller.state.wallet, 5000 - 120);
    },
  );

  testWidgets('sell: blocks more than owned, closes holding when all sold', (
    tester,
  ) async {
    final env = await pumpGrainStock(
      tester,
      initialSavedState: _holdingTwoRiceState(),
    );
    // 6,000 - 240 = 5,760 GC cash, plus 2 RICE worth 260.
    await _openRiceDetail(tester);
    await tester.tap(find.byKey(const ValueKey('sell-button')));
    await tester.pumpAndSettle();
    expect(find.text('Sell Rice'), findsWidgets);

    await tester.enterText(
      find.byKey(const ValueKey('trade-quantity-input')),
      '3',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('trade-review-button')));
    await tester.pump();
    expect(
      find.textContaining('You only hold 2 units of Rice.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('trade-confirm-button')), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('trade-quantity-input')),
      '2',
    );
    await tester.pump();
    expect(find.text('260 coins'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('trade-review-button')));
    await tester.pump();
    expect(find.byKey(const ValueKey('trade-confirm-button')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('trade-confirm-button')));
    await tester.pumpAndSettle();

    expect(env.controller.state.holdings.containsKey('RICE'), isFalse);
    expect(env.controller.state.realizedPl, closeTo(20, 1e-9));
    expect(env.controller.state.wallet, 6020);
    expect(find.text('You do not own any Rice yet.'), findsOneWidget);
    final sellButton = tester.widget<OutlinedButton>(
      find.byKey(const ValueKey('sell-button')),
    );
    expect(sellButton.onPressed, isNull);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await _goTo(tester, 'Portfolio');
    expect(find.text('No holdings yet'), findsOneWidget);
    expect(find.text('+20 coins'), findsOneWidget);
    expect(find.text('6,020 coins'), findsWidgets);
    await _goTo(tester, 'Wallet');
    expect(find.text('Sold 2 RICE'), findsOneWidget);
    expect(find.textContaining('Realized +20 coins'), findsOneWidget);
  });

  testWidgets('buy debits and realized losses are red in activity and wallet', (
    tester,
  ) async {
    await pumpGrainStock(tester, initialSavedState: _lossExampleState());

    for (final section in ['Home', 'Wallet']) {
      if (section == 'Wallet') await _goTo(tester, 'Wallet');

      final debit = tester.widget<Text>(find.text('-240 coins'));
      expect(debit.style?.color, loss);

      final saleProceeds = tester.widget<Text>(find.text('+100 coins'));
      expect(saleProceeds.style?.color, gain);

      final realizedLoss = tester.widget<Text>(find.text('Realized -20 coins'));
      expect(realizedLoss.style?.color, loss);
    }
  });

  testWidgets('portfolio and history show empty states, P/L and newest first', (
    tester,
  ) async {
    await pumpGrainStock(tester, initialSavedState: _workedExampleState());
    await _goTo(tester, 'Portfolio');
    expect(find.text('Total account value'), findsOneWidget);
    expect(find.text('6,020 coins'), findsOneWidget);
    expect(find.text('Realized P/L'), findsOneWidget);
    expect(find.text('Unrealized P/L'), findsWidgets);
    expect(find.text('+10 coins'), findsWidgets);
    expect(find.text('Allocation'), findsOneWidget);
    expect(find.text('130 coins'), findsWidgets);
    expect(find.text('120 coins'), findsWidgets); // average buy price
    expect(find.textContaining('% of account'), findsOneWidget);

    await _goTo(tester, 'Wallet');
    final deposit = find.text('Simulated deposit');
    final buy = find.text('Bought 2 RICE');
    final sell = find.text('Sold 1 RICE');
    expect(sell, findsOneWidget);
    expect(buy, findsOneWidget);
    expect(deposit, findsOneWidget);
    // Newest first: sell above buy above deposit.
    expect(tester.getTopLeft(sell).dy, lessThan(tester.getTopLeft(buy).dy));
    expect(tester.getTopLeft(buy).dy, lessThan(tester.getTopLeft(deposit).dy));
    // History cannot be edited: no delete/edit controls.
    expect(find.byIcon(Icons.delete), findsNothing);
    expect(find.byIcon(Icons.edit), findsNothing);
  });

  testWidgets('fresh portfolio and history explain what to do next', (
    tester,
  ) async {
    await pumpGrainStock(tester);
    await _goTo(tester, 'Portfolio');
    expect(find.text('No holdings yet'), findsOneWidget);
    expect(find.text('Go to Market'), findsOneWidget);
    await tester.tap(find.text('Go to Market'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('grain-card-RICE')), findsOneWidget);
    await _goTo(tester, 'Wallet');
    expect(find.text('No history yet'), findsOneWidget);
    expect(
      find.textContaining('Add demo coins or buy grain from the Market'),
      findsOneWidget,
    );
  });

  testWidgets(
    'reset: cancel changes nothing, confirm restores starting state',
    (tester) async {
      final env = await pumpGrainStock(
        tester,
        initialSavedState: _workedExampleState(),
      );
      await _goTo(tester, 'Reset');
      expect(env.controller.state.wallet, 5890);

      await tester.tap(find.byKey(const ValueKey('reset-button')));
      await tester.pumpAndSettle();
      expect(find.text('Reset Grain Stock?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(env.controller.state.wallet, 5890);
      expect(env.controller.state.holdings['RICE']!.units, 1);
      expect(env.controller.state.history.length, 3);

      await tester.tap(find.byKey(const ValueKey('reset-button')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Reset'),
        ),
      );
      await tester.pumpAndSettle();
      expect(env.controller.state.wallet, 5000);
      expect(env.controller.state.holdings, isEmpty);
      expect(env.controller.state.history, isEmpty);
      expect(env.controller.state.realizedPl, 0);
      expect(env.controller.state.prices['RICE'], 120);
      expect(env.controller.state.priceHistory['RICE']!.length, 1);
      expect(find.text('Demo reset to the starting state.'), findsOneWidget);
    },
  );

  testWidgets('another tab changing saved state reloads the app', (
    tester,
  ) async {
    final env = await pumpGrainStock(tester);
    final otherTab = StateRepository(
      store: env.store,
      clock: env.clock,
      random: env.random,
    );
    otherTab.depositFromInput('1000');
    env.store.emitExternalChange(storageKey);
    await tester.pumpAndSettle();
    expect(env.controller.state.wallet, 6000);
    expect(find.text('6,000 coins'), findsWidgets);

    // Confirmation validates against latest saved state from the other tab.
    await _openRiceDetail(tester);
    await tester.tap(find.byKey(const ValueKey('buy-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('trade-quantity-input')),
      '10',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('trade-review-button')));
    await tester.pump();
    expect(find.byKey(const ValueKey('trade-confirm-button')), findsOneWidget);

    final otherQuote =
        (otherTab.createBuyQuote('RICE', 45) as Ok<TradeQuote>).value;
    expect(otherTab.confirmBuy(otherQuote), isA<Ok<AppState>>());
    // 6,000 - 5,400 = 600 GC left in the other tab; our 1,200 GC quote fails.
    env.store.emitExternalChange(storageKey);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('trade-confirm-button')));
    await tester.pump();
    expect(find.textContaining('Not enough coins'), findsOneWidget);
    expect(find.byKey(const ValueKey('trade-confirm-button')), findsNothing);
    expect(env.controller.state.wallet, 600);
    expect(env.controller.state.holdings['RICE']!.units, 45);
  });

  testWidgets('zero-width first frame does not break hidden portfolio layout', (
    tester,
  ) async {
    await pumpGrainStock(tester, size: Size.zero);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _goTo(tester, 'Portfolio');
    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey('portfolio-account-value')),
      findsOneWidget,
    );
  });

  testWidgets('works at phone width without overflow', (tester) async {
    await pumpGrainStock(
      tester,
      size: const Size(390, 844),
      initialSavedState: _workedExampleState(),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    await _openRiceDetail(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(SessionPriceChart), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('buy-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('buy-button')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _goTo(tester, 'Portfolio');
    expect(tester.takeException(), isNull);
    await _goTo(tester, 'Wallet');
    expect(tester.takeException(), isNull);
    await _goTo(tester, 'Reset');
    expect(tester.takeException(), isNull);
  });

  testWidgets('works at desktop width with navigation rail', (tester) async {
    await pumpGrainStock(
      tester,
      size: const Size(1280, 900),
      initialSavedState: _workedExampleState(),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await _goTo(tester, 'Portfolio');
    expect(tester.takeException(), isNull);
    await _goTo(tester, 'Wallet');
    expect(tester.takeException(), isNull);
  });

  testWidgets('catalog constants remain wired to app UI', (tester) async {
    // Sanity check that the app exposes all six grains from the spec.
    expect(grains.length, 6);
    await pumpGrainStock(tester);
    for (final grain in grains) {
      expect(find.text(grain.name), findsOneWidget);
      expect(find.text('${grain.startingPrice} coins'), findsWidgets);
    }
  });
}
