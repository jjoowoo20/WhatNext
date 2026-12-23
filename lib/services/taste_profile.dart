import '../models/activity.dart';
import '../models/activity_record.dart';

/// 별점과 즐겨찾기로 학습한 취향.
///
/// 별점 3점을 보통으로 보고, 활동 자체와 그 활동의 특징(기분, 실내/실외)을
/// 얼마나 좋아하는지 -1~1로 계산한다. 해보지 않은 활동도 특징으로 점수를 매긴다.
class TasteProfile {
  const TasteProfile._(this._signals);

  /// 판단할 근거가 [minSignals]개보다 적으면 null.
  static TasteProfile? from({
    required List<Activity> activities,
    required Iterable<ActivityRecord> records,
    required Iterable<String> favoriteIds,
  }) {
    final byId = {for (final a in activities) a.id: a};
    final signals = [
      for (final r in records)
        if (byId[r.activityId] case final activity?)
          (activity, (r.review.rating - 3) / 2),
      // 즐겨찾기는 별점 5점과 같게 본다.
      for (final id in favoriteIds)
        if (byId[id] case final activity?) (activity, 1.0),
    ];
    return signals.length < minSignals ? null : TasteProfile._(signals);
  }

  static const minSignals = 3;

  /// 기록 한두 개로 취향을 단정하지 않도록 보통(0)인 기록이 이만큼 더 있다고 본다.
  /// 직접 해본 평가는 특징에서 짐작한 것보다 확실하므로 더 적게 섞는다.
  static const _ownNeutralCount = 1;
  static const _traitNeutralCount = 2;

  final List<(Activity, double)> _signals;

  /// 취향에 맞는 정도(0~1). 0.5가 보통이다.
  double fit(Activity activity) {
    final own = _preference(
      (a) => a.id == activity.id,
      neutralCount: _ownNeutralCount,
    );
    final place = _preference((a) => a.isIndoor == activity.isIndoor);
    final moods = [
      for (final mood in activity.moods)
        _preference((a) => a.moods.contains(mood)) ?? 0.0,
    ];
    final mood = moods.isEmpty
        ? 0.0
        : moods.reduce((a, b) => a + b) / moods.length;

    // 직접 해본 활동은 그 평가를 특징보다 두 배 중요하게 본다.
    final preference = own == null
        ? ((place ?? 0) + mood) / 2
        : (2 * own + (place ?? 0) + mood) / 4;
    return 0.5 + 0.5 * preference;
  }

  /// 해당하는 근거가 없으면 null.
  double? _preference(
    bool Function(Activity) matches, {
    int neutralCount = _traitNeutralCount,
  }) {
    final values = [
      for (final (activity, value) in _signals)
        if (matches(activity)) value,
    ];
    if (values.isEmpty) return null;
    return values.reduce((a, b) => a + b) / (values.length + neutralCount);
  }
}

/// 어떤 특징을 가진 활동에 준 평균 별점.
class TasteTrait {
  const TasteTrait({required this.label, required this.averageRating});

  /// "활동"을 꾸미는 말. 예: 활동적인
  final String label;
  final double averageRating;

  /// 평균 별점이 높은 순서. 기록이 [TasteProfile.minSignals]개보다 적으면 비어 있다.
  static List<TasteTrait> from({
    required List<Activity> activities,
    required Iterable<ActivityRecord> records,
  }) {
    final byId = {for (final a in activities) a.id: a};
    final ratings = <String, List<int>>{};
    var count = 0;
    for (final r in records) {
      final activity = byId[r.activityId];
      if (activity == null) continue;
      count++;
      for (final label in [
        ...activity.moods.map(_moodLabel),
        activity.isIndoor ? '실내' : '실외',
      ]) {
        ratings.putIfAbsent(label, () => []).add(r.review.rating);
      }
    }
    if (count < TasteProfile.minSignals) return const [];
    return [
      for (final MapEntry(key: label, value: list) in ratings.entries)
        TasteTrait(
          label: label,
          averageRating: list.reduce((a, b) => a + b) / list.length,
        ),
    ]..sort((a, b) {
      final order = b.averageRating.compareTo(a.averageRating);
      return order != 0 ? order : a.label.compareTo(b.label);
    });
  }

  static String _moodLabel(Mood mood) => switch (mood) {
    Mood.bored => '심심풀이',
    Mood.active => '활동적인',
    Mood.tired => '편하게 쉬는',
    Mood.healing => '힐링되는',
  };
}
