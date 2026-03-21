import 'api_config_stub.dart' if (dart.library.io) 'api_config_io.dart' as _impl;

/// API base URL. Web-only: uses localhost.
/// Set [forceIp] to your machine's IP if testing from another device.
class ApiConfig {
  static const String? forceIp = null;

  static String get baseUrl {
    if (forceIp != null && forceIp!.isNotEmpty) {
      return 'http://$forceIp/riasec_app/api';
    }
    return _impl.getApiBaseUrl();
  }
}
