/// 활동을 해본 뒤 사용자가 남기는 내용.
class Review {
  const Review({
    required this.rating,
    required this.comment,
    required this.durationMinutes,
    required this.cost,
    required this.doneOn,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      rating: json['rating'] as int,
      comment: json['comment'] as String,
      durationMinutes: json['durationMinutes'] as int,
      cost: json['cost'] as int,
      doneOn: DateTime.parse(json['doneOn'] as String),
    );
  }

  /// 1~5점.
  final int rating;

  /// 없으면 빈 문자열.
  final String comment;
  final int durationMinutes;
  final int cost;

  /// 활동한 날짜. 시각은 쓰지 않는다.
  final DateTime doneOn;

  Map<String, dynamic> toJson() => {
    'rating': rating,
    'comment': comment,
    'durationMinutes': durationMinutes,
    'cost': cost,
    'doneOn':
        '${doneOn.year.toString().padLeft(4, '0')}-'
        '${doneOn.month.toString().padLeft(2, '0')}-'
        '${doneOn.day.toString().padLeft(2, '0')}',
  };
}

class ActivityRecord {
  const ActivityRecord({
    required this.id,
    required this.activityId,
    required this.activityName,
    required this.review,
    this.photoVersion,
  });

  factory ActivityRecord.fromJson(Map<String, dynamic> json) {
    return ActivityRecord(
      id: json['id'] as int,
      activityId: json['activityId'] as String?,
      activityName: json['activityName'] as String,
      review: Review.fromJson(json),
      photoVersion: json['photoVersion'] as String?,
    );
  }

  final int id;

  /// 룰렛에 직접 넣은 활동이면 null.
  final String? activityId;
  final String activityName;
  final Review review;

  /// 사진이 바뀔 때마다 달라지는 값. 사진이 없으면 null.
  final String? photoVersion;
}
