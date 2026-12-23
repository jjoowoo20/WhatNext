import 'package:flutter/foundation.dart';

import '../../data/api_client.dart';
import '../auth/auth_controller.dart';

/// 로그인한 사용자의 즐겨찾기. 로그인하면 불러오고 로그아웃하면 비운다.
class FavoritesController extends ChangeNotifier {
  FavoritesController({required ApiClient api, required this.auth})
    : _api = api {
    auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final ApiClient _api;
  final AuthController auth;
  int? _userId;
  Future<void>? _loading;

  Set<String>? _ids;

  /// 최근에 추가한 활동의 id부터. 아직 불러오지 못했으면 null.
  Set<String>? get ids => _ids;

  String? _loadError;
  String? get loadError => _loadError;

  bool contains(String activityId) => _ids?.contains(activityId) ?? false;

  @override
  void dispose() {
    auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    final userId = auth.user?.id;
    if (userId == _userId) return;
    _userId = userId;
    _loading = null;
    _ids = null;
    _loadError = null;
    notifyListeners();
    if (userId != null) load();
  }

  /// 이미 불러오는 중이면 그 결과를 함께 기다린다.
  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    final userId = _userId;
    _loadError = null;
    notifyListeners();
    Set<String>? ids;
    String? error;
    try {
      final json = await auth.authorized(
        (token) => _api.get('/favorites', token: token),
      );
      ids = (json['activityIds'] as List).cast<String>().toSet();
    } on ApiException catch (e) {
      error = e.message;
    }
    // 기다리는 동안 다른 계정으로 바뀌었으면 결과를 버린다.
    if (userId != _userId) return;
    _loading = null;
    _ids = ids ?? _ids;
    _loadError = error;
    notifyListeners();
  }

  /// 화면에 먼저 반영하고, 실패하면 되돌린 뒤 [ApiException]을 던진다.
  Future<void> setFavorite(String activityId, bool favorite) async {
    // 로그인 직후에는 목록이 아직 없을 수 있다.
    if (_ids == null) await load();
    final userId = _userId;
    if (_ids == null) {
      throw ApiException(_loadError ?? '즐겨찾기를 불러오지 못했어요.');
    }
    if (contains(activityId) == favorite) return;

    _apply(activityId, favorite);
    try {
      final path = '/favorites/$activityId';
      await auth.authorized<void>(
        (token) => favorite
            ? _api.put(path, token: token)
            : _api.delete(path, token: token),
      );
    } on ApiException {
      if (userId == _userId) _apply(activityId, !favorite);
      rethrow;
    }
  }

  void _apply(String activityId, bool favorite) {
    final others = {...?_ids}..remove(activityId);
    _ids = favorite ? {activityId, ...others} : others;
    notifyListeners();
  }
}
