enum Sky {
  clear('맑음'),
  cloudy('흐림'),
  rain('비'),
  snow('눈');

  const Sky(this.label);
  final String label;

  /// WMO 날씨 코드를 앱에서 쓰는 네 가지로 줄인다.
  static Sky fromWmoCode(int code) => switch (code) {
    0 || 1 => clear,
    71 || 73 || 75 || 77 || 85 || 86 => snow,
    >= 51 => rain,
    // 구름(2, 3)과 안개(45, 48).
    _ => cloudy,
  };
}

class Weather {
  const Weather({required this.sky, required this.temperature});

  static const _coldBelow = 5;
  static const _hotFrom = 30;

  final Sky sky;

  /// 섭씨.
  final double temperature;

  bool get isCold => temperature < _coldBelow;
  bool get isHot => temperature >= _hotFrom;

  /// 밖에서 놀기 힘든 날씨.
  bool get isHarsh => sky == Sky.rain || sky == Sky.snow || isCold || isHot;
}
