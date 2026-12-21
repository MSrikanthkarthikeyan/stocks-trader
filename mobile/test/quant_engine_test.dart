import 'package:flutter_test/flutter_test.dart';
import 'package:tradecore/core/analysis/quant_engine.dart';
import 'package:tradecore/core/models/models.dart';

void main() {
  group('QuantEngine', () {
    test('parses valid OHLCV CSV and rejects malformed/duplicate rows', () {
      const validCsv = '''
timestamp,open,high,low,close,volume
2026-01-01,100,105,99,104,1000
2026-01-02,104,108,103,107,1200
''';
      final candles = QuantEngine.parseOhlcvCsv(validCsv);
      expect(candles.length, 2);
      expect(candles.last.close, 107);

      const dupCsv = '''
timestamp,open,high,low,close,volume
2026-01-01,100,105,99,104,1000
2026-01-01,104,108,103,107,1200
''';
      expect(() => QuantEngine.parseOhlcvCsv(dupCsv), throwsFormatException);

      const badOhlc = '''
timestamp,open,high,low,close,volume
2026-01-01,100,98,99,99,1000
''';
      expect(() => QuantEngine.parseOhlcvCsv(badOhlc), throwsFormatException);

      const badVol = '''
timestamp,open,high,low,close,volume
2026-01-01,100,105,99,104,-10
''';
      expect(() => QuantEngine.parseOhlcvCsv(badVol), throwsFormatException);
    });

    test('computes deterministic EMA, RSI, and analysis summary', () {
      final candles = QuantEngine.generateDemoOhlcv();
      final res = QuantEngine.analyze(candles);
      expect(res.count, 65);
      expect(res.ema9, isNotNull);
      expect(res.ema20, isNotNull);
      expect(res.ema50, isNotNull);
      expect(res.ema200, isNull);
      expect(res.rsi14, inInclusiveRange(0, 100));
      expect(res.atr14, greaterThan(0));
      expect(res.bbUpper, greaterThanOrEqualTo(res.bbLower));
      expect(res.sma20, isNotNull);
      expect(res.sma50, isNotNull);
      expect(res.rsiSeries.length, candles.length);
      expect(res.annualizedVolPct, isNotNull);
      expect(res.totalReturnPct, isNotNull);
      expect(res.sharpeApprox, isNotNull);
    });

    test('backtest produces deterministic equity curve and bounded drawdown', () {
      final candles = QuantEngine.generateDemoOhlcv();
      final r1 = QuantEngine.backtest(candles, capital: 100000, riskLimit: 1000);
      final r2 = QuantEngine.backtest(candles, capital: 100000, riskLimit: 1000);
      expect(r1.tradeCount, r2.tradeCount);
      expect(r1.netPnl, closeTo(r2.netPnl, 1e-9));
      expect(r1.maxDrawdown, inInclusiveRange(0, 1));
      expect(r1.equityCurve.first, 100000);
    });

    test('RSI returns null when insufficient observations', () {
      final out = QuantEngine.rsi(List.generate(14, (i) => 100.0 + i));
      expect(out.every((v) => v == null), isTrue);
    });

    test('handles constant series without NaN', () {
      final candles = List.generate(
        25,
        (i) => Candle(
          timestamp: '2026-01-${(i + 1).toString().padLeft(2, '0')}',
          open: 100,
          high: 100,
          low: 100,
          close: 100,
          volume: 0,
        ),
      );
      final a = QuantEngine.analyze(candles);
      expect(a.vwap, isNull);
      expect(a.rsi14, isNotNull);
      expect(a.rsi14!.isNaN, isFalse);
    });
  });
}
