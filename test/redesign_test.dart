import 'package:flutter_test/flutter_test.dart';
import 'package:grain_stock/app_controller.dart';
import 'package:grain_stock/data/memory_key_value_store.dart';
import 'package:grain_stock/data/state_repository.dart';
import 'package:grain_stock/domain/models.dart';
import 'package:grain_stock/domain/result.dart';
import 'package:grain_stock/domain/serialization.dart';
import 'package:grain_stock/domain/trading.dart';
import 'package:grain_stock/domain/wallet.dart';
import 'package:grain_stock/main.dart';
import 'package:grain_stock/ui/price_chart.dart';
import 'package:grain_stock/ui/splash_screen.dart';
import 'package:grain_stock/ui/widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

final DateTime _t0 = DateTime(2026, 12, 23, 12);

class _Env {
  final MemoryKeyValueStore store;
  final FakeClock clock;
  final StateRepository repository;
  final GrainStockController controller;

  _Env(this.store, this.clock, this.repository, this.controller);
}

Future<_Env> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  AppState? saved,
  MemoryKeyValueStore? store,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final mem = store ?? MemoryKeyValueStore();
  if (store == null) addTearDown(mem.dispose);
  if (saved != null) mem.write(storageKey, encodeState(saved));
  final clock = FakeClock(_t0);
  final repository = StateRepository(
    store: mem,
    clock: clock,
    random: ScriptedRandom(List.filled(60, 0.5)),
  );
  final controller = GrainStockController(
    repository: repository,
    clock: clock,
    enableTicker: false,
  );
  await tester.pumpWidget(GrainStockApp(controller: controller));
  await tester.pump(startupScreenDuration);
  await tester.pumpAndSettle();
  return _Env(mem, clock, repository, controller);
}

AppState _workedState() {
  var state = startingState(_t0);
  state = (deposit(state, 1000, _t0) as Ok<AppState>).value;
  state = (confirmBuy(
    state,
    (createBuyQuote(state, 'RICE', 2, _t0) as Ok<TradeQuote>).value,
    _t0,
  ) as Ok<AppState>).value;
  return state;
}

Future<void> _tapLabel(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('settings switches persist, apply everywhere and reset', (
    tester,
  ) async {
    final env = await _pump(tester, saved: _workedState());

    expect(
      find.text('Grain prices update about every 5 seconds'),
      findsNothing,
    );
    expect(find.text('Demo'), findsNothing);
    expect(find.byType(SessionSparkline), findsNWidgets(6));

    await _tapLabel(tester, 'Settings');
    expect(find.text('Hide balances'), findsOneWidget);
    expect(find.text('Sparklines'), findsOneWidget);
    expect(find.text('Helper text'), findsOneWidget);
    expect(find.text('Market update banner'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('setting-hide-balances')));
    await tester.tap(find.byKey(const ValueKey('setting-sparklines')));
    await tester.tap(find.byKey(const ValueKey('setting-helper-text')));
    await tester.pumpAndSettle();

    expect(env.controller.state.preferences.hideBalances, isTrue);
    expect(env.controller.state.preferences.showSparklines, isFalse);
    expect(env.controller.state.preferences.showHelperText, isFalse);
    expect(find.text('Demo'), findsNothing);

    await _tapLabel(tester, 'Home');
    expect(find.text('5,760 coins'), findsNothing);
    expect(find.textContaining('••••'), findsWidgets);
    expect(find.text('Wallet balance'), findsOneWidget);

    await _tapLabel(tester, 'Market');
    expect(find.byType(SessionSparkline), findsNothing);
    expect(
      find.textContaining('Prices update about every 5 seconds'),
      findsNothing,
    );

    // Restart with same store: settings survive.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    final restartedStore = env.store;
    final restarted = await _pump(tester, store: restartedStore);
    expect(restarted.controller.state.preferences.hideBalances, isTrue);
    expect(restarted.controller.state.preferences.showSparklines, isFalse);
    expect(restarted.controller.state.preferences.showHelperText, isFalse);
    expect(
      find.text('Grain prices update about every 5 seconds'),
      findsNothing,
    );
    expect(find.text('Demo'), findsNothing);

    // Reset restores switches too.
    await _tapLabel(tester, 'Settings');
    await tester.ensureVisible(find.byKey(const ValueKey('reset-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('reset-button')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Reset'),
      ),
    );
    await tester.pumpAndSettle();
    expect(restarted.controller.state.preferences.hideBalances, isFalse);
    expect(restarted.controller.state.preferences.showSparklines, isTrue);
    expect(restarted.controller.state.preferences.showHelperText, isTrue);
    expect(
      find.text('Grain prices update about every 5 seconds'),
      findsNothing,
    );
    expect(find.text('Demo'), findsNothing);
  });

  testWidgets('number keypad entry, review and success flow', (tester) async {
    final env = await _pump(tester, saved: _workedState());
    await tester.tap(find.byKey(const ValueKey('grain-card-RICE')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('buy-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('keypad-1')));
    await tester.pump();
    expect(find.text('120 coins'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('keypad-backspace')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('keypad-2')));
    await tester.pump();
    expect(find.text('240 coins'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('trade-review-button')));
    await tester.pump();
    expect(find.text('Balance afterwards'), findsOneWidget);
    expect(find.text('5,520 coins'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('trade-confirm-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('success-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('success-check')), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(env.controller.state.holdings['RICE']!.units, 4);
    await tester.tap(find.byKey(const ValueKey('success-done-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('success-screen')), findsNothing);
    expect(find.byType(SessionPriceChart), findsOneWidget);
  });

  for (final size in const [Size(320, 640), Size(430, 932)]) {
    testWidgets(
      'all screens fit ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        await _pump(tester, size: size, saved: _workedState());
        expect(tester.takeException(), isNull);
        for (final tab in [
          'Market',
          'Portfolio',
          'Wallet',
          'Settings',
          'Home',
        ]) {
          await _tapLabel(tester, tab);
          expect(tester.takeException(), isNull, reason: tab);
        }
        await tester.ensureVisible(
          find.byKey(const ValueKey('grain-card-RICE')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('grain-card-RICE')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const ValueKey('buy-button')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const ValueKey('keypad-2')));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('trade-review-button')));
        await tester.pump();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const ValueKey('trade-confirm-button')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
