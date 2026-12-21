import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../network/api_client.dart';
import '../storage/local_db.dart';

final localDbProvider = Provider<LocalDb>((ref) {
  throw UnimplementedError('localDbProvider must be overridden in main()');
});

class AppPrefsState {
  const AppPrefsState({
    required this.themeMode,
    required this.onboardingDone,
    required this.privacyMasked,
    required this.apiBaseUrl,
    required this.policyMode,
    required this.demoModeEnabled,
  });

  final ThemeMode themeMode;
  final bool onboardingDone;
  final bool privacyMasked;
  final String apiBaseUrl;
  final DataPolicyMode policyMode;
  final bool demoModeEnabled;

  AppPrefsState copyWith({
    ThemeMode? themeMode,
    bool? onboardingDone,
    bool? privacyMasked,
    String? apiBaseUrl,
    DataPolicyMode? policyMode,
    bool? demoModeEnabled,
  }) =>
      AppPrefsState(
        themeMode: themeMode ?? this.themeMode,
        onboardingDone: onboardingDone ?? this.onboardingDone,
        privacyMasked: privacyMasked ?? this.privacyMasked,
        apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
        policyMode: policyMode ?? this.policyMode,
        demoModeEnabled: demoModeEnabled ?? this.demoModeEnabled,
      );
}

class AppPrefsController extends Notifier<AppPrefsState> {
  @override
  AppPrefsState build() {
    final db = ref.read(localDbProvider);
    final rawTheme = db.getPref('theme_mode') ?? 'system';
    final theme = switch (rawTheme) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    final savedUrl = db.getPref('api_base_url');
    return AppPrefsState(
      themeMode: theme,
      onboardingDone: db.getPref('onboarding_done') == 'true',
      privacyMasked: db.getPref('privacy_masked') == 'true',
      apiBaseUrl: savedUrl ?? AppConfig.defaultApiBaseUrl,
      policyMode: DataPolicyMode.fromString(
        db.getPref('policy_mode') ?? AppConfig.defaultDataPolicy.id,
      ),
      demoModeEnabled: db.getPref('demo_mode') == 'true',
    );
  }

  void setThemeMode(ThemeMode mode) {
    final db = ref.read(localDbProvider);
    db.setPref('theme_mode', mode.name);
    state = state.copyWith(themeMode: mode);
  }

  void completeOnboarding() {
    ref.read(localDbProvider).setPref('onboarding_done', 'true');
    state = state.copyWith(onboardingDone: true);
  }

  void togglePrivacyMask() {
    final next = !state.privacyMasked;
    ref.read(localDbProvider).setPref('privacy_masked', next.toString());
    state = state.copyWith(privacyMasked: next);
  }

  void setApiBaseUrl(String url) {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    ref.read(localDbProvider).setPref('api_base_url', cleaned);
    state = state.copyWith(apiBaseUrl: cleaned);
  }

  void setPolicyMode(DataPolicyMode mode) {
    ref.read(localDbProvider).setPref('policy_mode', mode.id);
    state = state.copyWith(policyMode: mode);
  }

  void setDemoMode(bool enabled) {
    ref.read(localDbProvider).setPref('demo_mode', enabled.toString());
    state = state.copyWith(demoModeEnabled: enabled);
  }
}

final appPrefsProvider =
    NotifierProvider<AppPrefsController, AppPrefsState>(AppPrefsController.new);

final apiClientProvider = Provider<ApiClient>((ref) {
  final url = ref.watch(appPrefsProvider.select((s) => s.apiBaseUrl));
  final client = ApiClient(baseUrl: url);
  ref.onDispose(client.dispose);
  return client;
});

