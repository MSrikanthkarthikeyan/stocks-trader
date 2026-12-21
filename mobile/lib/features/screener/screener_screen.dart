import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/formatting/formatters.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import 'stock_detail_screen.dart';

enum _ScreenTab { nifty50, nifty100, watchlist, gainers, losers, active }

enum _SortKey { symbol, price, changePct, volume }

class ScreenerScreen extends ConsumerStatefulWidget {
  const ScreenerScreen({super.key});

  @override
  ConsumerState<ScreenerScreen> createState() => _ScreenerScreenState();
}

class _ScreenerScreenState extends ConsumerState<ScreenerScreen> {
  _ScreenTab _tab = _ScreenTab.nifty50;
  _SortKey _sort = _SortKey.changePct;
  bool _desc = true;
  String _query = '';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<MarketQuote> _rows(
    MarketState market,
    Map<String, List<String>> universes,
    List<String> watch,
  ) {
    final quotes = market.quotes;
    List<MarketQuote> base;
    switch (_tab) {
      case _ScreenTab.nifty50:
        base = (universes['nifty50'] ?? const [])
            .map((s) => quotes[s] ?? MarketQuote(symbol: s))
            .toList();
      case _ScreenTab.nifty100:
        base = (universes['nifty100'] ?? const [])
            .map((s) => quotes[s] ?? MarketQuote(symbol: s))
            .toList();
      case _ScreenTab.watchlist:
        base = watch.map((s) => quotes[s] ?? MarketQuote(symbol: s)).toList();
      case _ScreenTab.gainers:
        base = quotes.values
            .where((q) => q.ltp != null && (q.changePct ?? 0) > 0)
            .toList();
      case _ScreenTab.losers:
        base = quotes.values
            .where((q) => q.ltp != null && (q.changePct ?? 0) < 0)
            .toList();
      case _ScreenTab.active:
        base = quotes.values.where((q) => q.ltp != null && q.volume != null).toList();
    }

    final q = _query.trim().toUpperCase();
    if (q.isNotEmpty) {
      base = base.where((item) => item.symbol.contains(q)).toList();
    }

    base.sort((a, b) {
      int cmp;
      switch (_sort) {
        case _SortKey.symbol:
          cmp = a.symbol.compareTo(b.symbol);
        case _SortKey.price:
          cmp = (a.ltp ?? -1).compareTo(b.ltp ?? -1);
        case _SortKey.changePct:
          cmp = (a.changePct ?? -9999).compareTo(b.changePct ?? -9999);
        case _SortKey.volume:
          cmp = (a.volume ?? -1).compareTo(b.volume ?? -1);
      }
      return _desc ? -cmp : cmp;
    });
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final market = ref.watch(marketProvider);
    final universes = ref.watch(universesProvider).value ?? const {};
    final watch = ref.watch(watchlistProvider);
    final rows = _rows(market, universes, watch);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Discover'),
            Text(
              market.isDemo
                  ? 'Demo sample · bundled NSE universes'
                  : '${Fmt.ageLabel(market.asOf)} · delayed 1–3m',
              style: context.tt.bodySmall?.copyWith(fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sort options',
            onPressed: () => _pickSort(context),
            icon: const Icon(Icons.sort_rounded),
          ),
          IconButton(
            tooltip: 'Refresh quotes',
            onPressed: market.loading ? null : () => ref.read(marketProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search symbol (e.g. RELIANCE, TCS)',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final t in _ScreenTab.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_tabLabel(t)),
                      selected: _tab == t,
                      onSelected: (_) => setState(() {
                        _tab = t;
                        if (t == _ScreenTab.losers) {
                          _sort = _SortKey.changePct;
                          _desc = false;
                        } else if (t == _ScreenTab.gainers) {
                          _sort = _SortKey.changePct;
                          _desc = true;
                        } else if (t == _ScreenTab.active) {
                          _sort = _SortKey.volume;
                          _desc = true;
                        }
                      }),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: rows.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      EmptyStatePanel(
                        icon: Icons.filter_list_off_rounded,
                        title: _tab == _ScreenTab.watchlist
                            ? 'Watchlist is empty'
                            : 'No matching symbols',
                        subtitle: _tab == _ScreenTab.watchlist
                            ? 'Bookmark any stock from Nifty 50/100 to track it here.'
                            : 'Try another search term or refresh market quotes.',
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: rows.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, idx) {
                      final q = rows[idx];
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: QuoteRow(
                          quote: q,
                          isWatched: watch.contains(q.symbol),
                          onToggleWatch: () =>
                              ref.read(watchlistProvider.notifier).toggle(q.symbol),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => StockDetailScreen(symbol: q.symbol),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  String _tabLabel(_ScreenTab t) => switch (t) {
        _ScreenTab.nifty50 => 'Nifty 50',
        _ScreenTab.nifty100 => 'Nifty 100',
        _ScreenTab.watchlist => 'Watchlist',
        _ScreenTab.gainers => 'Gainers',
        _ScreenTab.losers => 'Losers',
        _ScreenTab.active => 'Active',
      };

  void _pickSort(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Sort screener')),
            for (final key in _SortKey.values)
              ListTile(
                title: Text(switch (key) {
                  _SortKey.symbol => 'Symbol (A–Z)',
                  _SortKey.price => 'Last price',
                  _SortKey.changePct => 'Change %',
                  _SortKey.volume => 'Volume',
                }),
                trailing: _sort == key
                    ? Icon(_desc ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded)
                    : null,
                onTap: () {
                  setState(() {
                    if (_sort == key) {
                      _desc = !_desc;
                    } else {
                      _sort = key;
                      _desc = key != _SortKey.symbol;
                    }
                  });
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }
}
