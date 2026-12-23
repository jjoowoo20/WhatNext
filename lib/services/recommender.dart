import 'dart:math';

import '../models/activity.dart';
import '../models/situation.dart';

class Recommendation {
  const Recommendation({
    required this.activity,
    required this.score,
    required this.reasons,
  });

  final Activity activity;

  /// 추천 적합도(0~100).
  final int score;
  final List<String> reasons;
}

/// 조건에 맞지 않는 활동을 먼저 제외하고, 남은 활동을 점수순으로 정렬한다.
///
/// 전체 배점은 시간 25, 기분 20, 취향 20, 예산 15, 위치 10, 날씨 10이다.
/// 취향, 위치, 날씨는 아직 데이터가 없어 빼고, 나머지를 100점으로 환산한다.
class Recommender {
  const Recommender();

  static const _timeWeight = 25;
  static const _moodWeight = 20;
  static const _budgetWeight = 15;

  /// "3시간 이상"을 골랐을 때 시간 점수의 기준.
  static const _longMinutes = 180;

  List<Recommendation> recommend(
    List<Activity> activities,
    Situation situation,
  ) {
    return activities
        .where((a) => _isPossible(a, situation))
        .map((a) => _evaluate(a, situation))
        .toList()
      ..sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        return byScore != 0
            ? byScore
            : a.activity.name.compareTo(b.activity.name);
      });
  }

  bool _isPossible(Activity a, Situation s) {
    final minutes = s.availableMinutes;
    final budget = s.budget;
    return (minutes == null || a.durationMinutes <= minutes) &&
        (budget == null || a.estimatedCost <= budget) &&
        a.companions.contains(s.companion) &&
        (s.isIndoor == null || a.isIndoor == s.isIndoor);
  }

  Recommendation _evaluate(Activity a, Situation s) {
    final timeUse = min(
      1.0,
      a.durationMinutes / (s.availableMinutes ?? _longMinutes),
    );
    final budget = s.budget;
    final budgetUse = budget == null || budget == 0
        ? 0.0
        : a.estimatedCost / budget;
    final moodMatches = a.moods.contains(s.mood);

    // 남은 시간을 알차게 쓸수록 높다. 짧은 활동도 가능은 하므로 기본점을 준다.
    final timeFit = 0.4 + 0.6 * timeUse;
    // 예산에 여유가 남을수록 높다.
    final budgetFit = 1 - 0.5 * budgetUse;
    final moodFit = moodMatches ? 1.0 : 0.0;

    final earned =
        _timeWeight * timeFit +
        _budgetWeight * budgetFit +
        _moodWeight * moodFit;
    const total = _timeWeight + _budgetWeight + _moodWeight;

    return Recommendation(
      activity: a,
      score: (earned / total * 100).round(),
      reasons: [
        if (moodMatches) '기분에 맞음',
        if (timeUse >= 0.75) '시간이 딱 맞음',
        if (a.estimatedCost == 0)
          '돈이 안 듦'
        else if (budget != null && budgetUse <= 0.5)
          '예산에 여유',
      ],
    );
  }
}