final universesProvider = FutureProvider<Map<String, List<String>>>((ref) async {
  Future<List<String>> loadAsset(String path) async {
    final raw = await rootBundle.loadString(path);
    final list = jsonDecode(raw) as List;
    return list.map((e) => e.toString().toUpperCase()).toList();
  }

  final n50 = await loadAsset('assets/universes/nifty50.json');
  final n100 = await loadAsset('assets/universes/nifty100.json');
  return {'nifty50': n50, 'nifty100': n100};
});

class MarketState {
  const MarketState({
    this.loading = false,
    this.indices = const [],
    this.quotes = const {},
    this.breadth,
    this.status,
    this.asOf,
    this.stale = true,
    this.error,
    this.isDemo = false,
  });

  final bool loading;
  final List<MarketQuote> indices;
  final Map<String, MarketQuote> quotes;
  final MarketBreadth? breadth;
  final BackendStatus? status;
  final String? asOf;
  final bool stale;
  final String? error;
  final bool isDemo;

  MarketState copyWith({
    bool? loading,
    List<MarketQuote>? indices,
    Map<String, MarketQuote>? quotes,
    MarketBreadth? breadth,
    BackendStatus? status,
    String? asOf,
    bool? stale,
    String? error,
    bool clearError = false,
    bool? isDemo,
  }) =>
      MarketState(
        loading: loading ?? this.loading,
        indices: indices ?? this.indices,
        quotes: quotes ?? this.quotes,
        breadth: breadth ?? this.breadth,
        status: status ?? this.status,
        asOf: asOf ?? this.asOf,
        stale: stale ?? this.stale,
        error: clearError ? null : (error ?? this.error),
        isDemo: isDemo ?? this.isDemo,
      );
}

class MarketController extends Notifier<MarketState> {
  @override
  MarketState build() {
    final db = ref.read(localDbProvider);
    final cached = db.loadCachedQuotes();
    final demoOn = ref.read(appPrefsProvider).demoModeEnabled;
    if (cached.isNotEmpty) {
      return MarketState(
        quotes: cached,
        breadth: MarketBreadth.fromQuotes(cached.values.toList(), stale: true),
        stale: true,
        isDemo: cached.values.every((q) => q.isDemo),
      );
    }
    if (demoOn) {
      return _demoState();
    }
    return const MarketState(stale: true);
  }

  MarketState _demoState() {
    final stamp = '2026-12-18T10:00:00Z';
    const sample = <({String s, double ltp, double chg, double pct, double vol})>[
      (s: 'RELIANCE', ltp: 1342.80, chg: 18.40, pct: 1.39, vol: 6842100),
      (s: 'TCS', ltp: 3912.50, chg: -24.10, pct: -0.61, vol: 2145300),
      (s: 'HDFCBANK', ltp: 1764.25, chg: 12.75, pct: 0.73, vol: 11420000),
      (s: 'INFY', ltp: 1886.40, chg: 29.90, pct: 1.61, vol: 7420800),
      (s: 'ICICIBANK', ltp: 1298.60, chg: 9.20, pct: 0.71, vol: 8912400),
      (s: 'SBIN', ltp: 846.15, chg: -6.45, pct: -0.76, vol: 14210500),
      (s: 'BHARTIARTL', ltp: 1618.90, chg: 22.30, pct: 1.40, vol: 4321000),
      (s: 'ITC', ltp: 472.30, chg: 3.10, pct: 0.66, vol: 9812300),
      (s: 'LT', ltp: 3648.00, chg: -18.50, pct: -0.50, vol: 1824500),
      (s: 'AXISBANK', ltp: 1172.45, chg: 15.80, pct: 1.37, vol: 6254100),
      (s: 'KOTAKBANK', ltp: 1814.70, chg: -9.30, pct: -0.51, vol: 3421800),
      (s: 'SUNPHARMA', ltp: 1828.50, chg: 34.20, pct: 1.91, vol: 2987400),
      (s: 'MARUTI', ltp: 11482.00, chg: -95.00, pct: -0.82, vol: 412300),
      (s: 'WIPRO', ltp: 304.80, chg: 4.15, pct: 1.38, vol: 8145000),
      (s: 'NTPC', ltp: 378.40, chg: -2.60, pct: -0.68, vol: 12054000),
    ];
    final map = <String, MarketQuote>{};
    for (final r in sample) {
      final prev = r.ltp - r.chg;
      map[r.s] = MarketQuote(
        symbol: r.s,
        ltp: r.ltp,
        change: r.chg,
        changePct: r.pct,
        volume: r.vol,
        open: prev + r.chg * 0.25,
        high: (r.ltp > prev ? r.ltp : prev) + (r.ltp * 0.008),
        low: (r.ltp < prev ? r.ltp : prev) - (r.ltp * 0.007),
        prevClose: prev,
        asOf: stamp,
        isDemo: true,
      );
    }
    return MarketState(
      indices: [
        MarketQuote(
          symbol: 'NIFTY 50',
          ltp: 24312.45,
          change: 142.80,
          changePct: 0.59,
          asOf: stamp,
          isDemo: true,
        ),
        MarketQuote(
          symbol: 'NIFTY BANK',
          ltp: 52184.10,
          change: 288.45,
          changePct: 0.56,
          asOf: stamp,
          isDemo: true,
        ),
      ],
      quotes: map,
      breadth: MarketBreadth.fromQuotes(map.values.toList(), asOf: stamp, stale: true),
      asOf: stamp,
      stale: true,
      isDemo: true,
      error: 'Demo educational fixture active (not live market data).',
    );
  }

