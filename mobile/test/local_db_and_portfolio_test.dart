import 'package:flutter_test/flutter_test.dart';
import 'package:tradecore/core/models/models.dart';
import 'package:tradecore/core/storage/local_db.dart';

void main() {
  late LocalDb db;

  setUp(() {
    db = LocalDb.openInMemory();
  });

  tearDown(() {
    db.close();
  });

  test('holding CRUD and partial portfolio valuation never treats missing LTP as zero', () {
    final now = DateTime.now().toUtc().toIso8601String();
    db.upsertHolding(Holding(symbol: 'TCS', qty: 10, avgBuy: 3500, updatedAt: now));
    db.upsertHolding(Holding(symbol: 'INFY', qty: 20, avgBuy: 1500, updatedAt: now));

    final summaryPartial = PortfolioSummary.compute(db.getHoldings(), {
      'TCS': MarketQuote(symbol: 'TCS', ltp: 3800, change: 50, asOf: now),
    });
    expect(summaryPartial.invested, 65000);
    expect(summaryPartial.pricedCount, 1);
    expect(summaryPartial.isComplete, isFalse);
    expect(summaryPartial.currentValue, isNull);
    expect(summaryPartial.mtm, isNull);

    final summaryFull = PortfolioSummary.compute(db.getHoldings(), {
      'TCS': MarketQuote(symbol: 'TCS', ltp: 3800, change: 50, asOf: now),
      'INFY': MarketQuote(symbol: 'INFY', ltp: 1600, change: -10, asOf: now),
    });
    expect(summaryFull.isComplete, isTrue);
    expect(summaryFull.currentValue, 70000);
    expect(summaryFull.mtm, 5000);
    expect(summaryFull.dayPnl, 300);

    db.deleteHolding('INFY');
    expect(db.getHoldings().length, 1);
  });

  test('watchlist is idempotent and case-normalized', () {
    expect(db.addWatchlist('reliance'), isTrue);
    expect(db.addWatchlist('RELIANCE'), isFalse);
    expect(db.getWatchlist(), ['RELIANCE']);
    db.removeWatchlist('reliance');
    expect(db.getWatchlist(), isEmpty);
  });

  test('paper trade ledger enforces stop direction, risk sizing, and close fee', () {
    db.setRiskSettings(const RiskSettings(capital: 10000, risk: 200));

    expect(
      () => db.createPaperTrade(symbol: 'SBIN', direction: 'BUY', entry: 500, stop: 510),
      throwsArgumentError,
    );

    final trade = db.createPaperTrade(
      symbol: 'SBIN',
      direction: 'BUY',
      entry: 500,
      stop: 480,
      target: 550,
    );
    expect(trade.quantity, 10); // min(200/20=10, 10000/500=20)
    expect(trade.status, 'OPEN');

    // Second trade rejected because open risk exhausts cap
    expect(
      () => db.createPaperTrade(symbol: 'TCS', direction: 'BUY', entry: 100, stop: 90),
      throwsStateError,
    );

    final closed = db.closePaperTrade(trade.id, 520);
    expect(closed.status, 'CLOSED');
    // Gross = (520 - 500)*10 = 200; fee = (520 + 500)*10*0.001 = 10.2
    expect(closed.pnl, closeTo(189.8, 1e-6));
  });

  test('backup export/import previews duplicates and preserves existing data', () {
    final now = DateTime.now().toUtc().toIso8601String();
    db.upsertHolding(Holding(symbol: 'HDFCBANK', qty: 5, avgBuy: 1600, updatedAt: now));
    db.addWatchlist('ITC');
    final json = db.exportBackupJson();

    final preview = db.previewImport(json);
    expect(preview.newHoldings, 0);
    expect(preview.duplicateHoldings, 1);
    expect(preview.duplicateWatchlist, 1);

    db.wipeAllLocalData();
    expect(db.getHoldings(), isEmpty);

    db.applyImport(preview);
    expect(db.getHoldings().single.symbol, 'HDFCBANK');
    expect(db.getWatchlist(), ['ITC']);
  });

  test('v2 research_history persists and clears independently', () {
    expect(db.getResearchHistory(), isEmpty);
    db.addResearchHistory(
      question: 'Summarize NIFTY 50',
      answer: 'Delayed index summary.',
      toolsUsed: const ['cm_get_index_quote'],
      model: 'gemini-2.5-flash',
    );
    final items = db.getResearchHistory();
    expect(items.length, 1);
    expect(items.single.question, 'Summarize NIFTY 50');
    expect(items.single.toolsUsed, ['cm_get_index_quote']);
    db.clearResearchHistory();
    expect(db.getResearchHistory(), isEmpty);
  });
}
