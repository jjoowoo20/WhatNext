enum Companion {
  alone('혼자'),
  friends('친구랑'),
  family('가족');

  const Companion(this.label);
  final String label;
}

enum Mood {
  bored('심심함'),
  active('활동적'),
  tired('피곤함'),
  healing('힐링하고 싶음');

  const Mood(this.label);
  final String label;
}

/// 추천 대상이 되는 활동. 실제 장소(예: ○○노래방)와는 구분되며,
/// 장소는 [placeKeyword]로 검색한다.
class Activity {
  const Activity({
    required this.id,
    required this.name,
    required this.estimatedCost,
    required this.durationMinutes,
    required this.companions,
    required this.moods,
    required this.isIndoor,
    this.placeKeyword,
  });

  factory Activity.fromJson(Map<String, dynamic> json) {
    return Activity(
      id: json['id'] as String,
      name: json['name'] as String,
      estimatedCost: json['estimatedCost'] as int,
      durationMinutes: json['durationMinutes'] as int,
      companions: (json['companions'] as List)
          .map((e) => Companion.values.byName(e as String))
          .toSet(),
      moods: (json['moods'] as List)
          .map((e) => Mood.values.byName(e as String))
          .toSet(),
      isIndoor: json['isIndoor'] as bool,
      placeKeyword: json['placeKeyword'] as String?,
    );
  }

  final String id;
  final String name;

  /// 1인 기준 예상 비용(원).
  final int estimatedCost;
  final int durationMinutes;
  final Set<Companion> companions;
  final Set<Mood> moods;
  final bool isIndoor;

  /// 지도 API 검색어. 집에서 하는 활동이면 null.
  final String? placeKeyword;
}