  void loadDemoFixtures() {
    ref.read(appPrefsProvider.notifier).setDemoMode(true);
    state = _demoState();
  }

  void clearDemoFixtures() {
    ref.read(appPrefsProvider.notifier).setDemoMode(false);
    final cached = ref.read(localDbProvider).loadCachedQuotes();
    final liveOnly = Map<String, MarketQuote>.fromEntries(
      cached.entries.where((e) => !e.value.isDemo),
    );
    state = MarketState(
      quotes: liveOnly,
      breadth: MarketBreadth.fromQuotes(liveOnly.values.toList(), stale: true),
      stale: true,
      isDemo: false,
    );
  }

  final Set<String> _hydrating = {};

  void mergeQuotes(List<MarketQuote> incoming, {String? asOf}) {
    if (incoming.isEmpty) return;
    final db = ref.read(localDbProvider);
    final merged = Map<String, MarketQuote>.from(state.isDemo ? {} : state.quotes);
    for (final q in incoming) {
      if (q.symbol.isNotEmpty) merged[q.symbol] = q;
    }
    db.saveQuotes(incoming);
    state = state.copyWith(
      quotes: merged,
      breadth: MarketBreadth.fromQuotes(merged.values.toList(), asOf: asOf ?? state.asOf, stale: false),
      asOf: asOf ?? state.asOf,
      isDemo: false,
    );
  }

  /// Progressively hydrates missing quotes for visible symbols in bounded batches.
  Future<void> hydrateMissing(List<String> symbols) async {
    final api = ref.read(apiClientProvider);
    if (!api.isConfigured || state.isDemo) return;
    final missing = symbols
        .map((s) => s.trim().toUpperCase())
        .where((s) => s.isNotEmpty && state.quotes[s]?.ltp == null && !_hydrating.contains(s))
        .take(12)
        .toList();
    if (missing.isEmpty) return;
    _hydrating.addAll(missing);
    try {
      final res = await api.fetchV2Quotes(missing, hydrate: true);
      if (res.quotes.isNotEmpty) {
        mergeQuotes(res.quotes, asOf: res.asOf);
      }
    } catch (_) {
      // Keep UI honest with missing placeholders on transient provider errors.
    } finally {
      _hydrating.removeAll(missing);
    }
  }

