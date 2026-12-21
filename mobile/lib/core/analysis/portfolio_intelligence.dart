import '../models/models.dart';

class HoldingInsight {
  const HoldingInsight({
    required this.symbol,
    required this.statusLabel,
    required this.isWarning,
    required this.summary,
    required this.riskNote,
    this.ltp,
    this.pnl,
    this.pnlPct,
    this.weightPct,
  });

  final String symbol;
  final String statusLabel; // Balanced | Watch | Elevated Risk | Missing Data
  final bool isWarning;
  final String summary;
  final String riskNote;
  final double? ltp;
  final double? pnl;
  final double? pnlPct;
  final double? weightPct;
}

class PortfolioIntelligence {
  const PortfolioIntelligence({
    required this.healthLabel,
    required this.headline,
    required this.diversificationNote,
    required this.insights,
    this.topWinner,
    this.topDrag,
  });

  final String healthLabel;
  final String headline;
  final String diversificationNote;
  final List<HoldingInsight> insights;
  final HoldingValuation? topWinner;
  final HoldingValuation? topDrag;

  static PortfolioIntelligence evaluate(PortfolioSummary summary) {
    if (summary.rows.isEmpty) {
      return const PortfolioIntelligence(
        healthLabel: 'Empty',
        headline: 'Add manual holdings to unlock deterministic portfolio health and AI insights.',
        diversificationNote: 'No positions to analyze yet.',
        insights: [],
      );
    }

    final priced = summary.rows.where((r) => r.isPriced).toList();
    HoldingValuation? winner;
    HoldingValuation? drag;
    for (final r in priced) {
      if (r.pnl != null) {
        if (winner == null || r.pnl! > (winner.pnl ?? double.negativeInfinity)) winner = r;
        if (drag == null || r.pnl! < (drag.pnl ?? double.infinity)) drag = r;
      }
    }

    final topW = summary.topHoldingWeightPct ?? 0;
    final missingCount = summary.totalCount - summary.pricedCount;
    final divNote = topW >= 50
        ? 'High concentration: top holding represents ${topW.toStringAsFixed(1)}% of priced value.'
        : topW >= 30
            ? 'Moderate concentration: top holding is ${topW.toStringAsFixed(1)}% of priced value.'
            : priced.isEmpty
                ? 'Waiting for cached quotes to assess concentration.'
                : 'Broadly spread across ${priced.length} priced positions (top weight ${topW.toStringAsFixed(1)}%).';

    final health = missingCount > 0
        ? 'Partial Data'
        : topW >= 50
            ? 'Concentrated'
            : (summary.mtm ?? 0) < 0
                ? 'Drawdown Watch'
                : 'Balanced';

    final insights = summary.rows.map((r) {
      final sym = r.holding.symbol;
      if (!r.isPriced) {
        return HoldingInsight(
          symbol: sym,
          statusLabel: 'Missing Data',
          isWarning: true,
          summary: 'No cached LTP available yet; cost basis ₹${r.invested.toStringAsFixed(0)} excluded from MTM.',
          riskNote: 'Refresh quotes in Discover before relying on valuation.',
          pnl: null,
          pnlPct: null,
          weightPct: null,
        );
      }
      final w = r.weightPct ?? 0;
      final pPct = r.pnlPct ?? 0;
      final elevated = w >= 40 || pPct <= -10;
      final watch = !elevated && (w >= 25 || pPct <= -4);
      final label = elevated ? 'Elevated Risk' : watch ? 'Watch' : 'Balanced';
      final dayNote = r.quote?.changePct != null
          ? ' Session move ${r.quote!.changePct! >= 0 ? '+' : ''}${r.quote!.changePct!.toStringAsFixed(2)}%.'
          : '';
      return HoldingInsight(
        symbol: sym,
        statusLabel: label,
        isWarning: elevated || watch,
        summary:
            'P&L ${pPct >= 0 ? '+' : ''}${pPct.toStringAsFixed(1)}% vs avg cost ₹${r.holding.avgBuy.toStringAsFixed(2)}.$dayNote',
        riskNote: elevated
            ? 'Position weight (${w.toStringAsFixed(1)}%) or drawdown exceeds comfort band.'
            : 'Descriptive metric only — educational mode, not buy/sell advice.',
        ltp: r.quote?.ltp,
        pnl: r.pnl,
        pnlPct: r.pnlPct,
        weightPct: r.weightPct,
      );
    }).toList();

    final headline = missingCount > 0
        ? '$missingCount of ${summary.totalCount} holdings lack cached quotes; metrics cover priced positions only.'
        : (summary.mtm ?? 0) >= 0
            ? 'Priced portfolio is up ${(summary.invested > 0 ? ((summary.mtm ?? 0) / summary.invested * 100) : 0).toStringAsFixed(1)}% overall.'
            : 'Priced portfolio is down ${(summary.invested > 0 ? ((summary.mtm ?? 0).abs() / summary.invested * 100) : 0).toStringAsFixed(1)}% overall.';

    return PortfolioIntelligence(
      healthLabel: health,
      headline: headline,
      diversificationNote: divNote,
      insights: insights,
      topWinner: winner,
      topDrag: drag,
    );
  }

  /// Builds a concise, read-only JSON payload for consent-gated Gemini queries.
  static Map<String, dynamic> toAiContext(PortfolioSummary summary) => {
        'holding_count': summary.totalCount,
        'priced_count': summary.pricedCount,
        'invested_inr': double.parse(summary.invested.toStringAsFixed(2)),
        'current_value_inr': summary.currentValue != null
            ? double.parse(summary.currentValue!.toStringAsFixed(2))
            : null,
        'unrealized_mtm_inr':
            summary.mtm != null ? double.parse(summary.mtm!.toStringAsFixed(2)) : null,
        'top_holding_weight_pct': summary.topHoldingWeightPct != null
            ? double.parse(summary.topHoldingWeightPct!.toStringAsFixed(1))
            : null,
        'holdings': summary.rows
            .take(25)
            .map((r) => {
                  'symbol': r.holding.symbol,
                  'qty': r.holding.qty,
                  'avg_buy': r.holding.avgBuy,
                  'ltp': r.quote?.ltp,
                  'change_pct': r.quote?.changePct,
                  'pnl_pct': r.pnlPct != null
                      ? double.parse(r.pnlPct!.toStringAsFixed(2))
                      : null,
                  'weight_pct': r.weightPct != null
                      ? double.parse(r.weightPct!.toStringAsFixed(1))
                      : null,
                })
            .toList(),
      };
}
