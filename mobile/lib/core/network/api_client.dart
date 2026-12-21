import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../models/models.dart';

enum ApiErrorKind {
  notConfigured,
  offline,
  timeout,
  serverWarming,
  providerUnavailable,
  httpError,
  malformed,
}

class ApiException implements Exception {
  const ApiException(this.kind, this.message, {this.statusCode});
  final ApiErrorKind kind;
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Lightweight HTTPS API client using dart:io HttpClient directly.
/// Avoids package:http keep-alive/stream hangs observed against Render/Cloudflare.
class ApiClient {
  ApiClient({
    required this.baseUrl,
    this.timeout = const Duration(seconds: 15),
  });

  final String baseUrl;
  final Duration timeout;
  final Map<String, Future<Map<String, dynamic>>> _inFlight = {};

  bool get isConfigured => baseUrl.trim().isNotEmpty;

  Uri _uri(String path, [Map<String, String>? query]) {
    if (!isConfigured) {
      throw const ApiException(
        ApiErrorKind.notConfigured,
        'No backend endpoint configured. Using local/offline mode.',
      );
    }
    final cleanBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$cleanBase$path');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> _getJson(String key, String path, [Map<String, String>? query]) {
    final existing = _inFlight[key];
    if (existing != null) return existing;
    final future = _request('GET', path, query: query).whenComplete(() {
      _inFlight.remove(key);
    });
    _inFlight[key] = future;
    return future;
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    Duration? reqTimeout,
  }) async {
    final effectiveTimeout = reqTimeout ?? timeout;
    final client = HttpClient()..connectionTimeout = effectiveTimeout;
    try {
      final uri = _uri(path, query);
      final req = await client.openUrl(method, uri).timeout(effectiveTimeout);
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      req.headers.set(HttpHeaders.connectionHeader, 'close');
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.add(utf8.encode(jsonEncode(body)));
      }
      final res = await req.close().timeout(effectiveTimeout);
      final text = await res.transform(utf8.decoder).join().timeout(effectiveTimeout);
      return _decode(res.statusCode, text);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException(
        ApiErrorKind.offline,
        'Cannot reach backend. Check internet connection or server address.',
      );
    } on HandshakeException {
      throw const ApiException(
        ApiErrorKind.offline,
        'Secure TLS connection failed. Check device date/time or network.',
      );
    } on TimeoutException {
      throw const ApiException(
        ApiErrorKind.timeout,
        'Request timed out. The server may be waking up (cold start) — retry in a moment.',
      );
    } on HttpException catch (e) {
      throw ApiException(ApiErrorKind.offline, 'Network error: ${e.message}');
    } finally {
      client.close(force: true);
    }
  }

  Map<String, dynamic> _decode(int statusCode, String body) {
    if (statusCode == 502 || statusCode == 503 || statusCode == 504) {
      throw ApiException(
        ApiErrorKind.providerUnavailable,
        'Upstream market/AI provider temporarily unavailable ($statusCode).',
        statusCode: statusCode,
      );
    }
    if (statusCode == 429) {
      throw const ApiException(
        ApiErrorKind.httpError,
        'Rate limit reached. Please retry in a minute.',
        statusCode: 429,
      );
    }
    if (statusCode >= 400) {
      String detail = 'Server returned HTTP $statusCode';
      try {
        final d = jsonDecode(body);
        if (d is Map && d['detail'] != null) detail = d['detail'].toString();
      } catch (_) {}
      throw ApiException(ApiErrorKind.httpError, detail, statusCode: statusCode);
    }
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
      throw const ApiException(ApiErrorKind.malformed, 'Unexpected response shape.');
    } on FormatException {
      throw const ApiException(ApiErrorKind.malformed, 'Invalid JSON received from server.');
    }
  }

  Future<BackendStatus> fetchStatus() async {
    final json = await _getJson('status', '/api/status');
    return BackendStatus.fromJson(json);
  }

  Future<List<MarketQuote>> fetchOverviewIndices() async {
    final json = await _getJson('overview', '/api/market/overview');
    final list = (json['data'] as List?) ?? const [];
    final asOf = json['as_of']?.toString();
    return list
        .whereType<Map<String, dynamic>>()
        .map((e) => MarketQuote.fromJson({...e, 'as_of': e['as_of'] ?? asOf}))
        .toList();
  }

  Future<({List<MarketQuote> quotes, String? asOf, bool stale, String? lastError})>
      fetchQuotes({List<String>? symbols}) async {
    final q = (symbols != null && symbols.isNotEmpty)
        ? {'symbols': symbols.join(',')}
        : null;
    final json = await _getJson('quotes_${q?['symbols'] ?? 'all'}', '/api/market/quotes', q);
    final list = (json['quotes'] as List?) ?? const [];
    return (
      quotes: list.whereType<Map<String, dynamic>>().map(MarketQuote.fromJson).toList(),
      asOf: json['as_of']?.toString(),
      stale: json['stale'] != false,
      lastError: json['last_error']?.toString(),
    );
  }

  Future<MarketBreadth> fetchBreadth() async {
    final json = await _getJson('breadth', '/api/market/breadth');
    return MarketBreadth.fromJson(json);
  }

  Future<({List<SignalCard> signals, bool configured, String? asOf, bool stale})>
      fetchSignals() async {
    final json = await _getJson('signals', '/api/signals');
    final list = (json['signals'] as List?) ?? const [];
    return (
      signals: list.whereType<Map<String, dynamic>>().map(SignalCard.fromJson).toList(),
      configured: json['configured'] == true,
      asOf: json['as_of']?.toString(),
      stale: json['stale'] != false,
    );
  }

  Future<({String answer, Map<String, dynamic>? structured, List<String> toolsUsed, String? model})> askAssistant(
    String question, {
    String? symbol,
    List<Map<String, String>>? history,
  }) async {
    final payload = <String, dynamic>{'question': question};
    if (symbol != null && symbol.trim().isNotEmpty) payload['symbol'] = symbol.trim().toUpperCase();
    if (history != null && history.isNotEmpty) payload['history'] = history;
    final json = await _request(
      'POST',
      '/api/assistant/ask',
      body: payload,
      reqTimeout: const Duration(seconds: 45),
    );
    return (
      answer: (json['answer'] ?? '').toString(),
      structured: json['structured'] is Map<String, dynamic> ? json['structured'] as Map<String, dynamic> : null,
      toolsUsed: ((json['tools_used'] as List?) ?? const []).map((e) => e.toString()).toList(),
      model: json['model']?.toString(),
    );
  }

  void dispose() {}
}
