import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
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

class ApiClient {
  ApiClient({
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  final Duration timeout;
  final Map<String, Future<dynamic>> _inFlight = {};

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
    if (existing != null) return existing as Future<Map<String, dynamic>>;
    final future = _doGetJson(path, query).whenComplete(() => _inFlight.remove(key));
    _inFlight[key] = future;
    return future;
  }

  Future<Map<String, dynamic>> _doGetJson(String path, [Map<String, String>? query]) async {
    try {
      final res = await _client
          .get(_uri(path, query), headers: const {'Accept': 'application/json'})
          .timeout(timeout);
      return _decode(res);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException(
        ApiErrorKind.offline,
        'Cannot reach backend. Check connection or server address.',
      );
    } on TimeoutException {
      throw const ApiException(
        ApiErrorKind.timeout,
        'Request timed out. The server may be waking up (cold start).',
      );
    } on http.ClientException catch (e) {
      throw ApiException(ApiErrorKind.offline, 'Network error: ${e.message}');
    }
  }

  Future<Map<String, dynamic>> _postJson(String path, Map<String, dynamic> body) async {
    try {
      final res = await _client
          .post(
            _uri(path),
            headers: const {'Content-Type': 'application/json', 'Accept': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 45));
      return _decode(res);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw const ApiException(ApiErrorKind.offline, 'Cannot reach backend.');
    } on TimeoutException {
      throw const ApiException(ApiErrorKind.timeout, 'Request timed out.');
    } on http.ClientException catch (e) {
      throw ApiException(ApiErrorKind.offline, 'Network error: ${e.message}');
    }
  }

  Map<String, dynamic> _decode(http.Response res) {
    if (res.statusCode == 502 || res.statusCode == 503 || res.statusCode == 504) {
      throw ApiException(
        ApiErrorKind.providerUnavailable,
        'Upstream market/AI provider temporarily unavailable (${res.statusCode}).',
        statusCode: res.statusCode,
      );
    }
    if (res.statusCode >= 400) {
      String detail = 'Server returned HTTP ${res.statusCode}';
      try {
        final d = jsonDecode(res.body);
        if (d is Map && d['detail'] != null) detail = d['detail'].toString();
      } catch (_) {}
      throw ApiException(ApiErrorKind.httpError, detail, statusCode: res.statusCode);
    }
    try {
      final decoded = jsonDecode(res.body);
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

  Future<({String answer, List<String> toolsUsed, String? model})> askAssistant(
    String question,
  ) async {
    final json = await _postJson('/api/assistant/ask', {'question': question});
    return (
      answer: (json['answer'] ?? '').toString(),
      toolsUsed: ((json['tools_used'] as List?) ?? const []).map((e) => e.toString()).toList(),
      model: json['model']?.toString(),
    );
  }

  void dispose() => _client.close();
}
