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

  /// 최근에 본 사진. 키는 사진 버전이라 사진을 바꾸면 새로 받는다.
  final Map<String, Future<Uint8List>> _photos = {};
  static const _maxCachedPhotos = 30;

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
    _photos.clear();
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
  Future<ActivityRecord> create({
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
    return _put(json);
  }

  /// 실패하면 [ApiException]을 던진다.
  Future<ActivityRecord> update(ActivityRecord record, Review review) async {
    final json = await _auth.authorized(
      (token) => _api.put(
        '/records/${record.id}',
        token: token,
        body: review.toJson(),
      ),
    );
    return _put(json);
  }

  /// 실패하면 [ApiException]을 던진다.
  Future<void> delete(ActivityRecord record) async {
    await _auth.authorized(
      (token) => _api.delete('/records/${record.id}', token: token),
    );
    _records = _records?.where((r) => r.id != record.id).toList();
    notifyListeners();
  }

  /// 실패하면 [ApiException]을 던진다.
  Future<ActivityRecord> setPhoto(
    ActivityRecord record,
    Uint8List bytes,
  ) async {
    final json = await _auth.authorized(
      (token) => _api.putFile(_photoPath(record), token: token, bytes: bytes),
    );
    return _put(json);
  }

  /// 실패하면 [ApiException]을 던진다.
  Future<ActivityRecord> removePhoto(ActivityRecord record) async {
    final json = await _auth.authorized(
      (token) => _api.delete(_photoPath(record), token: token),
    );
    return _put(json);
  }

  /// 사진이 있는 기록에만 쓴다. 실패하면 [ApiException]을 던진다.
  Future<Uint8List> loadPhoto(ActivityRecord record) {
    final version = record.photoVersion!;
    final cached = _photos.remove(version);
    // 다시 넣어 가장 최근에 본 사진으로 만든다.
    if (cached != null) return _photos[version] = cached;

    if (_photos.length >= _maxCachedPhotos) _photos.remove(_photos.keys.first);
    final photo = _auth.authorized(
      (token) => _api.getFile(_photoPath(record), token: token),
    );
    _photos[version] = photo;
    // 실패한 결과를 기억하면 다시 볼 수 없으므로 지운다.
    photo.then<void>((_) {}, onError: (_) => _photos.remove(version));
    return photo;
  }

  String _photoPath(ActivityRecord record) => '/records/${record.id}/photo';

  ActivityRecord _put(Map<String, dynamic> json) {
    final saved = ActivityRecord.fromJson(
      json['record'] as Map<String, dynamic>,
    );
    final current = _records;
    // 목록을 아직 못 불러왔다면 일부만 보이지 않도록 다시 불러온다.
    if (current == null) {
      load();
      return saved;
    }
    _records = [saved, ...current.where((r) => r.id != saved.id)]
      ..sort((a, b) {
        final byDate = b.review.doneOn.compareTo(a.review.doneOn);
        return byDate != 0 ? byDate : b.id.compareTo(a.id);
      });
    notifyListeners();
    return saved;
  }
}
