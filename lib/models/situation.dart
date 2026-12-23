import 'activity.dart';

/// 사용자가 홈 화면에서 입력하는 현재 상황. 추천의 입력값이 된다.
class Situation {
  const Situation({
    this.availableMinutes,
    this.budget,
    required this.companion,
    required this.mood,
    this.isIndoor,
  });

  /// null이면 제한 없음(3시간 이상).
  final int? availableMinutes;

  /// 1인 예산(원). 무료는 0, null이면 제한 없음(2만 원 이상).
  final int? budget;
  final Companion companion;
  final Mood mood;

  /// null이면 실내/실외 상관없음.
  final bool? isIndoor;
}
