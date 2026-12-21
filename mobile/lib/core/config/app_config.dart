enum DataPolicyMode {
  publicEducational('public_educational', 'Educational Mode'),
  privateResearch('private_research', 'Private Research Mode');

  const DataPolicyMode(this.id, this.label);
  final String id;
  final String label;

  static DataPolicyMode fromString(String value) {
    return value == 'private_research'
        ? DataPolicyMode.privateResearch
        : DataPolicyMode.publicEducational;
  }
}

class AppConfig {
  AppConfig._();

  static const String appName = 'TradeCore';
  static const String appEnv =
      String.fromEnvironment('APP_ENV', defaultValue: 'development');
  static const String rawApiBaseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');
  static const String rawDataPolicy =
      String.fromEnvironment('DATA_POLICY_MODE', defaultValue: 'public_educational');

  static bool get isRelease => appEnv == 'production' || bool.fromEnvironment('dart.vm.product');

  static DataPolicyMode get defaultDataPolicy => DataPolicyMode.fromString(rawDataPolicy);

  /// In debug/emulator builds without an explicit URL, default to Android emulator loopback.
  /// Release builds never fall back to cleartext localhost/private endpoints.
  static String get defaultApiBaseUrl {
    if (rawApiBaseUrl.isNotEmpty) return rawApiBaseUrl;
    if (isRelease) return '';
    return 'http://10.0.2.2:8000';
  }

  static String? validateBaseUrl(String raw, {bool allowCleartextLocal = false}) {
    final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return null;
    if (uri.scheme == 'https') return trimmed;
    final isLocalHost = uri.host == '10.0.2.2' ||
        uri.host == '127.0.0.1' ||
        uri.host == 'localhost';
    if (uri.scheme == 'http' && allowCleartextLocal && isLocalHost) {
      return trimmed;
    }
    return null;
  }
}
