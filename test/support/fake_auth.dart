import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:whatnext/data/api_client.dart';
import 'package:whatnext/data/location_source.dart';
import 'package:whatnext/data/photo_source.dart';
import 'package:whatnext/data/place_source.dart';
import 'package:whatnext/data/token_store.dart';
import 'package:whatnext/data/weather_source.dart';
import 'package:whatnext/features/auth/auth_controller.dart';
import 'package:whatnext/features/favorites/favorites_controller.dart';
import 'package:whatnext/features/records/records_controller.dart';
import 'package:whatnext/features/weather/weather_controller.dart';
import 'package:whatnext/models/place.dart';
import 'package:whatnext/models/weather.dart';

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.token]);

  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async => this.token = token;

  @override
  Future<void> clear() async => token = null;
}

class FakeWeatherSource implements WeatherSource {
  FakeWeatherSource(this.onFetch);

  final Future<Weather> Function(Coordinates at) onFetch;

  @override
  Future<Weather> fetch(Coordinates at) => onFetch(at);
}

class FakeLocationSource implements LocationSource {
  FakeLocationSource({this.allowed = false, this.error});

  bool allowed;
  LocationException? error;

  static const here = (latitude: 35.18, longitude: 129.08);

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<Coordinates> current({bool precise = false}) async {
    final error = this.error;
    if (error != null) throw error;
    return here;
  }
}

class FakePhotoSource implements PhotoSource {
  FakePhotoSource({this.photo, this.error, this.hasCamera = false});

  Uint8List? photo;
  PhotoException? error;

  /// 마지막으로 카메라를 골랐는지.
  bool? usedCamera;

  @override
  final bool hasCamera;

  @override
  Future<Uint8List?> pick({required bool fromCamera}) async {
    usedCamera = fromCamera;
    final error = this.error;
    if (error != null) throw error;
    return photo;
  }
}

class FakePlaceSource implements PlaceSource {
  FakePlaceSource([this.onSearch]);

  final Future<List<Place>> Function(String query, Coordinates near)? onSearch;

  @override
  Future<List<Place>> search(String query, Coordinates near) async =>
      await onSearch?.call(query, near) ?? const [];
}

/// 날씨를 모르는 상태. [WeatherController.start]를 부르기 전과 같다.
WeatherController unknownWeather() => WeatherController(
  weather: FakeWeatherSource((_) async => throw const ApiException('날씨 없음')),
  location: FakeLocationSource(),
);

RecordsController fakeRecords(
  AuthController auth, [
  MockClientHandler? handler,
]) => RecordsController(
  api: ApiClient(
    baseUrl: 'http://test',
    client: MockClient(
      handler ?? (_) async => http.Response('{"records": []}', 200),
    ),
  ),
  auth: auth,
);

FavoritesController fakeFavorites(
  AuthController auth, [
  MockClientHandler? handler,
]) => FavoritesController(
  api: ApiClient(
    baseUrl: 'http://test',
    client: MockClient(
      handler ?? (_) async => http.Response('{"activityIds": []}', 200),
    ),
  ),
  auth: auth,
);

AuthController fakeAuth(MockClientHandler handler, {TokenStore? tokenStore}) =>
    AuthController(
      api: ApiClient(baseUrl: 'http://test', client: MockClient(handler)),
      tokenStore: tokenStore ?? MemoryTokenStore(),
    );

/// 서버 없이 로그아웃 상태로 시작한다.
AuthController signedOutAuth() =>
    fakeAuth((_) async => http.Response('', 500))..restore();
