class MarketQuote {
  const MarketQuote({
    required this.symbol,
    this.ltp,
    this.change,
    this.changePct,
    this.volume,
    this.open,
    this.high,
    this.low,
    this.prevClose,
    this.asOf,
    this.isDemo = false,
  });

  final String symbol;
  final double? ltp;
  final double? change;
  final double? changePct;
  final double? volume;
  final double? open;
  final double? high;
  final double? low;
  final double? prevClose;
  final String? asOf;
  final bool isDemo;

  static double? _d(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  factory MarketQuote.fromJson(Map<String, dynamic> json, {bool isDemo = false}) {
    return MarketQuote(
      symbol: (json['symbol'] ?? json['indexName'] ?? json['name'] ?? '')
          .toString()
          .toUpperCase(),
      ltp: _d(json['ltp'] ?? json['last'] ?? json['lastPrice'] ?? json['indexValue']),
      change: _d(json['change'] ?? json['netChange'] ?? json['net_price']),
      changePct: _d(json['change_pct'] ?? json['percChange'] ?? json['pChange'] ?? json['perChange']),
      volume: _d(json['volume'] ?? json['totalTradedVolume']),
      open: _d(json['open'] ?? json['open_price']),
      high: _d(json['high'] ?? json['high_price']),
      low: _d(json['low'] ?? json['low_price']),
      prevClose: _d(json['prev_close'] ?? json['previousClose'] ?? json['prev_price']),
      asOf: (json['as_of'] ?? json['timeVal'] ?? json['latestTimestamp'])?.toString(),
      isDemo: isDemo || json['is_demo'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'ltp': ltp,
        'change': change,
        'change_pct': changePct,
        'volume': volume,
        'open': open,
        'high': high,
        'low': low,
        'prev_close': prevClose,
        'as_of': asOf,
        'is_demo': isDemo,
      };
}

class MarketBreadth {
  const MarketBreadth({
    required this.advances,
    required this.declines,
    required this.unchanged,
    required this.tracked,
    this.asOf,
    this.stale = true,
    this.scope = 'Tracked quote cache',
  });

  final int advances;
  final int declines;
  final int unchanged;
  final int tracked;
  final String? asOf;
  final bool stale;
  final String scope;

  factory MarketBreadth.fromQuotes(List<MarketQuote> quotes, {String? asOf, bool stale = true}) {
    int adv = 0, dec = 0, unch = 0;
    for (final q in quotes) {
      if (q.ltp == null || q.prevClose == null || q.prevClose == 0) continue;
      if (q.ltp! > q.prevClose!) {
        adv++;
      } else if (q.ltp! < q.prevClose!) {
        dec++;
      } else {
        unch++;
      }
    }
    return MarketBreadth(
      advances: adv,
      declines: dec,
      unchanged: unch,
      tracked: adv + dec + unch,
      asOf: asOf,
      stale: stale,
    );
  }

  factory MarketBreadth.fromJson(Map<String, dynamic> json) => MarketBreadth(
        advances: (json['advances'] as num?)?.toInt() ?? 0,
        declines: (json['declines'] as num?)?.toInt() ?? 0,
        unchanged: (json['unchanged'] as num?)?.toInt() ?? 0,
        tracked: (json['tracked'] as num?)?.toInt() ?? 0,
        asOf: json['as_of']?.toString(),
        stale: json['stale'] != false,
        scope: json['scope']?.toString() ?? 'Tracked quote cache',
      );
}

class BackendStatus {
  const BackendStatus({
    required this.connected,
    required this.geminiConfigured,
    this.source = 'NSE MCP',
    this.reason,
    this.quoteCacheAsOf,
    this.quoteCacheStale = true,
    this.quoteCacheSymbols = 0,
    this.lastError,
  });

  final bool connected;
  final bool geminiConfigured;
  final String source;
  final String? reason;
  final String? quoteCacheAsOf;
  final bool quoteCacheStale;
  final int quoteCacheSymbols;
  final String? lastError;

  factory BackendStatus.fromJson(Map<String, dynamic> json) {
    final qc = (json['quote_cache'] as Map<String, dynamic>?) ?? {};
    return BackendStatus(
      connected: json['connected'] == true,
      geminiConfigured: json['gemini_configured'] == true,
      source: json['source']?.toString() ?? 'NSE MCP',
      reason: json['reason']?.toString(),
      quoteCacheAsOf: qc['as_of']?.toString(),
      quoteCacheStale: qc['stale'] != false,
      quoteCacheSymbols: (qc['symbols'] as num?)?.toInt() ?? 0,
      lastError: qc['last_error']?.toString(),
    );
  }
}

class Holding {
  const Holding({
    required this.symbol,
    required this.qty,
    required this.avgBuy,
    this.notes = '',
    required this.updatedAt,
  });

  final String symbol;
  final double qty;
  final double avgBuy;
  final String notes;
  final String updatedAt;

  double get costBasis => qty * avgBuy;

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'qty': qty,
        'avg_buy': avgBuy,
        'notes': notes,
        'updated_at': updatedAt,
      };

  factory Holding.fromJson(Map<String, dynamic> j) => Holding(
        symbol: j['symbol'].toString().toUpperCase(),
        qty: (j['qty'] as num).toDouble(),
        avgBuy: (j['avg_buy'] as num).toDouble(),
        notes: (j['notes'] ?? '').toString(),
        updatedAt: (j['updated_at'] ?? DateTime.now().toUtc().toIso8601String()).toString(),
      );
}

class HoldingValuation {
  const HoldingValuation({
    required this.holding,
    this.quote,
    this.currentValue,
    this.pnl,
    this.pnlPct,
    this.dayPnl,
    this.weightPct,
  });

  final Holding holding;
  final MarketQuote? quote;
  final double? currentValue;
  final double? pnl;
  final double? pnlPct;
  final double? dayPnl;
  final double? weightPct;

  double get invested => holding.costBasis;
  bool get isPriced => quote?.ltp != null;
}

class PortfolioSummary {
  const PortfolioSummary({
    required this.rows,
    required this.invested,
    required this.pricedValue,
    required this.currentValue,
    required this.mtm,
    required this.dayPnl,
    required this.pricedCount,
    required this.totalCount,
    required this.topHoldingWeightPct,
  });

  final List<HoldingValuation> rows;
  final double invested;
  final double pricedValue;
  final double? currentValue; // null when incomplete valuation
  final double? mtm;
  final double? dayPnl;
  final int pricedCount;
  final int totalCount;
  final double? topHoldingWeightPct;

  bool get isComplete => pricedCount == totalCount;

  static PortfolioSummary compute(List<Holding> holdings, Map<String, MarketQuote> quotes) {
    double invested = 0;
    double pricedValue = 0;
    double dayPnl = 0;
    int pricedCount = 0;
    final raw = <HoldingValuation>[];

    for (final h in holdings) {
      final q = quotes[h.symbol];
      final cost = h.costBasis;
      invested += cost;
      final ltp = q?.ltp;
      final current = ltp != null ? h.qty * ltp : null;
      final pnl = current != null ? current - cost : null;
      final pnlPct = (pnl != null && cost > 0) ? (pnl / cost) * 100 : null;
      final day = (current != null && q?.change != null) ? h.qty * q!.change! : null;
      if (current != null) {
        pricedValue += current;
        dayPnl += day ?? 0;
        pricedCount++;
      }
      raw.add(HoldingValuation(
        holding: h,
        quote: q,
        currentValue: current,
        pnl: pnl,
        pnlPct: pnlPct,
        dayPnl: day,
      ));
    }

    double? topWeight;
    final rows = raw.map((r) {
      final w = (r.currentValue != null && pricedValue > 0)
          ? (r.currentValue! / pricedValue) * 100
          : null;
      if (w != null && (topWeight == null || w > topWeight!)) topWeight = w;
      return HoldingValuation(
        holding: r.holding,
        quote: r.quote,
        currentValue: r.currentValue,
        pnl: r.pnl,
        pnlPct: r.pnlPct,
        dayPnl: r.dayPnl,
        weightPct: w,
      );
    }).toList()
      ..sort((a, b) => (b.currentValue ?? b.invested).compareTo(a.currentValue ?? a.invested));

    final complete = pricedCount == holdings.length;
    return PortfolioSummary(
      rows: rows,
      invested: invested,
      pricedValue: pricedValue,
      currentValue: complete ? pricedValue : null,
      mtm: complete ? pricedValue - invested : null,
      dayPnl: complete ? dayPnl : null,
      pricedCount: pricedCount,
      totalCount: holdings.length,
      topHoldingWeightPct: topWeight,
    );
  }
}

class RiskSettings {
  const RiskSettings({required this.capital, required this.risk});
  final double capital;
  final double risk;

  Map<String, dynamic> toJson() => {'capital': capital, 'risk': risk};
  factory RiskSettings.fromJson(Map<String, dynamic> j) => RiskSettings(
        capital: (j['capital'] as num?)?.toDouble() ?? 100000,
        risk: (j['risk'] as num?)?.toDouble() ?? 1000,
      );
}

class PaperTrade {
  const PaperTrade({
    required this.id,
    required this.symbol,
    required this.direction,
    required this.entry,
    required this.quantity,
    required this.stop,
    this.target,
    this.exit,
    required this.status,
    this.pnl,
    this.notes = '',
    required this.created,
    this.closed,
  });

  final int id;
  final String symbol;
  final String direction; // BUY | SELL
  final double entry;
  final int quantity;
  final double stop;
  final double? target;
  final double? exit;
  final String status; // OPEN | CLOSED
  final double? pnl;
  final String notes;
  final String created;
  final String? closed;

  double get openRisk => status == 'OPEN' ? (entry - stop).abs() * quantity : 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'symbol': symbol,
        'direction': direction,
        'entry': entry,
        'quantity': quantity,
        'stop': stop,
        'target': target,
        'exit': exit,
        'status': status,
        'pnl': pnl,
        'notes': notes,
        'created': created,
        'closed': closed,
      };

  factory PaperTrade.fromJson(Map<String, dynamic> j) => PaperTrade(
        id: (j['id'] as num?)?.toInt() ?? 0,
        symbol: j['symbol'].toString().toUpperCase(),
        direction: j['direction'].toString().toUpperCase(),
        entry: (j['entry'] as num).toDouble(),
        quantity: (j['quantity'] as num).toInt(),
        stop: (j['stop'] as num).toDouble(),
        target: (j['target'] as num?)?.toDouble(),
        exit: (j['exit'] as num?)?.toDouble(),
        status: j['status'].toString().toUpperCase(),
        pnl: (j['pnl'] as num?)?.toDouble(),
        notes: (j['notes'] ?? '').toString(),
        created: j['created'].toString(),
        closed: j['closed']?.toString(),
      );
}

class SignalHeadline {
  const SignalHeadline({required this.title, required this.url, this.source, this.published});
  final String title;
  final String url;
  final String? source;
  final String? published;

