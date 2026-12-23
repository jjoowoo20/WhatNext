import 'package:flutter/foundation.dart';

abstract final class ApiConfig {
  static const _override = String.fromEnvironment('API_BASE_URL');

  /// 실제 폰에서는 `--dart-define=API_BASE_URL=http://PC주소:4100`으로 바꾼다.
  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    // 배포한 웹앱은 자신을 보내준 서버를 그대로 쓴다.
    if (kIsWeb && kReleaseMode) return Uri.base.origin;
    // Android 에뮬레이터에서 localhost는 에뮬레이터 자신이고, PC는 10.0.2.2다.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:4100';
    }
    return 'http://127.0.0.1:4100';
  }
}
