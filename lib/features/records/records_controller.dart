import 'package:flutter/foundation.dart';

import '../../data/api_client.dart';
import '../../models/activity_record.dart';
import '../auth/auth_controller.dart';

/// 로그인한 사용자의 활동 기록. 로그인하면 불러오고 로그아웃하면 비운다.
class RecordsController extends ChangeNotifier {
  RecordsController({required ApiClient api, required AuthController auth})
    : _api = api,
      _auth = auth {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final ApiClient _api;
  final AuthController _auth;
  int? _userId;

  List<ActivityRecord>? _records;

  /// 최근에 한 활동부터. 아직 불러오지 못했으면 null.
  List<ActivityRecord>? get records => _records;

  String? _loadError;
  String? get loadError => _loadError;

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    final userId = _auth.user?.id;
    if (userId == _userId) return;
    _userId = userId;
    _records = null;
    _loadError = null;
    notifyListeners();
    if (userId != null) load();
  }

  Future<void> load() async {
    final userId = _userId;
    _loadError = null;
    notifyListeners();
    List<ActivityRecord>? records;
    String? error;
    try {
      final json = await _auth.authorized(
        (token) => _api.get('/records', token: token),
      );
      records = (json['records'] as List)
          .map((e) => ActivityRecord.fromJson(e as Map<String, dynamic>))
          .toList();
    } on ApiException catch (e) {
      error = e.message;
    }
    // 기다리는 동안 다른 계정으로 바뀌었으면 결과를 버린다.
    if (userId != _userId) return;
    _records = records ?? _records;
    _loadError = error;
    notifyListeners();
  }

  /// 실패하면 [ApiException]을 던진다.
  Future<void> create({
    required String? activityId,
    required String activityName,
    required Review review,
  }) async {
    final json = await _auth.authorized(
      (token) => _api.post(
        '/records',
        token: token,
        body: {
          'activityId': activityId,
          'activityName': activityName,
          ...review.toJson(),
        },
      ),
    );
    _put(json);
  }

  /// 실패하면 [ApiException]을 던진다.
  Future<void> update(ActivityRecord record, Review review) async {
    final json = await _auth.authorized(
      (token) => _api.put(
        '/records/${record.id}',
        token: token,
        body: review.toJson(),
      ),
    );
    _put(json);
  }

  /// 실패하면 [ApiException]을 던진다.
  Future<void> delete(ActivityRecord record) async {
    await _auth.authorized(
      (token) => _api.delete('/records/${record.id}', token: token),
    );
    _records = _records?.where((r) => r.id != record.id).toList();
    notifyListeners();
  }

  void _put(Map<String, dynamic> json) {
    final current = _records;
    // 목록을 아직 못 불러왔다면 일부만 보이지 않도록 다시 불러온다.
    if (current == null) {
      load();
      return;
    }
    final saved = ActivityRecord.fromJson(
      json['record'] as Map<String, dynamic>,
    );
    _records = [saved, ...current.where((r) => r.id != saved.id)]
      ..sort((a, b) {
        final byDate = b.review.doneOn.compareTo(a.review.doneOn);
        return byDate != 0 ? byDate : b.id.compareTo(a.id);
      });
    notifyListeners();
  }
}