  factory SignalHeadline.fromJson(Map<String, dynamic> j) => SignalHeadline(
        title: (j['title'] ?? '').toString(),
        url: (j['url'] ?? '').toString(),
        source: j['source']?.toString(),
        published: j['published']?.toString(),
      );
}

class SignalCard {
  const SignalCard({
    required this.symbol,
    required this.action,
    required this.confidence,
    required this.horizon,
    required this.reasoning,
    required this.dataAsOf,
    required this.disclaimers,
    this.headlines = const [],
    this.model,
  });

  final String symbol;
  final String action; // BUY | SELL | HOLD
  final double confidence;
  final String horizon;
  final String reasoning;
  final String dataAsOf;
  final String disclaimers;
  final List<SignalHeadline> headlines;
  final String? model;

  factory SignalCard.fromJson(Map<String, dynamic> j) {
    final rawNews = (j['headlines'] as List?) ?? const [];
    return SignalCard(
      symbol: (j['symbol'] ?? '').toString().toUpperCase(),
      action: (j['action'] ?? 'HOLD').toString().toUpperCase(),
      confidence: (j['confidence'] as num?)?.toDouble() ?? 0,
      horizon: (j['horizon'] ?? 'unspecified').toString(),
      reasoning: (j['reasoning'] ?? '').toString(),
      dataAsOf: (j['data_as_of'] ?? '').toString(),
      disclaimers: (j['disclaimers'] ?? '').toString(),
      headlines: rawNews
          .whereType<Map<String, dynamic>>()
          .map(SignalHeadline.fromJson)
          .toList(),
      model: j['model']?.toString(),
    );
  }
}

class Candle {
  const Candle({
    required this.timestamp,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });

