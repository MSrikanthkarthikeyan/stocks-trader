import 'dart:math' as math;
import '../models/models.dart';

/// Pure Dart port of backend/analysis.py so CSV technical analysis and
/// backtesting run locally, deterministically, and offline.
class QuantEngine {
  QuantEngine._();

  static const int maxCsvRows = 100000;
  static const int maxCsvBytes = 10 * 1024 * 1024;

  static List<Candle> parseOhlcvCsv(String raw) {
    if (raw.length > maxCsvBytes) {
      throw const FormatException('CSV exceeds 10 MB safety limit.');
    }
    final cleaned = raw.startsWith('\uFEFF') ? raw.substring(1) : raw;
    final lines = cleaned
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.length < 2) {
      throw const FormatException('CSV must contain a header and at least 1 candle row.');
    }
    final headers = lines.first.split(',').map((h) => h.trim().toLowerCase()).toList();
    int idx(String col) {
      final i = headers.indexOf(col);
      if (i < 0) throw FormatException('Missing required column: $col');
      return i;
    }

    final iTime = idx('timestamp');
    final iOpen = idx('open');
    final iHigh = idx('high');
    final iLow = idx('low');
    final iClose = idx('close');
    final iVol = idx('volume');

    final candles = <Candle>[];
    final seenTimes = <String>{};
    for (var row = 1; row < lines.length; row++) {
      if (candles.length >= maxCsvRows) {
        throw const FormatException('CSV exceeds 100,000 candle row limit.');
      }
      final parts = lines[row].split(',').map((p) => p.trim()).toList();
      if (parts.length < headers.length) {
        throw FormatException('Row ${row + 1} has fewer columns than header.');
      }
      final ts = parts[iTime];
      if (ts.isEmpty) throw FormatException('Row ${row + 1} has empty timestamp.');
      if (!seenTimes.add(ts)) {
        throw FormatException('Duplicate timestamp detected at row ${row + 1}: $ts');
      }
      final o = double.parse(parts[iOpen]);
      final h = double.parse(parts[iHigh]);
      final l = double.parse(parts[iLow]);
      final c = double.parse(parts[iClose]);
      final v = double.parse(parts[iVol]);
      if (l > math.min(o, c) || h < math.max(o, c) || v < 0) {
        throw FormatException('Invalid OHLC/volume at row ${row + 1} ($ts).');
      }
      if (o <= 0 || h <= 0 || l <= 0 || c <= 0) {
        throw FormatException('Prices must be positive at row ${row + 1} ($ts).');
      }
      candles.add(Candle(timestamp: ts, open: o, high: h, low: l, close: c, volume: v));
    }
    return candles;
  }

  static List<double?> ema(List<double> values, int period) {
    final out = List<double?>.filled(values.length, null);
    if (values.length < period) return out;
    double current = 0;
    for (var i = 0; i < period; i++) {
      current += values[i];
    }
    current /= period;
    out[period - 1] = current;
    final alpha = 2.0 / (period + 1);
    for (var i = period; i < values.length; i++) {
      current = values[i] * alpha + current * (1 - alpha);
      out[i] = current;
    }
    return out;
  }

  static List<double?> rsi(List<double> values, {int period = 14}) {
    final out = List<double?>.filled(values.length, null);
    if (values.length <= period) return out;
    double gain = 0;
    double loss = 0;
    for (var i = 1; i <= period; i++) {
      final delta = values[i] - values[i - 1];
      if (delta > 0) gain += delta;
      if (delta < 0) loss += -delta;
    }
    gain /= period;
    loss /= period;
    out[period] = loss == 0 ? 100.0 : 100.0 - 100.0 / (1.0 + gain / loss);
    for (var i = period + 1; i < values.length; i++) {
      final delta = values[i] - values[i - 1];
      gain = (gain * (period - 1) + (delta > 0 ? delta : 0)) / period;
      loss = (loss * (period - 1) + (delta < 0 ? -delta : 0)) / period;
      out[i] = loss == 0 ? 100.0 : 100.0 - 100.0 / (1.0 + gain / loss);
    }
    return out;
  }

  static double? sma(List<double> values, int period) {
    if (values.length < period || period <= 0) return null;
    double sum = 0;
    for (var i = values.length - period; i < values.length; i++) {
      sum += values[i];
    }
    return sum / period;
  }

  static AnalysisResult analyze(List<Candle> candles) {
    if (candles.isEmpty) throw ArgumentError('At least one candle is required.');
    final c = candles.map((x) => x.close).toList();
    final h = candles.map((x) => x.high).toList();
    final l = candles.map((x) => x.low).toList();
    final v = candles.map((x) => math.max(0.0, x.volume)).toList();

    final e9 = ema(c, 9);
    final e20 = ema(c, 20);
    final e50 = ema(c, 50);
    final e200 = ema(c, 200);
    final r = rsi(c);
    final s20 = sma(c, 20);
    final s50 = sma(c, 50);

    // Simple log-return volatility & Sharpe estimate (rf=0, 252 trading bars/yr) when >= 20 bars.
    double? annualizedVolPct;
    double? sharpeApprox;
    if (c.length >= 20) {
      final rets = <double>[];
      for (var i = 1; i < c.length; i++) {
        if (c[i - 1] > 0 && c[i] > 0) rets.add(math.log(c[i] / c[i - 1]));
      }
      if (rets.length >= 19) {
        final meanR = rets.reduce((a, b) => a + b) / rets.length;
        final varR = rets.map((x) => (x - meanR) * (x - meanR)).reduce((a, b) => a + b) / rets.length;
        final stdR = math.sqrt(varR);
        annualizedVolPct = stdR * math.sqrt(252) * 100;
        if (stdR > 0) {
          sharpeApprox = (meanR / stdR) * math.sqrt(252);
        }
      }
    }
    final totalReturnPct = (c.length >= 2 && c.first > 0) ? ((c.last / c.first) - 1) * 100 : null;

    double volSum = 0;
    double tpv = 0;
    for (var i = 0; i < c.length; i++) {
      volSum += v[i];
      tpv += ((h[i] + l[i] + c[i]) / 3.0) * v[i];
    }
    final vwap = volSum > 0 ? tpv / volSum : null;

    final fast = ema(c, 12);
    final slow = ema(c, 26);
    final macd = List<double?>.generate(
      c.length,
      (i) => (fast[i] == null || slow[i] == null) ? null : fast[i]! - slow[i]!,
    );
    final validMacd = macd.whereType<double>().toList();
    final signalTail = ema(validMacd, 9);
    final macdSignal = signalTail.isEmpty ? null : signalTail.last;

    final tr = <double>[h[0] - l[0]];
    for (var i = 1; i < c.length; i++) {
      tr.add(math.max(
        h[i] - l[i],
        math.max((h[i] - c[i - 1]).abs(), (l[i] - c[i - 1]).abs()),
      ));
    }
    final atrSlice = tr.sublist(math.max(0, tr.length - 14));
    final atr = atrSlice.reduce((a, b) => a + b) / atrSlice.length;

    final win = c.sublist(math.max(0, c.length - 20));
    final mean = win.reduce((a, b) => a + b) / win.length;
    final variance =
        win.map((x) => (x - mean) * (x - mean)).reduce((a, b) => a + b) / win.length;
    final std = math.sqrt(variance);

    final recentVolSlice = v.sublist(math.max(0, v.length - 5));
    final recentVol = recentVolSlice.reduce((a, b) => a + b) / recentVolSlice.length;
    double? relVol;
    if (v.length > 1) {
      final baseStart = math.max(0, v.length - 21);
      final baseSlice = v.sublist(baseStart, v.length - 1);
      if (baseSlice.isNotEmpty) {
        final baseVol = baseSlice.reduce((a, b) => a + b) / baseSlice.length;
        if (baseVol > 0) relVol = recentVol / baseVol;
      }
    }

    final last = c.length - 1;
    final aligned =
        e9[last] != null && e20[last] != null && e9[last]! > e20[last]! && c[last] > e20[last]!;
    final down =
        e9[last] != null && e20[last] != null && e9[last]! < e20[last]! && c[last] < e20[last]!;
    final trend = aligned ? 'Bullish' : down ? 'Bearish' : 'Mixed / unclear';

    final lookH = h.sublist(math.max(0, h.length - 21), h.length - 1);
    final lookL = l.sublist(math.max(0, l.length - 21), l.length - 1);
    final prevHigh = lookH.isEmpty ? h.last : lookH.reduce(math.max);
    final prevLow = lookL.isEmpty ? l.last : lookL.reduce(math.min);
    final breakout = c.last > prevHigh
        ? 'Above recent range'
        : c.last < prevLow
            ? 'Below recent range'
            : 'No confirmed range break';

    return AnalysisResult(
      count: candles.length,
      asOf: candles.last.timestamp,
      last: c.last,
      ema9: e9.last,
      ema20: e20.last,
      ema50: e50.last,
      ema200: e200.last,
      sma20: s20,
      sma50: s50,
      vwap: vwap,
      rsi14: r.last,
      rsiSeries: r,
      macd: macd.last,
      macdSignal: macdSignal,
      bbUpper: mean + 2 * std,
      bbMiddle: mean,
      bbLower: mean - 2 * std,
      atr14: atr,
      relativeVolume: relVol,
      annualizedVolPct: annualizedVolPct,
      totalReturnPct: totalReturnPct,
      sharpeApprox: sharpeApprox,
      support: l.sublist(math.max(0, l.length - 20)).reduce(math.min),
      resistance: h.sublist(math.max(0, h.length - 20)).reduce(math.max),
      trend: trend,
      breakout: breakout,
      candles: candles,
    );
  }

  /// Long-only EMA 9/20 crossover, 1% initial stop, exit at stop/crossover/end;
  /// estimated round-trip fee applied on entry + exit. No look-ahead.
  static BacktestResult backtest(
    List<Candle> candles, {
    double capital = 100000,
    double riskLimit = 1000,
    double feeRate = 0.001,
  }) {
    if (candles.isEmpty) throw ArgumentError('At least one candle is required.');
    final closes = candles.map((x) => x.close).toList();
    final fast = ema(closes, 9);
    final slow = ema(closes, 20);
    final trades = <BacktestTrade>[];
    final equityCurve = <double>[capital];

    ({int qty, double entry, double stop, String entryTime})? pos;
    double equity = capital;
    double peak = capital;
    double maxDd = 0.0;

    for (var i = 1; i < closes.length; i++) {
      if (fast[i] == null || slow[i] == null || fast[i - 1] == null || slow[i - 1] == null) {
        continue;
      }
      if (pos != null) {
        final crossDown = fast[i]! < slow[i]! && fast[i - 1]! >= slow[i - 1]!;
        final stopped = closes[i] <= pos.stop;
        final isLast = i == closes.length - 1;
        if (stopped || crossDown || isLast) {
          final exitPrice = stopped ? math.min(closes[i], pos.stop) : closes[i];
          final pnl = (exitPrice - pos.entry) * pos.qty - (pos.entry + exitPrice) * pos.qty * feeRate;
          equity += pnl;
          peak = math.max(peak, equity);
          if (peak > 0) maxDd = math.max(maxDd, (peak - equity) / peak);
          trades.add(BacktestTrade(
            entryTime: pos.entryTime,
            exitTime: candles[i].timestamp,
            entryPrice: pos.entry,
            exitPrice: exitPrice,
            qty: pos.qty,
            pnl: pnl,
            reason: stopped ? 'Stop loss' : crossDown ? 'EMA cross down' : 'End of data',
          ));
          equityCurve.add(equity);
          pos = null;
        }
      } else if (fast[i]! > slow[i]! && fast[i - 1]! <= slow[i - 1]!) {
        final entry = closes[i];
        final stop = entry * 0.99;
        final byRisk = (riskLimit / (entry - stop)).floor();
        final byCap = (capital / entry).floor();
        final qty = math.min(byRisk, byCap);
        if (qty > 0) {
          pos = (qty: qty, entry: entry, stop: stop, entryTime: candles[i].timestamp);
        }
      }
    }

    final wins = trades.where((t) => t.pnl > 0).map((t) => t.pnl).toList();
    final losses = trades.where((t) => t.pnl <= 0).map((t) => t.pnl).toList();
    final grossWin = wins.fold(0.0, (a, b) => a + b);
    final grossLoss = losses.fold(0.0, (a, b) => a + b).abs();
    final netPnl = trades.fold(0.0, (a, b) => a + b.pnl);

    return BacktestResult(
      trades: trades,
      tradeCount: trades.length,
      winRate: trades.isEmpty ? null : wins.length / trades.length,
      profitFactor: grossLoss > 0 ? grossWin / grossLoss : (wins.isEmpty ? null : double.infinity),
      maxDrawdown: maxDd,
      netPnl: netPnl,
      averageReturn: trades.isEmpty ? null : (netPnl / trades.length) / capital,
      averageRr: (wins.isNotEmpty && losses.isNotEmpty)
          ? (grossWin / wins.length) / (grossLoss / losses.length)
          : null,
      equityCurve: equityCurve,
      capital: capital,
      feeRate: feeRate,
      method:
          'Long-only EMA 9/20 crossover · 1% initial stop · exit at stop/crossover/end · ${(feeRate * 100).toStringAsFixed(2)}% round-trip cost.',
    );
  }

  /// Clearly labeled synthetic demo CSV for trying Backtest Lab without a local file.
  static List<Candle> generateDemoOhlcv() {
    final out = <Candle>[];
    final start = DateTime.utc(2026, 1, 2);
    double price = 1420.0;
    for (var i = 0; i < 65; i++) {
      final dt = start.add(Duration(days: i + (i ~/ 5) * 2));
      final wave = math.sin(i * 0.24) * 18 + (i % 7 - 3) * 3.5 + i * 1.1;
      final open = price;
      final close = math.max(100.0, 1420.0 + wave);
      final high = math.max(open, close) + 9 + (i % 4) * 2.5;
      final low = math.min(open, close) - 8 - (i % 3) * 2.0;
      final vol = 450000 + (i % 9) * 65000.0;
      final iso =
          '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
      out.add(Candle(
        timestamp: iso,
        open: double.parse(open.toStringAsFixed(2)),
        high: double.parse(high.toStringAsFixed(2)),
        low: double.parse(low.toStringAsFixed(2)),
        close: double.parse(close.toStringAsFixed(2)),
        volume: vol,
      ));
      price = close;
    }
    return out;
  }
}