  Future<void> refresh() async {
    if (state.loading) return;
    final api = ref.read(apiClientProvider);
    final db = ref.read(localDbProvider);
    if (!api.isConfigured) {
      state = state.copyWith(
        error: 'No backend endpoint configured. Set API URL in Settings or enable Demo fixtures.',
        stale: true,
      );
      return;
    }
    state = state.copyWith(loading: true, clearError: true);
    try {
      final quoteRes = await api.fetchQuotes();
      BackendStatus? status;
      List<MarketQuote> indices = state.indices;
      MarketBreadth? breadth;

      await Future.wait([
        () async {
          try {
            status = await api.fetchStatus();
          } catch (_) {}
        }(),
        () async {
          try {
            indices = await api.fetchOverviewIndices();
          } catch (_) {}
        }(),
        () async {
          try {
            breadth = await api.fetchBreadth();
          } catch (_) {}
        }(),
      ]);

      breadth ??= MarketBreadth.fromQuotes(
        quoteRes.quotes,
        asOf: quoteRes.asOf,
        stale: quoteRes.stale,
      );
      final merged = Map<String, MarketQuote>.from(state.isDemo ? {} : state.quotes);
      for (final q in quoteRes.quotes) {
        if (q.symbol.isNotEmpty) merged[q.symbol] = q;
      }
      if (quoteRes.quotes.isNotEmpty) {
        db.saveQuotes(quoteRes.quotes);
      }
      state = state.copyWith(
        loading: false,
        status: status,
        indices: indices,
        quotes: merged,
        breadth: breadth,
        asOf: quoteRes.asOf ?? status?.quoteCacheAsOf,
        stale: quoteRes.stale,
        isDemo: false,
        error: quoteRes.lastError,
        clearError: quoteRes.lastError == null,
      );
    } on ApiException catch (e) {
      state = state.copyWith(
        loading: false,
        stale: true,
        error: e.message,
      );
    } catch (e) {
      state = state.copyWith(
        loading: false,
        stale: true,
        error: 'Failed to refresh market data: $e',
      );
    } finally {
      if (state.loading) {
        state = state.copyWith(loading: false);
      }
    }
  }
}

final marketProvider =
    NotifierProvider<MarketController, MarketState>(MarketController.new);

class PortfolioController extends Notifier<List<Holding>> {
  @override
  List<Holding> build() => ref.read(localDbProvider).getHoldings();

  void upsert(Holding h) {
    final db = ref.read(localDbProvider);
    db.upsertHolding(h);
    state = db.getHoldings();
  }

  void delete(String symbol) {
    final db = ref.read(localDbProvider);
    db.deleteHolding(symbol);
    state = db.getHoldings();
  }

  void reload() => state = ref.read(localDbProvider).getHoldings();
}

final holdingsProvider =
    NotifierProvider<PortfolioController, List<Holding>>(PortfolioController.new);

final portfolioSummaryProvider = Provider<PortfolioSummary>((ref) {
  final holdings = ref.watch(holdingsProvider);
  final quotes = ref.watch(marketProvider.select((m) => m.quotes));
  return PortfolioSummary.compute(holdings, quotes);
});

class WatchlistController extends Notifier<List<String>> {
  @override
  List<String> build() => ref.read(localDbProvider).getWatchlist();

  bool toggle(String symbol) {
    final sym = symbol.trim().toUpperCase();
    final db = ref.read(localDbProvider);
    if (state.contains(sym)) {
      db.removeWatchlist(sym);
      state = db.getWatchlist();
      return false;
    } else {
      db.addWatchlist(sym);
      state = db.getWatchlist();
      return true;
    }
  }

  bool add(String symbol) {
    final db = ref.read(localDbProvider);
    final added = db.addWatchlist(symbol);
    state = db.getWatchlist();
    return added;
  }

  void remove(String symbol) {
    final db = ref.read(localDbProvider);
    db.removeWatchlist(symbol);
    state = db.getWatchlist();
  }

  void reload() => state = ref.read(localDbProvider).getWatchlist();
}

