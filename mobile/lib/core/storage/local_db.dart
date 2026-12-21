import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';
import '../models/models.dart';

class ImportPreview {
  const ImportPreview({
    required this.newHoldings,
    required this.duplicateHoldings,
    required this.newWatchlist,
    required this.duplicateWatchlist,
    required this.newTrades,
    required this.holdings,
    required this.watchlist,
    required this.trades,
    this.risk,
  });

  final int newHoldings;
  final int duplicateHoldings;
  final int newWatchlist;
  final int duplicateWatchlist;
  final int newTrades;
  final List<Holding> holdings;
  final List<String> watchlist;
  final List<PaperTrade> trades;
  final RiskSettings? risk;
}

class LocalDb {
  LocalDb._(this._db);

  final Database _db;
  static const int schemaVersion = 2;

  static Future<LocalDb> open() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'tradecore_local.db');
    final db = sqlite3.open(path);
    final instance = LocalDb._(db);
    instance._migrate();
    return instance;
  }

  /// For deterministic unit tests using an in-memory SQLite database.
  static LocalDb openInMemory() {
    final db = sqlite3.openInMemory();
    final instance = LocalDb._(db);
    instance._migrate();
    return instance;
  }

  void _migrate() {
    _db.execute('''
      CREATE TABLE IF NOT EXISTS schema_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS app_prefs (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS holdings (
        symbol TEXT PRIMARY KEY,
        qty REAL NOT NULL CHECK(qty > 0),
        avg_buy REAL NOT NULL CHECK(avg_buy > 0),
        notes TEXT NOT NULL DEFAULT '',
        updated_at TEXT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS watchlist (
        symbol TEXT PRIMARY KEY,
        added_at TEXT NOT NULL
      );
      CREATE TABLE IF NOT EXISTS risk_settings (
        id INTEGER PRIMARY KEY CHECK(id = 1),
        capital REAL NOT NULL,
        risk REAL NOT NULL
      );
      INSERT OR IGNORE INTO risk_settings(id, capital, risk) VALUES (1, 100000, 1000);
      CREATE TABLE IF NOT EXISTS paper_trades (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        symbol TEXT NOT NULL,
        direction TEXT NOT NULL CHECK(direction IN ('BUY','SELL')),
        entry REAL NOT NULL CHECK(entry > 0),
        quantity INTEGER NOT NULL CHECK(quantity > 0),
        stop REAL NOT NULL CHECK(stop > 0),
        target REAL,
        exit REAL,
        status TEXT NOT NULL CHECK(status IN ('OPEN','CLOSED')),
        pnl REAL,
        notes TEXT NOT NULL DEFAULT '',
        created TEXT NOT NULL,
        closed TEXT
      );
      CREATE TABLE IF NOT EXISTS quote_cache (
        symbol TEXT PRIMARY KEY,
        payload TEXT NOT NULL,
        as_of TEXT
      );
      CREATE TABLE IF NOT EXISTS quote_snapshots (
        symbol TEXT NOT NULL,
        ltp REAL NOT NULL,
        change_pct REAL,
        as_of TEXT NOT NULL,
        PRIMARY KEY(symbol, as_of)
      );
      CREATE INDEX IF NOT EXISTS idx_qsnap_sym_time ON quote_snapshots(symbol, as_of DESC);
      CREATE TABLE IF NOT EXISTS research_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        question TEXT NOT NULL,
        answer TEXT NOT NULL,
        tools_json TEXT NOT NULL DEFAULT '[]',
        model TEXT,
        created_at TEXT NOT NULL
      );
    ''');
    _db.execute(
      'INSERT OR REPLACE INTO schema_meta(key, value) VALUES (?, ?)',
      ['version', schemaVersion.toString()],
    );
  }

  void close() => _db.close();

  // ---- Prefs ----
  String? getPref(String key) {
    final rows = _db.select('SELECT value FROM app_prefs WHERE key = ?', [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  void setPref(String key, String value) {
    _db.execute(
      'INSERT OR REPLACE INTO app_prefs(key, value) VALUES (?, ?)',
      [key, value],
    );
  }

  // ---- Holdings ----
  List<Holding> getHoldings() {
    final rows = _db.select('SELECT * FROM holdings ORDER BY symbol');
    return rows
        .map((r) => Holding(
              symbol: r['symbol'] as String,
              qty: (r['qty'] as num).toDouble(),
              avgBuy: (r['avg_buy'] as num).toDouble(),
              notes: (r['notes'] as String?) ?? '',
              updatedAt: r['updated_at'] as String,
            ))
        .toList();
  }

  void upsertHolding(Holding h) {
    final sym = h.symbol.trim().toUpperCase();
    if (sym.isEmpty || h.qty <= 0 || h.avgBuy <= 0) {
      throw ArgumentError('Symbol, positive quantity, and positive avg buy required.');
    }
    _db.execute(
      'INSERT OR REPLACE INTO holdings(symbol, qty, avg_buy, notes, updated_at) VALUES (?, ?, ?, ?, ?)',
      [sym, h.qty, h.avgBuy, h.notes.trim(), h.updatedAt],
    );
  }

  void deleteHolding(String symbol) {
    _db.execute('DELETE FROM holdings WHERE symbol = ?', [symbol.toUpperCase()]);
  }

  // ---- Watchlist ----
  List<String> getWatchlist() {
    final rows = _db.select('SELECT symbol FROM watchlist ORDER BY symbol');
    return rows.map((r) => r['symbol'] as String).toList();
  }

  bool addWatchlist(String symbol) {
    final sym = symbol.trim().toUpperCase();
    if (sym.isEmpty) return false;
    final exists = _db.select('SELECT 1 FROM watchlist WHERE symbol = ?', [sym]);
    if (exists.isNotEmpty) return false;
    _db.execute(
      'INSERT INTO watchlist(symbol, added_at) VALUES (?, ?)',
      [sym, DateTime.now().toUtc().toIso8601String()],
    );
    return true;
  }

  void removeWatchlist(String symbol) {
    _db.execute('DELETE FROM watchlist WHERE symbol = ?', [symbol.toUpperCase()]);
  }

  // ---- Risk & Paper Ledger ----
  RiskSettings getRiskSettings() {
    final rows = _db.select('SELECT capital, risk FROM risk_settings WHERE id = 1');
    if (rows.isEmpty) return const RiskSettings(capital: 100000, risk: 1000);
    return RiskSettings(
      capital: (rows.first['capital'] as num).toDouble(),
      risk: (rows.first['risk'] as num).toDouble(),
    );
  }

  void setRiskSettings(RiskSettings s) {
    if (s.capital <= 0 || s.risk <= 0) {
      throw ArgumentError('Capital and risk limit must be positive.');
    }
    _db.execute(
      'UPDATE risk_settings SET capital = ?, risk = ? WHERE id = 1',
      [s.capital, s.risk],
    );
  }

  List<PaperTrade> getTrades({int limit = 200}) {
    final rows = _db.select(
      'SELECT * FROM paper_trades ORDER BY id DESC LIMIT ?',
      [limit],
    );
    return rows
        .map((r) => PaperTrade(
              id: r['id'] as int,
              symbol: r['symbol'] as String,
              direction: r['direction'] as String,
              entry: (r['entry'] as num).toDouble(),
              quantity: r['quantity'] as int,
              stop: (r['stop'] as num).toDouble(),
              target: (r['target'] as num?)?.toDouble(),
              exit: (r['exit'] as num?)?.toDouble(),
              status: r['status'] as String,
              pnl: (r['pnl'] as num?)?.toDouble(),
              notes: (r['notes'] as String?) ?? '',
              created: r['created'] as String,
              closed: r['closed'] as String?,
            ))
        .toList();
  }

  /// Calculates risk-capped position size matching backend/main.py rules.
  static int computePaperQty({
    required double capital,
    required double risk,
    required double openRisk,
    required double entry,
    required double stop,
  }) {
    final perShare = (entry - stop).abs();
    if (perShare <= 0 || entry <= 0) return 0;
    final remRisk = risk - openRisk;
    final remCap = capital - openRisk;
    if (remRisk <= 0 || remCap <= 0) return 0;
    final byRisk = (remRisk / perShare).floor();
    final byCap = (remCap / entry).floor();
    return byRisk < byCap ? byRisk : byCap;
  }

  PaperTrade createPaperTrade({
    required String symbol,
    required String direction,
    required double entry,
    required double stop,
    double? target,
    String notes = '',
  }) {
    final sym = symbol.trim().toUpperCase();
    final dir = direction.toUpperCase();
    if (dir != 'BUY' && dir != 'SELL') {
      throw ArgumentError('Direction must be BUY or SELL.');
    }
    if (entry <= 0 || stop <= 0) {
      throw ArgumentError('Entry and stop must be positive.');
    }
    if ((dir == 'BUY' && stop >= entry) || (dir == 'SELL' && stop <= entry)) {
      throw ArgumentError('Stop must be below entry for BUY and above entry for SELL.');
    }
    final settings = getRiskSettings();
    final openRiskRow = _db.select(
      "SELECT COALESCE(SUM(ABS(entry - stop) * quantity), 0) AS r FROM paper_trades WHERE status = 'OPEN'",
    );
    final openRisk = (openRiskRow.first['r'] as num).toDouble();
    final qty = computePaperQty(
      capital: settings.capital,
      risk: settings.risk,
      openRisk: openRisk,
      entry: entry,
      stop: stop,
    );
    if (qty < 1) {
      throw StateError(
        'Trade rejected: configured risk or cash budget cannot support one share.',
      );
    }
    final now = DateTime.now().toUtc().toIso8601String();
    _db.execute(
      '''INSERT INTO paper_trades(symbol, direction, entry, quantity, stop, target, status, notes, created)
         VALUES (?, ?, ?, ?, ?, ?, 'OPEN', ?, ?)''',
      [sym, dir, entry, qty, stop, target, notes.trim(), now],
    );
    final id = _db.lastInsertRowId;
    return PaperTrade(
      id: id,
      symbol: sym,
      direction: dir,
      entry: entry,
      quantity: qty,
      stop: stop,
      target: target,
      status: 'OPEN',
      notes: notes.trim(),
      created: now,
    );
  }

  /// Closes an open paper trade with estimated 0.1% round-trip cost matching backend/main.py.
  PaperTrade closePaperTrade(int id, double exitPrice) {
    if (exitPrice <= 0) throw ArgumentError('Exit price must be positive.');
    final rows = _db.select('SELECT * FROM paper_trades WHERE id = ?', [id]);
    if (rows.isEmpty || rows.first['status'] != 'OPEN') {
      throw StateError('Open paper trade not found.');
    }
    final r = rows.first;
    final dir = r['direction'] as String;
    final entry = (r['entry'] as num).toDouble();
    final qty = r['quantity'] as int;
    final sign = dir == 'BUY' ? 1.0 : -1.0;
    final pnl = (exitPrice - entry) * qty * sign - (exitPrice + entry) * qty * 0.001;
    final closed = DateTime.now().toUtc().toIso8601String();
    _db.execute(
      "UPDATE paper_trades SET exit = ?, status = 'CLOSED', pnl = ?, closed = ? WHERE id = ?",
      [exitPrice, pnl, closed, id],
    );
    return PaperTrade(
      id: id,
      symbol: r['symbol'] as String,
      direction: dir,
      entry: entry,
      quantity: qty,
      stop: (r['stop'] as num).toDouble(),
      target: (r['target'] as num?)?.toDouble(),
      exit: exitPrice,
      status: 'CLOSED',
      pnl: pnl,
      notes: (r['notes'] as String?) ?? '',
      created: r['created'] as String,
      closed: closed,
    );
  }

  void deletePaperTrade(int id) {
    _db.execute('DELETE FROM paper_trades WHERE id = ?', [id]);
  }

  // ---- Quote cache ----
  void saveQuotes(List<MarketQuote> quotes) {
    if (quotes.isEmpty) return;
    _db.execute('BEGIN');
    try {
      final stmt = _db.prepare(
        'INSERT OR REPLACE INTO quote_cache(symbol, payload, as_of) VALUES (?, ?, ?)',
      );
      final snapStmt = _db.prepare(
        'INSERT OR IGNORE INTO quote_snapshots(symbol, ltp, change_pct, as_of) VALUES (?, ?, ?, ?)',
      );
      for (final q in quotes) {
        if (q.symbol.isEmpty) continue;
        stmt.execute([q.symbol, jsonEncode(q.toJson()), q.asOf]);
        if (q.ltp != null && q.asOf != null && !q.isDemo) {
          snapStmt.execute([q.symbol, q.ltp, q.changePct, q.asOf]);
        }
      }
      stmt.close();
      snapStmt.close();
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  Map<String, MarketQuote> loadCachedQuotes() {
    final rows = _db.select('SELECT payload FROM quote_cache');
    final map = <String, MarketQuote>{};
    for (final r in rows) {
      try {
        final q = MarketQuote.fromJson(
          jsonDecode(r['payload'] as String) as Map<String, dynamic>,
        );
        if (q.symbol.isNotEmpty) map[q.symbol] = q;
      } catch (_) {}
    }
    return map;
  }

  List<({String asOf, double ltp})> getSnapshotHistory(String symbol, {int limit = 60}) {
    final rows = _db.select(
      'SELECT as_of, ltp FROM quote_snapshots WHERE symbol = ? ORDER BY as_of DESC LIMIT ?',
      [symbol.toUpperCase(), limit],
    );
    return rows
        .reversed
        .map((r) => (asOf: r['as_of'] as String, ltp: (r['ltp'] as num).toDouble()))
        .toList();
  }

  // ---- Export / Import ----
  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'format': 'tradecore_backup_v1',
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'holdings': getHoldings().map((h) => h.toJson()).toList(),
      'watchlist': getWatchlist(),
      'risk_settings': getRiskSettings().toJson(),
      'paper_trades': getTrades(limit: 500).map((t) => t.toJson()).toList(),
    });
  }

  ImportPreview previewImport(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup must be a JSON object.');
    }
    final existingHoldings = getHoldings().map((e) => e.symbol).toSet();
    final existingWatch = getWatchlist().toSet();

    final rawH = (decoded['holdings'] as List?) ?? const [];
    final holdings = <Holding>[];
    int newH = 0, dupH = 0;
    for (final item in rawH) {
      if (item is Map<String, dynamic>) {
        final h = Holding.fromJson(item);
        if (h.qty > 0 && h.avgBuy > 0 && h.symbol.isNotEmpty) {
          holdings.add(h);
          if (existingHoldings.contains(h.symbol)) {
            dupH++;
          } else {
            newH++;
          }
        }
      }
    }

    final rawW = (decoded['watchlist'] as List?) ?? const [];
    final watch = <String>[];
    int newW = 0, dupW = 0;
    for (final item in rawW) {
      final sym = (item is Map ? item['symbol'] : item).toString().trim().toUpperCase();
      if (sym.isEmpty) continue;
      watch.add(sym);
      if (existingWatch.contains(sym)) {
        dupW++;
      } else {
        newW++;
      }
    }

    final rawT = (decoded['paper_trades'] as List?) ?? const [];
    final trades = rawT
        .whereType<Map<String, dynamic>>()
        .map(PaperTrade.fromJson)
        .where((t) => t.symbol.isNotEmpty && t.quantity > 0 && t.entry > 0 && t.stop > 0)
        .toList();

    final risk = decoded['risk_settings'] is Map<String, dynamic>
        ? RiskSettings.fromJson(decoded['risk_settings'] as Map<String, dynamic>)
        : null;

    return ImportPreview(
      newHoldings: newH,
      duplicateHoldings: dupH,
      newWatchlist: newW,
      duplicateWatchlist: dupW,
      newTrades: trades.length,
      holdings: holdings,
      watchlist: watch,
      trades: trades,
      risk: risk,
    );
  }

  void applyImport(ImportPreview preview, {bool overwriteDuplicates = false}) {
    _db.execute('BEGIN');
    try {
      final existingH = getHoldings().map((e) => e.symbol).toSet();
      for (final h in preview.holdings) {
        if (!existingH.contains(h.symbol) || overwriteDuplicates) {
          upsertHolding(h);
        }
      }
      for (final sym in preview.watchlist) {
        addWatchlist(sym);
      }
      if (preview.risk != null && overwriteDuplicates) {
        setRiskSettings(preview.risk!);
      }
      for (final t in preview.trades) {
        final dup = _db.select(
          'SELECT 1 FROM paper_trades WHERE symbol = ? AND created = ? AND entry = ?',
          [t.symbol, t.created, t.entry],
        );
        if (dup.isEmpty) {
          _db.execute(
            '''INSERT INTO paper_trades(symbol, direction, entry, quantity, stop, target, exit, status, pnl, notes, created, closed)
               VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
            [
              t.symbol,
              t.direction,
              t.entry,
              t.quantity,
              t.stop,
              t.target,
              t.exit,
              t.status,
              t.pnl,
              t.notes,
              t.created,
              t.closed,
            ],
          );
        }
      }
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  // ---- Research history (v2) ----
  void addResearchHistory({
    required String question,
    required String answer,
    List<String> toolsUsed = const [],
    String? model,
  }) {
    _db.execute(
      'INSERT INTO research_history(question, answer, tools_json, model, created_at) VALUES (?, ?, ?, ?, ?)',
      [
        question.trim(),
        answer,
        jsonEncode(toolsUsed),
        model,
        DateTime.now().toUtc().toIso8601String(),
      ],
    );
  }

  List<ResearchHistoryItem> getResearchHistory({int limit = 25}) {
    final rows = _db.select(
      'SELECT * FROM research_history ORDER BY id DESC LIMIT ?',
      [limit],
    );
    return rows.map((r) {
      List<String> tools = const [];
      try {
        final raw = jsonDecode((r['tools_json'] as String?) ?? '[]');
        if (raw is List) tools = raw.map((e) => e.toString()).toList();
      } catch (_) {}
      return ResearchHistoryItem(
        id: r['id'] as int,
        question: r['question'] as String,
        answer: r['answer'] as String,
        toolsUsed: tools,
        model: r['model'] as String?,
        createdAt: r['created_at'] as String,
      );
    }).toList();
  }

  void clearResearchHistory() {
    _db.execute('DELETE FROM research_history');
  }

  void wipeAllLocalData() {
    _db.execute('''
      DELETE FROM holdings;
      DELETE FROM watchlist;
      DELETE FROM paper_trades;
      DELETE FROM quote_cache;
      DELETE FROM quote_snapshots;
      DELETE FROM research_history;
      UPDATE risk_settings SET capital = 100000, risk = 1000 WHERE id = 1;
    ''');
  }
}
