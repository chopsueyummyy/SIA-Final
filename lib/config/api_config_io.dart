import 'dart:io';

/// Used when dart:io is available (mobile, desktop)
/// Android emulator: 10.0.2.2 = host machine's localhost
String getApiBaseUrl() {
  if (Platform.isAndroid) {
    return 'http://10.0.2.2/riasec_app/api';
  }
  return 'http://localhost/riasec_app/api';
}