final watchlistProvider =
    NotifierProvider<WatchlistController, List<String>>(WatchlistController.new);

class RiskSettingsController extends Notifier<RiskSettings> {
  @override
  RiskSettings build() => ref.read(localDbProvider).getRiskSettings();

  void save(RiskSettings s) {
    ref.read(localDbProvider).setRiskSettings(s);
    state = s;
  }

  void reload() => state = ref.read(localDbProvider).getRiskSettings();
}

final riskSettingsProvider =
    NotifierProvider<RiskSettingsController, RiskSettings>(RiskSettingsController.new);

class PaperTradesController extends Notifier<List<PaperTrade>> {
  @override
  List<PaperTrade> build() => ref.read(localDbProvider).getTrades();

  PaperTrade create({
    required String symbol,
    required String direction,
    required double entry,
    required double stop,
    double? target,
    String notes = '',
  }) {
    final db = ref.read(localDbProvider);
    final t = db.createPaperTrade(
      symbol: symbol,
      direction: direction,
      entry: entry,
      stop: stop,
      target: target,
      notes: notes,
    );
    state = db.getTrades();
    return t;
  }

  PaperTrade close(int id, double exitPrice) {
    final db = ref.read(localDbProvider);
    final t = db.closePaperTrade(id, exitPrice);
    state = db.getTrades();
    return t;
  }

  void delete(int id) {
    final db = ref.read(localDbProvider);
    db.deletePaperTrade(id);
    state = db.getTrades();
  }

  void reload() => state = ref.read(localDbProvider).getTrades();
}

final paperTradesProvider =
    NotifierProvider<PaperTradesController, List<PaperTrade>>(PaperTradesController.new);

class ResearchState {
  const ResearchState({
    this.loading = false,
    this.signals = const [],
    this.configured = false,
    this.asOf,
    this.error,
    this.asking = false,
    this.lastAnswer,
    this.lastTools = const [],
    this.lastModel,
    this.history = const [],
  });

  final bool loading;
  final List<SignalCard> signals;
  final bool configured;
  final String? asOf;
  final String? error;
  final bool asking;
  final String? lastAnswer;
  final List<String> lastTools;
  final String? lastModel;
  final List<ResearchHistoryItem> history;

  ResearchState copyWith({
    bool? loading,
    List<SignalCard>? signals,
    bool? configured,
    String? asOf,
    String? error,
    bool clearError = false,
    bool? asking,
    String? lastAnswer,
    List<String>? lastTools,
    String? lastModel,
    List<ResearchHistoryItem>? history,
  }) =>
      ResearchState(
        loading: loading ?? this.loading,
        signals: signals ?? this.signals,
        configured: configured ?? this.configured,
        asOf: asOf ?? this.asOf,
        error: clearError ? null : (error ?? this.error),
        asking: asking ?? this.asking,
        lastAnswer: lastAnswer ?? this.lastAnswer,
        lastTools: lastTools ?? this.lastTools,
        lastModel: lastModel ?? this.lastModel,
        history: history ?? this.history,
      );
}

class ResearchController extends Notifier<ResearchState> {
  @override
  ResearchState build() => ResearchState(
        history: ref.read(localDbProvider).getResearchHistory(),
      );

