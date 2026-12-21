import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/formatting/formatters.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';

class StockDetailScreen extends ConsumerWidget {
  const StockDetailScreen({super.key, required this.symbol});

  final String symbol;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sym = symbol.toUpperCase();
    final market = ref.watch(marketProvider);
    final quote = market.quotes[sym];
    final watched = ref.watch(watchlistProvider).contains(sym);
    final history = ref.read(localDbProvider).getSnapshotHistory(sym);
    final tc = context.tc;

    final pct = quote?.changePct;
    final deltaColor = (pct ?? 0) > 0
        ? tc.gain
        : (pct ?? 0) < 0
            ? tc.loss
            : tc.muted;

    return Scaffold(
      appBar: AppBar(
        title: Text(sym),
        actions: [
          IconButton(
            tooltip: watched ? 'Remove from watchlist' : 'Add to watchlist',
            onPressed: () {
              final added = ref.read(watchlistProvider.notifier).toggle(sym);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(added ? '$sym added to watchlist' : '$sym removed from watchlist'),
                ),
              );
            },
            icon: Icon(
              watched ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: watched ? context.cs.primary : null,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              FreshnessPill(
                label: (quote?.isDemo ?? false)
                    ? 'DEMO FIXTURE'
                    : quote?.ltp == null
                        ? 'NO QUOTE CACHED'
                        : market.stale
                            ? 'STALE CACHE'
                            : 'DELAYED 1–3M',
                isDemo: quote?.isDemo ?? false,
                isWarning: quote?.ltp == null || market.stale,
                isLive: quote?.ltp != null && !(quote?.isDemo ?? false) && !market.stale,
              ),
              const Spacer(),
              Text(Fmt.istDateTime(quote?.asOf), style: context.tt.bodySmall),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            quote?.ltp != null ? '₹${Fmt.price(quote!.ltp)}' : '—',
            style: AppTheme.mono(context.tt.headlineMedium!.copyWith(fontSize: 34)),
          ),
          const SizedBox(height: 4),
          Text(
            quote?.changePct != null
                ? '${(pct ?? 0) > 0 ? '▲ ' : (pct ?? 0) < 0 ? '▼ ' : ''}${Fmt.signedInr(quote?.change)} (${Fmt.signedPct(pct)})'
                : 'No delayed quote cached yet',
            style: AppTheme.mono(
              context.tt.titleSmall!.copyWith(color: deltaColor),
            ),
          ),
          const SizedBox(height: 18),

          // Snapshot history chart (honestly labeled)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Cached quote snapshots', style: context.tt.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    history.length < 2
                        ? 'Snapshots accumulate as backend quotes refresh (not historical candles).'
                        : '${history.length} local snapshots · sparse cache series, not exchange OHLCV candles.',
                    style: context.tt.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  LineSeriesChart(
                    values: history.map((e) => e.ltp).toList(),
                    semanticLabel: '$sym cached quote snapshot series (${history.length} points)',
                    color: deltaColor == tc.muted ? context.cs.primary : deltaColor,
                    height: 140,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // OHLCV summary
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.9,
            children: [
              MetricTile(label: 'Open', value: quote?.open != null ? '₹${Fmt.price(quote!.open)}' : '—'),
              MetricTile(label: 'Prev close', value: quote?.prevClose != null ? '₹${Fmt.price(quote!.prevClose)}' : '—'),
              MetricTile(label: 'Session high', value: quote?.high != null ? '₹${Fmt.price(quote!.high)}' : '—'),
              MetricTile(label: 'Session low', value: quote?.low != null ? '₹${Fmt.price(quote!.low)}' : '—'),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _quickAddHolding(context, ref, sym, quote),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add holding'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    ref.read(navTabProvider.notifier).go(4);
                  },
                  icon: const Icon(Icons.edit_note_rounded),
                  label: const Text('Paper journal'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const BannerNotice(
            title: 'Data provenance',
            body:
                'Quotes are read-only delayed snapshots. For full OHLCV candlestick analysis and EMA backtesting, upload a historical CSV in Backtest Lab.',
          ),
        ],
      ),
    );
  }

  void _quickAddHolding(BuildContext context, WidgetRef ref, String sym, MarketQuote? q) {
    final qtyCtrl = TextEditingController();
    final avgCtrl = TextEditingController(text: q?.ltp?.toStringAsFixed(2) ?? '');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add $sym holding'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: qtyCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Quantity'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: avgCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Average buy price (₹)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final qty = double.tryParse(qtyCtrl.text.trim());
              final avg = double.tryParse(avgCtrl.text.trim());
              if (qty == null || qty <= 0 || avg == null || avg <= 0) return;
              ref.read(holdingsProvider.notifier).upsert(
                    Holding(
                      symbol: sym,
                      qty: qty,
                      avgBuy: avg,
                      updatedAt: DateTime.now().toUtc().toIso8601String(),
                    ),
                  );
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Saved $sym to local portfolio')),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
