import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tradecore/app.dart';
import 'package:tradecore/core/state/app_providers.dart';
import 'package:tradecore/core/storage/local_db.dart';

void main() {
  testWidgets('onboarding transitions to Home with Demo fixtures and navigates tabs', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = LocalDb.openInMemory();
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [localDbProvider.overrideWithValue(db)],
        child: const TradeCoreApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TradeCore'), findsOneWidget);
    expect(find.text('Explore with Demo fixtures'), findsOneWidget);

    final demoBtn = find.text('Explore with Demo fixtures');
    await tester.ensureVisible(demoBtn);
    await tester.pumpAndSettle();
    await tester.tap(demoBtn);
    await tester.pumpAndSettle();

    expect(find.text('DEMO'), findsWidgets);
    expect(find.text('NIFTY 50'), findsOneWidget);

    await tester.tap(find.text('Discover'));
    await tester.pumpAndSettle();
    expect(find.text('Nifty 50'), findsOneWidget);

    await tester.tap(find.text('Portfolio'));
    await tester.pumpAndSettle();
    expect(find.text('No manual holdings yet'), findsOneWidget);

    await tester.tap(find.text('Research'));
    await tester.pumpAndSettle();
    expect(find.text('Ask NSE + Gemini'), findsOneWidget);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Paper Trade Journal'), findsOneWidget);
    expect(find.text('Analysis & Backtest Lab'), findsOneWidget);
  });
}
