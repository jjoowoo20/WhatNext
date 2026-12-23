/// 활동을 할 수 있는 실제 장소.
class Place {
  const Place({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.latitude,
    required this.longitude,
    required this.distanceMeters,
  });

  factory Place.fromJson(Map<String, dynamic> json) {
    return Place(
      id: json['id'] as String,
      name: json['name'] as String,
      address: json['address'] as String,
      phone: json['phone'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      distanceMeters: (json['distanceMeters'] as num).toInt(),
    );
  }

  /// 카카오맵의 장소 번호.
  final String id;
  final String name;
  final String address;

  /// 없으면 빈 문자열.
  final String phone;
  final double latitude;
  final double longitude;
  final int distanceMeters;

  /// 영업시간, 사진, 길찾기를 볼 수 있는 카카오맵 페이지.
  Uri get detailUrl => Uri.https('place.map.kakao.com', id);
}
