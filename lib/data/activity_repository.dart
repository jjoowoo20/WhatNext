import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/activity.dart';

/// 활동 데이터의 출처. 2차 개발에서 서버 구현으로 교체할 수 있다.
abstract interface class ActivityRepository {
  Future<List<Activity>> fetchAll();
}

class AssetActivityRepository implements ActivityRepository {
  const AssetActivityRepository();

  static const _path = 'assets/data/activities.json';

  @override
  Future<List<Activity>> fetchAll() async {
    final raw = await rootBundle.loadString(_path);
    return (jsonDecode(raw) as List)
        .map((e) => Activity.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
