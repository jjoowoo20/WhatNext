import '../models/activity_record.dart';

/// 같은 활동의 기록을 모은 값.
class ActivityStats {
  const ActivityStats({
    required this.name,
    required this.count,
    required this.averageRating,
    required this.totalCost,
  });

  final String name;
  final int count;
  final double averageRating;
  final int totalCost;
}

class MonthlyCount {
  const MonthlyCount({required this.month, required this.count});

  /// 그 달의 1일.
  final DateTime month;
  final int count;
}

/// 활동 기록에서 통계 화면에 보여줄 값을 계산한다.
class RecordStats {
  const RecordStats._({
    required this.count,
    required this.averageRating,
    required this.totalMinutes,
    required this.totalCost,
    required this.monthlyCounts,
    required this.mostDone,
    required this.mostSpent,
  });

  /// [records]는 비어 있으면 안 되고, 최근 기록이 앞에 와야 한다.
  factory RecordStats.from(
    List<ActivityRecord> records, {
    required DateTime now,
  }) {
    assert(records.isNotEmpty);
    int sum(Iterable<ActivityRecord> list, int Function(Review) valueOf) =>
        list.fold(0, (total, r) => total + valueOf(r.review));

    final groups = <String, List<ActivityRecord>>{};
    for (final r in records) {
      // 직접 만든 활동은 id가 없어 이름으로 묶는다.
      final id = r.activityId;
      final key = id == null ? 'name:${r.activityName}' : 'id:$id';
      groups.putIfAbsent(key, () => []).add(r);
    }
    final activities = [
      for (final group in groups.values)
        ActivityStats(
          name: group.first.activityName,
          count: group.length,
          averageRating: sum(group, (r) => r.rating) / group.length,
          totalCost: sum(group, (r) => r.cost),
        ),
    ];

    return RecordStats._(
      count: records.length,
      averageRating: sum(records, (r) => r.rating) / records.length,
      totalMinutes: sum(records, (r) => r.durationMinutes),
      totalCost: sum(records, (r) => r.cost),
      monthlyCounts: [
        for (var ago = _monthCount - 1; ago >= 0; ago--)
          _countMonth(records, DateTime(now.year, now.month - ago)),
      ],
      mostDone: _top(
        activities,
        (a, b) => b.count != a.count
            ? b.count.compareTo(a.count)
            : b.averageRating.compareTo(a.averageRating),
      ),
      mostSpent: _top(
        activities.where((a) => a.totalCost > 0),
        (a, b) => b.totalCost.compareTo(a.totalCost),
      ),
    );
  }

  static const _monthCount = 6;
  static const _topCount = 5;

  final int count;
  final double averageRating;
  final int totalMinutes;
  final int totalCost;

  /// 이번 달까지 최근 6개월. 기록이 없는 달도 0으로 들어간다.
  final List<MonthlyCount> monthlyCounts;

  /// 많이 한 순서로 최대 5개. 횟수가 같으면 별점이 높은 활동이 먼저다.
  final List<ActivityStats> mostDone;

  /// 지출이 큰 순서로 최대 5개. 무료로만 한 활동은 뺀다.
  final List<ActivityStats> mostSpent;

  static MonthlyCount _countMonth(
    List<ActivityRecord> records,
    DateTime month,
  ) => MonthlyCount(
    month: month,
    count: records.where((r) {
      final date = r.review.doneOn;
      return date.year == month.year && date.month == month.month;
    }).length,
  );

  static List<ActivityStats> _top(
    Iterable<ActivityStats> activities,
    int Function(ActivityStats, ActivityStats) compare,
  ) {
    final sorted = activities.toList()
      ..sort((a, b) {
        final order = compare(a, b);
        return order != 0 ? order : a.name.compareTo(b.name);
      });
    return sorted.take(_topCount).toList();
  }
}