  final String timestamp;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;
}

class ResearchHistoryItem {
  const ResearchHistoryItem({
    required this.id,
    required this.question,
    required this.answer,
    required this.toolsUsed,
    this.model,
    required this.createdAt,
  });

  final int id;
  final String question;
  final String answer;
  final List<String> toolsUsed;
  final String? model;
  final String createdAt;
}

class AnalysisResult {
  const AnalysisResult({
    required this.count,
    required this.asOf,
    required this.last,
    this.ema9,
    this.ema20,
    this.ema50,
    this.ema200,
    this.sma20,
    this.sma50,
    this.vwap,
    this.rsi14,
    this.rsiSeries = const [],
    this.macd,
    this.macdSignal,
    required this.bbUpper,
    required this.bbMiddle,
    required this.bbLower,
    required this.atr14,
    this.relativeVolume,
    this.annualizedVolPct,
    this.totalReturnPct,
    this.sharpeApprox,
    required this.support,
    required this.resistance,
    required this.trend,
    required this.breakout,
    required this.candles,
  });

  final int count;
  final String asOf;
  final double last;
  final double? ema9;
  final double? ema20;
  final double? ema50;
  final double? ema200;
  final double? sma20;
  final double? sma50;
  final double? vwap;
  final double? rsi14;
  final List<double?> rsiSeries;
  final double? macd;
  final double? macdSignal;
  final double bbUpper;
  final double bbMiddle;
  final double bbLower;
  final double atr14;
  final double? relativeVolume;
  final double? annualizedVolPct;
  final double? totalReturnPct;
  final double? sharpeApprox;
  final double support;
  final double resistance;
  final String trend;
  final String breakout;
  final List<Candle> candles;
}

class BacktestTrade {
  const BacktestTrade({
    required this.entryTime,
    required this.exitTime,
    required this.entryPrice,
    required this.exitPrice,
    required this.qty,
    required this.pnl,
    required this.reason,
  });

  final String entryTime;
  final String exitTime;
  final double entryPrice;
  final double exitPrice;
  final int qty;
  final double pnl;
  final String reason;
}

class BacktestResult {
  const BacktestResult({
    required this.trades,
    required this.tradeCount,
    this.winRate,
    this.profitFactor,
    required this.maxDrawdown,
    required this.netPnl,
    this.averageReturn,
    this.averageRr,
    required this.equityCurve,
    required this.capital,
    required this.feeRate,
    required this.method,
  });

  final List<BacktestTrade> trades;
  final int tradeCount;
  final double? winRate;
  final double? profitFactor;
  final double maxDrawdown;
  final double netPnl;
  final double? averageReturn;
  final double? averageRr;
  final List<double> equityCurve;
  final double capital;
  final double feeRate;
  final String method;
}
