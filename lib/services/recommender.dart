import 'dart:math';

import '../models/activity.dart';
import '../models/situation.dart';
import '../models/weather.dart';
import 'taste_profile.dart';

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
/// 위치는 아직 데이터가 없고, 취향과 날씨는 모를 때가 있다.
/// 없는 항목은 빼고 나머지를 100점으로 환산한다.
class Recommender {
  const Recommender({this.taste, this.weather});

  /// 아직 취향을 알 수 없으면 null.
  final TasteProfile? taste;

  /// 날씨를 불러오지 못했으면 null.
  final Weather? weather;

  static const _timeWeight = 25;
  static const _moodWeight = 20;
  static const _tasteWeight = 20;
  static const _budgetWeight = 15;
  static const _weatherWeight = 10;

  /// 이보다 취향에 맞으면 추천 이유로 보여준다.
  static const _tasteReasonFit = 0.65;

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
    final tasteFit = taste?.fit(a);
    final weather = this.weather;
    final weatherFit = weather == null ? null : _weatherFit(a, weather);

    final earned =
        _timeWeight * timeFit +
        _budgetWeight * budgetFit +
        _moodWeight * moodFit +
        _tasteWeight * (tasteFit ?? 0) +
        _weatherWeight * (weatherFit ?? 0);
    final total =
        _timeWeight +
        _budgetWeight +
        _moodWeight +
        (tasteFit == null ? 0 : _tasteWeight) +
        (weatherFit == null ? 0 : _weatherWeight);

    return Recommendation(
      activity: a,
      score: (earned / total * 100).round(),
      reasons: [
        if (tasteFit != null && tasteFit >= _tasteReasonFit) '취향 저격',
        if (weather != null && weatherFit == 1) _weatherReason(weather),
        if (moodMatches) '기분에 맞음',
        if (timeUse >= 0.75) '시간 딱 맞음',
        if (a.estimatedCost == 0)
          '무료'
        else if (budget != null && budgetUse <= 0.5)
          '예산 여유',
      ],
    );
  }

  /// 궂은 날에는 실내, 맑은 날에는 야외 활동이 높다.
  static double _weatherFit(Activity a, Weather weather) {
    if (weather.isHarsh) return a.isIndoor ? 1 : 0;
    if (weather.sky == Sky.clear) return a.isIndoor ? 0.5 : 1;
    return 0.7;
  }

  static String _weatherReason(Weather weather) {
    if (weather.sky == Sky.rain) return '비 오는 날 추천';
    if (weather.sky == Sky.snow) return '눈 오는 날 추천';
    if (weather.isCold) return '추운 날 추천';
    if (weather.isHot) return '더운 날 추천';
    return '맑은 날 추천';
  }
}
