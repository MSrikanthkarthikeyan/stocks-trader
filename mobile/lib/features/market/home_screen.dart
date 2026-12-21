import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/formatting/formatters.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../screener/stock_detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _autoRefreshed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_autoRefreshed || !mounted) return;
      _autoRefreshed = true;
      final prefs = ref.read(appPrefsProvider);
      final market = ref.read(marketProvider);
      if (prefs.apiBaseUrl.isNotEmpty &&
          !market.isDemo &&
          market.quotes.isEmpty &&
          !market.loading) {
        ref.read(marketProvider.notifier).refresh();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final market = ref.watch(marketProvider);
    final summary = ref.watch(portfolioSummaryProvider);
    final prefs = ref.watch(appPrefsProvider);
    final risk = ref.watch(riskSettingsProvider);
    final trades = ref.watch(paperTradesProvider);
    final watch = ref.watch(watchlistProvider);
    final session = Fmt.marketSession();
    final tc = context.tc;

    final openRisk = trades.fold<double>(0, (s, t) => s + t.openRisk);
    final movers = market.quotes.values
        .where((q) => q.ltp != null && q.changePct != null)
        .toList()
      ..sort((a, b) => (b.changePct!.abs()).compareTo(a.changePct!.abs()));

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('TradeCore'),
                const SizedBox(width: 8),
                FreshnessPill(
                  label: market.isDemo
                      ? 'DEMO'
                      : market.stale
                          ? 'STALE'
                          : 'DELAYED',
                  isDemo: market.isDemo,
                  isWarning: !market.isDemo && market.stale,
                  isLive: !market.isDemo && !market.stale,
                ),
              ],
            ),
            Text(
              '${session.label} · ${Fmt.istTime(DateTime.now().toUtc())}',
              style: context.tt.bodySmall?.copyWith(fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: prefs.privacyMasked ? 'Show amounts' : 'Mask amounts',
            onPressed: () => ref.read(appPrefsProvider.notifier).togglePrivacyMask(),
            icon: Icon(
              prefs.privacyMasked
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Refresh quotes',
            onPressed: market.loading ? null : () => ref.read(marketProvider.notifier).refresh(),
            icon: market.loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(marketProvider.notifier).refresh(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            if (market.isDemo)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: BannerNotice(
                  title: 'Demo educational fixtures active',
                  body:
                      'Displayed quotes are static illustrative samples, not live NSE prices. Connect a backend in Settings or disable demo mode.',
                  icon: Icons.science_outlined,
                  trailing: TextButton(
                    onPressed: () => ref.read(marketProvider.notifier).clearDemoFixtures(),
                    child: const Text('Clear'),
                  ),
                ),
              )
            else if (market.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: BannerNotice(
                  title: 'Feed status',
                  body: market.error!,
                  isWarning: true,
                  icon: Icons.cloud_off_rounded,
                  trailing: TextButton(
                    onPressed: () => ref.read(marketProvider.notifier).loadDemoFixtures(),
                    child: const Text('Demo'),
                  ),
                ),
              ),

            // Indices strip
            if (market.indices.isNotEmpty) ...[
              SectionHeader(
                title: 'Market pulse',
                subtitle: Fmt.ageLabel(market.asOf),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < market.indices.length && i < 2; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(child: _IndexCard(quote: market.indices[i])),
                  ],
                ],
              ),
              const SizedBox(height: 16),
            ],

            // Breadth + Session grid
            Row(
              children: [
                Expanded(
                  child: MetricTile(
                    label: 'Tracked breadth',
                    value: market.breadth != null && market.breadth!.tracked > 0
                        ? '▲ ${market.breadth!.advances} / ▼ ${market.breadth!.declines}'
                        : '—',
                    footnote: market.breadth != null && market.breadth!.tracked > 0
                        ? 'adv / dec · ${market.breadth!.tracked} cached'
                        : 'Cache empty',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MetricTile(
                    label: 'Paper risk used',
                    value: Fmt.inr(openRisk, masked: prefs.privacyMasked, whole: true),
                    footnote: 'Cap ${Fmt.inr(risk.risk, masked: prefs.privacyMasked, whole: true)}',
                    valueColor: openRisk > risk.risk * 0.8 ? tc.warning : tc.gain,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Portfolio snapshot card
            SectionHeader(
              title: 'Your portfolio',
              subtitle: summary.totalCount == 0
                  ? 'Manual holdings · local only'
                  : '${summary.pricedCount}/${summary.totalCount} priced · delayed',
              actionLabel: 'Open →',
              onAction: () => ref.read(navTabProvider.notifier).go(2),
            ),
            const SizedBox(height: 8),
            if (summary.totalCount == 0)
              EmptyStatePanel(
                icon: Icons.account_balance_wallet_outlined,
                title: 'No holdings added yet',
                subtitle: 'Add manual positions to monitor allocation, cost basis, and MTM locally.',
                actionLabel: 'Add holding',
                onAction: () => ref.read(navTabProvider.notifier).go(2),
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('INVESTED', style: context.tt.labelSmall),
                                const SizedBox(height: 2),
                                Text(
                                  Fmt.inr(summary.invested, masked: prefs.privacyMasked),
                                  style: AppTheme.mono(context.tt.titleMedium!),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('UNREALIZED MTM', style: context.tt.labelSmall),
                                const SizedBox(height: 2),
                                Text(
                                  summary.isComplete
                                      ? Fmt.signedInr(summary.mtm, masked: prefs.privacyMasked)
                                      : 'Partial (${summary.pricedCount}/${summary.totalCount})',
                                  style: AppTheme.mono(
                                    context.tt.titleMedium!.copyWith(
                                      color: !summary.isComplete
                                          ? tc.muted
                                          : (summary.mtm ?? 0) >= 0
                                              ? tc.gain
                                              : tc.loss,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (summary.isComplete && summary.rows.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        AllocationBar(rows: summary.rows),
                      ],
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),

            // Movers
            SectionHeader(
              title: 'Tracked movers',
              subtitle: market.isDemo
                  ? 'Demo sample · not live'
                  : 'Derived from cached quotes · delayed 1–3m',
              actionLabel: 'Screener →',
              onAction: () => ref.read(navTabProvider.notifier).go(1),
            ),
            const SizedBox(height: 8),
            if (movers.isEmpty)
              EmptyStatePanel(
                icon: Icons.query_stats_rounded,
                title: 'No cached quotes yet',
                subtitle: 'Pull to refresh when connected to your backend, or load Demo fixtures.',
                actionLabel: 'Load Demo fixtures',
                onAction: () => ref.read(marketProvider.notifier).loadDemoFixtures(),
              )
            else
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < movers.length && i < 6; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      QuoteRow(
                        quote: movers[i],
                        isWatched: watch.contains(movers[i].symbol),
                        onToggleWatch: () =>
                            ref.read(watchlistProvider.notifier).toggle(movers[i].symbol),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => StockDetailScreen(symbol: movers[i].symbol),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 14),
            Text(
              'NSE data delayed 1–3 minutes · Research & paper trading only · Not investment advice.',
              style: context.tt.bodySmall?.copyWith(fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _IndexCard extends StatelessWidget {
  const _IndexCard({required this.quote});
  final MarketQuote quote;

  @override
  Widget build(BuildContext context) {
    final tc = context.tc;
    final pct = quote.changePct ?? 0;
    final color = pct > 0
        ? tc.gain
        : pct < 0
            ? tc.loss
            : tc.muted;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(quote.symbol, style: context.tt.labelSmall, overflow: TextOverflow.ellipsis),
                ),
                Text('NSE', style: context.tt.labelSmall?.copyWith(fontSize: 10)),
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                quote.ltp != null ? Fmt.price(quote.ltp) : '—',
                style: AppTheme.mono(context.tt.titleLarge!),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              quote.changePct != null
                  ? '${pct > 0 ? '▲ ' : pct < 0 ? '▼ ' : ''}${Fmt.signedPct(quote.changePct)}'
                  : '—',
              style: AppTheme.mono(
                context.tt.bodySmall!.copyWith(color: color, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