  Future<void> loadSignals() async {
    final api = ref.read(apiClientProvider);
    if (!api.isConfigured) {
      state = state.copyWith(
        error: 'Backend not configured. Research workspace remains available offline for local notes & CSV analysis.',
      );
      return;
    }
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await api.fetchSignals();
      state = state.copyWith(
        loading: false,
        signals: res.signals,
        configured: res.configured,
        asOf: res.asOf,
      );
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
    }
  }

  Future<void> ask(
    String question, {
    String? symbol,
    Map<String, dynamic>? portfolioContext,
  }) async {
    final trimmed = question.trim();
    if (trimmed.length < 3) return;
    final api = ref.read(apiClientProvider);
    if (!api.isConfigured) {
      state = state.copyWith(
        error: 'Configure your HTTPS backend endpoint in Settings to ask the AI assistant.',
      );
      return;
    }
    state = state.copyWith(asking: true, clearError: true);
    try {
      final recent = state.history.take(2).expand((h) => [
            {'role': 'user', 'text': h.question},
            {'role': 'assistant', 'text': h.answer},
          ]).toList();
      final res = await api.askAssistant(
        trimmed,
        symbol: symbol,
        history: recent.isEmpty ? null : recent,
        portfolioContext: portfolioContext,
      );
      final db = ref.read(localDbProvider);
      db.addResearchHistory(
        question: trimmed,
        answer: res.answer,
        toolsUsed: res.toolsUsed,
        model: res.model,
      );
      state = state.copyWith(
        asking: false,
        lastAnswer: res.answer,
        lastTools: res.toolsUsed,
        lastModel: res.model,
        history: db.getResearchHistory(),
      );
    } on ApiException catch (e) {
      state = state.copyWith(asking: false, error: e.message);
    }
  }

  void clearHistory() {
    ref.read(localDbProvider).clearResearchHistory();
    state = state.copyWith(history: const []);
  }
}

final researchProvider =
    NotifierProvider<ResearchController, ResearchState>(ResearchController.new);

final navTabProvider = NotifierProvider<NavTabController, int>(NavTabController.new);

class NavTabController extends Notifier<int> {
  @override
  int build() => 0;
  void go(int idx) => state = idx;
}

class AiHoldingAssessment {
  const AiHoldingAssessment({
    required this.symbol,
    required this.signalOrOutlook,
    required this.rationale,
    required this.risks,
    required this.horizon,
    this.sources = const [],
  });

  final String symbol;
  final String signalOrOutlook;
  final String rationale;
  final String risks;
  final String horizon;
  final List<String> sources;

  factory AiHoldingAssessment.fromJson(Map<String, dynamic> j) => AiHoldingAssessment(
        symbol: (j['symbol'] ?? '').toString().toUpperCase(),
        signalOrOutlook: (j['signal_or_outlook'] ?? 'Insufficient Data').toString(),
        rationale: (j['rationale'] ?? '').toString(),
        risks: (j['risks'] ?? '').toString(),
        horizon: (j['horizon'] ?? '').toString(),
        sources: ((j['sources'] as List?) ?? const []).map((e) => e.toString()).toList(),
      );

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'signal_or_outlook': signalOrOutlook,
        'rationale': rationale,
        'risks': risks,
        'horizon': horizon,
        'sources': sources,
      };
}

class PortfolioAiState {
  const PortfolioAiState({
    this.loading = false,
    this.summary,
    this.assessments = const [],
    this.model,
    this.dataAsOf,
    this.fetchedAt,
    this.fingerprint,
    this.error,
    this.isCached = false,
  });

  final bool loading;
  final String? summary;
  final List<AiHoldingAssessment> assessments;
  final String? model;
  final String? dataAsOf;
  final DateTime? fetchedAt;
  final String? fingerprint;
  final String? error;
  final bool isCached;

  PortfolioAiState copyWith({
    bool? loading,
    String? summary,
    List<AiHoldingAssessment>? assessments,
    String? model,
    String? dataAsOf,
    DateTime? fetchedAt,
    String? fingerprint,
    String? error,
    bool clearError = false,
    bool? isCached,
  }) =>
      PortfolioAiState(
        loading: loading ?? this.loading,
        summary: summary ?? this.summary,
        assessments: assessments ?? this.assessments,
        model: model ?? this.model,
        dataAsOf: dataAsOf ?? this.dataAsOf,
        fetchedAt: fetchedAt ?? this.fetchedAt,
        fingerprint: fingerprint ?? this.fingerprint,
        error: clearError ? null : (error ?? this.error),
        isCached: isCached ?? this.isCached,
      );
}

