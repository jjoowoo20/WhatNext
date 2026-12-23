import 'package:flutter/foundation.dart';

import '../../data/api_client.dart';
import '../../data/location_source.dart';
import '../../data/weather_source.dart';
import '../../models/weather.dart';

/// 현재 날씨. 처음에는 서울을 보여주고, 사용자가 원하면 내 위치로 바꾼다.
class WeatherController extends ChangeNotifier {
  WeatherController({
    required WeatherSource weather,
    required LocationSource location,
    DateTime Function() now = DateTime.now,
  }) : _weather = weather,
       _location = location,
       _now = now;

  static const _seoul = (latitude: 37.57, longitude: 126.98);
  static const _maxAge = Duration(minutes: 30);

  final WeatherSource _weather;
  final LocationSource _location;
  final DateTime Function() _now;

  Coordinates _at = _seoul;
  DateTime? _updatedAt;
  int _latestRequest = 0;

  Weather? _current;

  /// 아직 모르거나 불러오지 못했으면 null. 이때 추천은 날씨 없이 계산한다.
  Weather? get current => _current;

  bool _usesMyLocation = false;
  bool get usesMyLocation => _usesMyLocation;

  String get placeName => _usesMyLocation ? '내 위치' : '서울';

  /// 이미 위치 권한이 있을 때만 내 위치를 쓴다. 앱을 켜자마자 권한을 묻지 않는다.
  Future<void> start() async {
    if (await _location.isAllowed()) {
      try {
        await useMyLocation();
        return;
      } on LocationException {
        // 위치를 못 찾으면 서울 날씨라도 보여준다.
      }
    }
    await refresh();
  }

  /// 필요하면 권한을 묻는다. 실패하면 [LocationException]을 던지고 기존 위치를 유지한다.
  Future<void> useMyLocation() async {
    _at = await _location.current();
    _usesMyLocation = true;
    // 새 위치의 날씨를 받기 전까지 다른 지역의 날씨가 보이지 않게 한다.
    _current = null;
    _updatedAt = null;
    notifyListeners();
    await refresh();
  }

  Future<void> refresh() async {
    final request = ++_latestRequest;
    Weather? weather;
    try {
      weather = await _weather.fetch(_at);
    } on ApiException {
      // 날씨는 없어도 되는 정보라 오류로 알리지 않고, 다음 기회에 다시 받는다.
    }
    // 먼저 보낸 요청이 늦게 도착하면 버린다.
    if (request != _latestRequest || weather == null) return;
    _current = weather;
    _updatedAt = _now();
    notifyListeners();
  }

  Future<void> refreshIfStale() async {
    final updatedAt = _updatedAt;
    if (updatedAt == null || _now().difference(updatedAt) >= _maxAge) {
      await refresh();
    }
  }
}
