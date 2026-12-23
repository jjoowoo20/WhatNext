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
  auth.restore();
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
