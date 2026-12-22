import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import 'stock_detail_screen.dart';

enum _ScreenTab { nifty50, nifty100, watchlist, gainers, losers, active, all }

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
  bool _searchingRemote = false;
  int _searchSeq = 0;
  Timer? _debounce;
  List<({String symbol, String name, MarketQuote? quote})>? _remoteResults;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _hydrateCurrentTab());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String raw) {
    setState(() => _query = raw);
    _debounce?.cancel();
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _remoteResults = null;
        _searchingRemote = false;
        _searchSeq++;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => _runRemoteSearch(trimmed));
  }

  Future<void> _runRemoteSearch(String query) async {
    final api = ref.read(apiClientProvider);
    if (!api.isConfigured) return;
    final seq = ++_searchSeq;
    setState(() => _searchingRemote = true);
    try {
      final hits = await api.searchInstruments(query, limit: 20, hydrate: true);
      if (!mounted || seq != _searchSeq) return;
      final hydratedQuotes = hits.map((h) => h.quote).whereType<MarketQuote>().toList();
      if (hydratedQuotes.isNotEmpty) {
        ref.read(marketProvider.notifier).mergeQuotes(hydratedQuotes);
      }
      setState(() {
        _remoteResults = hits;
        _searchingRemote = false;
      });
    } catch (_) {
      if (!mounted || seq != _searchSeq) return;
      setState(() => _searchingRemote = false);
    }
  }

  void _hydrateCurrentTab() {
    final market = ref.read(marketProvider);
    if (market.isDemo) return;
    final universes = ref.read(universesProvider).value ?? const {};
    final watch = ref.read(watchlistProvider);
    List<String> target = const [];
    switch (_tab) {
      case _ScreenTab.nifty50:
        target = universes['nifty50'] ?? const [];
      case _ScreenTab.nifty100:
        target = universes['nifty100'] ?? const [];
      case _ScreenTab.watchlist:
        target = watch;
      default:
        return;
    }
    final missing = target.where((s) => market.quotes[s]?.ltp == null).take(12).toList();
    if (missing.isNotEmpty) {
      ref.read(marketProvider.notifier).hydrateMissing(missing);
    }
  }

  List<MarketQuote> _rows(
    MarketState market,
    Map<String, List<String>> universes,
    List<String> watch,
  ) {
    final quotes = market.quotes;
    final q = _query.trim().toUpperCase();

    if (q.isNotEmpty && _remoteResults != null) {
      return _remoteResults!
          .map((h) => quotes[h.symbol] ?? h.quote ?? MarketQuote(symbol: h.symbol))
          .toList();
    }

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
            .where((item) => item.ltp != null && (item.changePct ?? 0) > 0)
            .toList();
      case _ScreenTab.losers:
        base = quotes.values
            .where((item) => item.ltp != null && (item.changePct ?? 0) < 0)
            .toList();
      case _ScreenTab.active:
        base = quotes.values.where((item) => item.ltp != null && item.volume != null).toList();
      case _ScreenTab.all:
        final allSyms = <String>{
          ...?(universes['nifty100']),
          ...?(universes['nifty50']),
          ...quotes.keys,
        };
        base = allSyms.map((s) => quotes[s] ?? MarketQuote(symbol: s)).toList();
    }

    if (q.isNotEmpty) {
      base = base.where((item) => item.symbol.contains(q)).toList();
      if (base.isEmpty && RegExp(r'^[A-Z0-9&._-]{2,20}$').hasMatch(q)) {
        base = [quotes[q] ?? MarketQuote(symbol: q)];
      }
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
    final pricedCount = rows.where((r) => r.ltp != null).length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Discover'),
            Text(
              market.isDemo
                  ? 'Demo sample · $pricedCount/${rows.length} priced'
                  : '$pricedCount/${rows.length} priced · delayed 1–3m',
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
            tooltip: 'Refresh missing quotes',
            onPressed: market.loading
                ? null
                : () {
                    final missing = rows.where((r) => r.ltp == null).map((r) => r.symbol).take(12).toList();
                    if (missing.isNotEmpty) {
                      ref.read(marketProvider.notifier).hydrateMissing(missing);
                    } else {
                      ref.read(marketProvider.notifier).refresh();
                    }
                  },
            icon: market.loading || _searchingRemote
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search NSE symbol or name (e.g. zomato, icici)',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchCtrl.clear();
                          _onSearchChanged('');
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
                      onSelected: (_) {
                        setState(() {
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
                        });
                        _hydrateCurrentTab();
                      },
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
                            ? 'Bookmark any stock from Discover to track it here.'
                            : 'Try another symbol or company name (e.g. RELIANCE, zomato, HAL).',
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
        _ScreenTab.all => 'All',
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
