import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/api_config.dart';
import 'data/api_client.dart';
import 'data/location_source.dart';
import 'data/place_source.dart';
import 'data/token_store.dart';
import 'data/weather_source.dart';
import 'features/auth/auth_controller.dart';
import 'features/favorites/favorites_controller.dart';
import 'features/records/records_controller.dart';
import 'features/weather/weather_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient(baseUrl: ApiConfig.baseUrl);
  final auth = AuthController(api: api, tokenStore: const SecureTokenStore());
  final records = RecordsController(api: api, auth: auth);
  final favorites = FavoritesController(api: api, auth: auth);
  const location = DeviceLocationSource();
  final weather = WeatherController(
    weather: OpenMeteoWeatherSource(
      ApiClient(baseUrl: OpenMeteoWeatherSource.baseUrl),
    ),
    location: location,
  );
  _signIn(auth);
  weather.start();
  runApp(
    WhatNextApp(
      auth: auth,
      records: records,
      favorites: favorites,
      weather: weather,
      places: ApiPlaceSource(api),
      location: location,
    ),
  );
}

/// 저장된 로그인을 이어 간다. 주소에 `?demo`가 있으면 가입 없이 바로 체험을 시작한다.
Future<void> _signIn(AuthController auth) async {
  await auth.restore();
  final wantsDemo = kIsWeb && Uri.base.queryParameters.containsKey('demo');
  if (!wantsDemo || auth.status != AuthStatus.signedOut) return;
  try {
    await auth.startDemo();
  } on ApiException {
    // 시작하지 못해도 앱은 쓸 수 있고, 둘러보기 버튼으로 다시 시도할 수 있다.
  }
}