class PortfolioAiController extends Notifier<PortfolioAiState> {
  static const _prefKey = 'last_portfolio_ai_json';
  static const _ttl = Duration(minutes: 10);

  @override
  PortfolioAiState build() {
    final raw = ref.read(localDbProvider).getPref(_prefKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final d = jsonDecode(raw) as Map<String, dynamic>;
        final rawList = (d['holdings'] as List?) ?? const [];
        return PortfolioAiState(
          summary: d['portfolio_summary']?.toString(),
          assessments: rawList
              .whereType<Map<String, dynamic>>()
              .map(AiHoldingAssessment.fromJson)
              .toList(),
          model: d['model']?.toString(),
          dataAsOf: d['data_as_of']?.toString(),
          fetchedAt: DateTime.tryParse((d['fetched_at'] ?? '').toString()),
          fingerprint: d['fingerprint']?.toString(),
          isCached: true,
        );
      } catch (_) {}
    }
    return const PortfolioAiState();
  }

  static String computeFingerprint(PortfolioSummary summary) {
    final parts = summary.rows
        .map((r) =>
            '${r.holding.symbol}:${r.holding.qty.toStringAsFixed(2)}:${r.holding.avgBuy.toStringAsFixed(2)}:${r.quote?.ltp?.toStringAsFixed(1) ?? 'NA'}')
        .toList()
      ..sort();
    return parts.join('|');
  }

  Future<void> analyze(PortfolioSummary summary, {bool force = false}) async {
    if (state.loading || summary.rows.isEmpty) return;
    final fp = computeFingerprint(summary);
    final fresh = state.fingerprint == fp &&
        state.fetchedAt != null &&
        DateTime.now().toUtc().difference(state.fetchedAt!) < _ttl &&
        state.assessments.isNotEmpty;
    if (!force && fresh) return;

    final api = ref.read(apiClientProvider);
    if (!api.isConfigured) {
      state = state.copyWith(
        error: 'Configure an HTTPS backend endpoint in Settings for live Gemini analysis.',
      );
      return;
    }

    final mode = ref.read(appPrefsProvider).policyMode.id;
    final payload = summary.rows
        .take(25)
        .map((r) => {
              'symbol': r.holding.symbol,
              'qty': r.holding.qty,
              'avg_buy': r.holding.avgBuy,
              'ltp': r.quote?.ltp,
              'change_pct': r.quote?.changePct,
              'pnl_pct': r.pnlPct != null ? double.parse(r.pnlPct!.toStringAsFixed(2)) : null,
              'weight_pct':
                  r.weightPct != null ? double.parse(r.weightPct!.toStringAsFixed(1)) : null,
            })
        .toList();

    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await api.analyzePortfolio(payload, mode: mode);
      final rawList = (res['holdings'] as List?) ?? const [];
      final assessments = rawList
          .whereType<Map<String, dynamic>>()
          .map(AiHoldingAssessment.fromJson)
          .toList();
      final now = DateTime.now().toUtc();
      final saved = {
        ...res,
        'fetched_at': now.toIso8601String(),
        'fingerprint': fp,
      };
      ref.read(localDbProvider).setPref(_prefKey, jsonEncode(saved));
      state = PortfolioAiState(
        loading: false,
        summary: res['portfolio_summary']?.toString(),
        assessments: assessments,
        model: res['model']?.toString(),
        dataAsOf: res['data_as_of']?.toString(),
        fetchedAt: now,
        fingerprint: fp,
        isCached: false,
      );
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message, isCached: state.assessments.isNotEmpty);
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: 'AI analysis unavailable: $e',
        isCached: state.assessments.isNotEmpty,
      );
    }
  }
}

final portfolioAiProvider =
    NotifierProvider<PortfolioAiController, PortfolioAiState>(PortfolioAiController.new);
