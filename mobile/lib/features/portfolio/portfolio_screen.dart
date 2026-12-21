import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/analysis/portfolio_intelligence.dart';
import '../../core/formatting/formatters.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../screener/stock_detail_screen.dart';

class PortfolioScreen extends ConsumerWidget {
  const PortfolioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(portfolioSummaryProvider);
    final watch = ref.watch(watchlistProvider);
    final market = ref.watch(marketProvider);
    final masked = ref.watch(appPrefsProvider.select((p) => p.privacyMasked));
    final tc = context.tc;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Portfolio'),
            Text(
              'Manual positions · local device sandbox',
              style: context.tt.bodySmall?.copyWith(fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: masked ? 'Show amounts' : 'Hide amounts',
            onPressed: () => ref.read(appPrefsProvider.notifier).togglePrivacyMask(),
            icon: Icon(masked ? Icons.visibility_off_outlined : Icons.visibility_outlined),
          ),
          IconButton(
            tooltip: 'Add holding',
            onPressed: () => _openHoldingSheet(context, ref),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.75,
            children: [
              MetricTile(
                label: 'Invested',
                value: Fmt.inr(summary.invested, masked: masked),
                footnote: '${summary.totalCount} holdings',
              ),
              MetricTile(
                label: 'Current value',
                value: summary.totalCount == 0
                    ? '—'
                    : summary.isComplete
                        ? Fmt.inr(summary.currentValue, masked: masked)
                        : 'Partial',
                footnote: '${summary.pricedCount}/${summary.totalCount} priced',
              ),
              MetricTile(
                label: 'Unrealized MTM',
                value: summary.totalCount == 0 || !summary.isComplete
                    ? '—'
                    : Fmt.signedInr(summary.mtm, masked: masked),
                footnote: summary.totalCount == 0
                    ? 'Add a holding to track'
                    : summary.isComplete
                        ? 'Excludes taxes/charges'
                        : 'Missing cached LTP',
                valueColor: summary.totalCount == 0 || !summary.isComplete
                    ? tc.muted
                    : (summary.mtm ?? 0) >= 0
                        ? tc.gain
                        : tc.loss,
              ),
              MetricTile(
                label: 'Top concentration',
                value: Fmt.pct(summary.topHoldingWeightPct),
                footnote: market.isDemo ? 'Demo valuation' : 'Of priced holdings',
              ),
            ],
          ),

          if (!summary.isComplete && summary.totalCount > 0) ...[
            const SizedBox(height: 12),
            const BannerNotice(
              title: 'Partial valuation',
              body:
                  'One or more holdings lack a cached LTP. Missing quotes are never treated as zero.',
              isWarning: true,
            ),
          ],

          if (summary.isComplete && summary.rows.isNotEmpty) ...[
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Asset allocation', style: context.tt.titleSmall),
                        const Spacer(),
                        Text(
                          '${summary.rows.length} holding${summary.rows.length == 1 ? '' : 's'}',
                          style: context.tt.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    DonutAllocationChart(
                      rows: summary.rows,
                      centerLabel: 'Total Value',
                      centerValue: Fmt.inr(summary.currentValue, masked: masked, whole: true),
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (summary.rows.isNotEmpty) ...[
            const SizedBox(height: 18),
            _PortfolioIntelligenceSection(summary: summary),
          ],

          const SizedBox(height: 18),
          SectionHeader(
            title: 'Holdings',
            subtitle: 'Tap to edit · no broker connection',
            actionLabel: '+ Add',
            onAction: () => _openHoldingSheet(context, ref),
          ),
          const SizedBox(height: 8),
          if (summary.rows.isEmpty)
            EmptyStatePanel(
              icon: Icons.pie_chart_outline_rounded,
              title: 'No manual holdings yet',
              subtitle: 'Add a position with symbol, quantity, and average cost to track it offline.',
              actionLabel: 'Add holding',
              onAction: () => _openHoldingSheet(context, ref),
            )
          else
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < summary.rows.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _HoldingTile(
                      row: summary.rows[i],
                      masked: masked,
                      onEdit: () => _openHoldingSheet(context, ref, existing: summary.rows[i].holding),
                      onDelete: () => _confirmDelete(context, ref, summary.rows[i].holding),
                    ),
                  ],
                ],
              ),
            ),

