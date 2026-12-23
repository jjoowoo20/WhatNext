import 'dart:async';

import 'package:geolocator/geolocator.dart';

typedef Coordinates = ({double latitude, double longitude});

/// 위치를 모를 때 쓰는 기준점.
const Coordinates seoulCityHall = (latitude: 37.5663, longitude: 126.9779);

/// 사용자에게 보여줄 메시지를 담은 위치 오류.
class LocationException implements Exception {
  const LocationException(this.message);

  final String message;
}

abstract interface class LocationSource {
  /// 이미 위치 권한을 받았는지. 사용자에게 묻지는 않는다.
  Future<bool> isAllowed();

  /// 필요하면 권한을 묻고 현재 위치를 알아낸다. 실패하면 [LocationException]을 던진다.
  ///
  /// 거리를 재야 하면 [precise]로 정확한 위치를 요청한다.
  Future<Coordinates> current({bool precise = false});
}

class DeviceLocationSource implements LocationSource {
  const DeviceLocationSource();

  static bool _allows(LocationPermission permission) =>
      permission == LocationPermission.whileInUse ||
      permission == LocationPermission.always;

  @override
  Future<bool> isAllowed() async {
    try {
      return _allows(await Geolocator.checkPermission());
    } on Exception {
      return false;
    }
  }

  @override
  Future<Coordinates> current({bool precise = false}) async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!_allows(permission)) {
        throw const LocationException('위치 권한이 꺼져 있어요. 설정에서 허용해 주세요.');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: precise ? LocationAccuracy.high : LocationAccuracy.low,
          timeLimit: const Duration(seconds: 15),
        ),
      );
      return (latitude: position.latitude, longitude: position.longitude);
    } on LocationException {
      rethrow;
    } on PermissionDeniedException {
      throw const LocationException('위치 권한이 꺼져 있어요. 설정에서 허용해 주세요.');
    } on LocationServiceDisabledException {
      throw const LocationException('기기의 위치 기능을 켜 주세요.');
    } on Exception {
      throw const LocationException('현재 위치를 찾지 못했어요.');
    }
  }
}
