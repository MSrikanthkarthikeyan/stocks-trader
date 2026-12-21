import 'package:flutter_test/flutter_test.dart';
import 'package:tradecore/core/analysis/portfolio_intelligence.dart';
import 'package:tradecore/core/models/models.dart';

void main() {
  test('PortfolioIntelligence flags concentration, missing LTP, and builds AI context', () {
    const now = '2026-12-21T09:00:00Z';
    final holdings = [
      const Holding(symbol: 'RELIANCE', qty: 10, avgBuy: 1200, updatedAt: now),
      const Holding(symbol: 'TCS', qty: 1, avgBuy: 2600, updatedAt: now),
      const Holding(symbol: 'UNKNOWN', qty: 2, avgBuy: 500, updatedAt: now),
    ];
    final quotes = {
      'RELIANCE': const MarketQuote(symbol: 'RELIANCE', ltp: 1300, change: 20, changePct: 1.56, asOf: now),
      'TCS': const MarketQuote(symbol: 'TCS', ltp: 2200, change: -50, changePct: -2.22, asOf: now),
    };
    final summary = PortfolioSummary.compute(holdings, quotes);
    final intel = PortfolioIntelligence.evaluate(summary);

    expect(intel.healthLabel, 'Partial Data');
    expect(intel.topWinner?.holding.symbol, 'RELIANCE');
    expect(intel.topDrag?.holding.symbol, 'TCS');
    expect(intel.insights.any((i) => i.symbol == 'UNKNOWN' && i.statusLabel == 'Missing Data'), isTrue);

    final ctx = PortfolioIntelligence.toAiContext(summary);
    expect(ctx['holding_count'], 3);
    expect(ctx['priced_count'], 2);
    expect(ctx['current_value_inr'], isNull); // never fabricates incomplete total
  });
}