          const SizedBox(height: 18),
          SectionHeader(
            title: 'Watchlist',
            subtitle: 'Independent from manual holdings',
            actionLabel: '+ Add',
            onAction: () => _openAddWatchDialog(context, ref),
          ),
          const SizedBox(height: 8),
          if (watch.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No watchlist symbols yet. Bookmark stocks in Discover or tap + Add.',
                  style: context.tt.bodySmall,
                ),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final sym in watch)
                  InputChip(
                    label: Text(sym),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => StockDetailScreen(symbol: sym)),
                    ),
                    onDeleted: () => ref.read(watchlistProvider.notifier).remove(sym),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  void _openHoldingSheet(BuildContext context, WidgetRef ref, {Holding? existing}) {
    final symCtrl = TextEditingController(text: existing?.symbol ?? '');
    final qtyCtrl = TextEditingController(
      text: existing != null ? existing.qty.toString() : '',
    );
    final avgCtrl = TextEditingController(
      text: existing != null ? existing.avgBuy.toStringAsFixed(2) : '',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    String? error;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  existing == null ? 'Add manual holding' : 'Edit ${existing.symbol}',
                  style: context.tt.titleLarge,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: symCtrl,
                  enabled: existing == null,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Symbol (e.g. RELIANCE)'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Quantity'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: avgCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Avg buy (₹)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  maxLength: 300,
                  decoration: const InputDecoration(labelText: 'Notes (optional)'),
                ),
                if (error != null) ...[
                  const SizedBox(height: 4),
                  Text(error!, style: TextStyle(color: context.tc.loss, fontSize: 12)),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      final sym = symCtrl.text.trim().toUpperCase();
                      final qty = double.tryParse(qtyCtrl.text.trim());
                      final avg = double.tryParse(avgCtrl.text.trim());
                      if (sym.isEmpty || qty == null || qty <= 0 || avg == null || avg <= 0) {
                        setModalState(() => error = 'Enter a valid symbol, quantity > 0, and avg buy > 0.');
                        return;
                      }
                      ref.read(holdingsProvider.notifier).upsert(
                            Holding(
                              symbol: sym,
                              qty: qty,
                              avgBuy: avg,
                              notes: notesCtrl.text.trim(),
                              updatedAt: DateTime.now().toUtc().toIso8601String(),
                            ),
                          );
                      Navigator.pop(ctx);
                    },
                    child: const Text('Save holding'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, Holding h) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove ${h.symbol}?'),
        content: const Text('This removes the holding from this device only.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              ref.read(holdingsProvider.notifier).delete(h.symbol);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Removed ${h.symbol}'),
                  action: SnackBarAction(
                    label: 'Undo',
                    onPressed: () => ref.read(holdingsProvider.notifier).upsert(h),
                  ),
                ),
              );
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  void _openAddWatchDialog(BuildContext context, WidgetRef ref) {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add to watchlist'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(hintText: 'e.g. INFY'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final s = ctrl.text.trim().toUpperCase();
              if (s.isNotEmpty) {
                ref.read(watchlistProvider.notifier).add(s);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _PortfolioIntelligenceSection extends ConsumerWidget {
  const _PortfolioIntelligenceSection({required this.summary});
  final PortfolioSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final intel = PortfolioIntelligence.evaluate(summary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'AI Portfolio Intelligence',
          subtitle: intel.healthLabel,
          actionLabel: 'Ask AI →',
          onAction: () => ref.read(navTabProvider.notifier).go(3),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(intel.headline, style: context.tt.titleSmall),
                const SizedBox(height: 4),
                Text(intel.diversificationNote, style: context.tt.bodySmall),
                const SizedBox(height: 10),
                for (final item in intel.insights.take(5)) ...[
                  const Divider(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.symbol, style: context.tt.titleSmall),
                            Text(item.summary, style: context.tt.bodySmall),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FreshnessPill(
                        label: item.statusLabel.toUpperCase(),
                        isWarning: item.isWarning,
                        isLive: !item.isWarning,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HoldingTile extends StatelessWidget {
  const _HoldingTile({
    required this.row,
    required this.masked,
    required this.onEdit,
    required this.onDelete,
  });

  final HoldingValuation row;
  final bool masked;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final tc = context.tc;
    final pnl = row.pnl;
    final color = pnl == null
        ? tc.muted
        : pnl >= 0
            ? tc.gain
            : tc.loss;

    return InkWell(
      onTap: onEdit,
      onLongPress: onDelete,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(row.holding.symbol, style: context.tt.titleSmall?.copyWith(fontSize: 15)),
                      if (row.weightPct != null) ...[
                        const SizedBox(width: 6),
                        Text(Fmt.pct(row.weightPct), style: context.tt.bodySmall),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${Fmt.qty(row.holding.qty)} × ₹${Fmt.price(row.holding.avgBuy)} avg',
                    style: context.tt.bodySmall,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  row.isPriced ? '₹${Fmt.price(row.quote!.ltp)}' : 'No LTP',
                  style: AppTheme.mono(context.tt.titleSmall!.copyWith(fontSize: 14)),
                ),
                const SizedBox(height: 2),
                Text(
                  pnl != null
                      ? '${Fmt.signedInr(pnl, masked: masked)} (${Fmt.signedPct(row.pnlPct, decimals: 1)})'
                      : '—',
                  style: AppTheme.mono(
                    context.tt.bodySmall!.copyWith(color: color, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            IconButton(
              tooltip: 'Remove ${row.holding.symbol}',
              onPressed: onDelete,
              icon: Icon(Icons.delete_outline_rounded, size: 19, color: tc.muted),
            ),
          ],
        ),
      ),
    );
  }
}
