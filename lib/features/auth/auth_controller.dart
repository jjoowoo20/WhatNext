import 'package:flutter/foundation.dart';

import '../../data/api_client.dart';
import '../../data/token_store.dart';
import '../../models/user.dart';

enum AuthStatus {
  /// 저장된 로그인 정보를 확인하는 중.
  restoring,
  signedOut,
  signedIn,

  /// 저장된 로그인 정보는 있지만 서버에 확인하지 못했다.
  unreachable,
}

/// 로그인 상태를 앱 전체에 알린다.
class AuthController extends ChangeNotifier {
  AuthController({required ApiClient api, required TokenStore tokenStore})
    : _api = api,
      _tokenStore = tokenStore;

  final ApiClient _api;
  final TokenStore _tokenStore;

  AuthStatus _status = AuthStatus.restoring;
  AuthStatus get status => _status;

  User? _user;
  User? get user => _user;

  /// 앱을 다시 켰을 때 저장된 토큰으로 로그인을 이어 간다.
  Future<void> restore() async {
    _set(AuthStatus.restoring);
    final token = await _tokenStore.read();
    if (token == null) return _set(AuthStatus.signedOut);
    try {
      final json = await _api.get('/me', token: token);
      _set(AuthStatus.signedIn, _parseUser(json));
    } on ApiException catch (e) {
      if (!e.isUnauthorized) return _set(AuthStatus.unreachable);
      await _tokenStore.clear();
      _set(AuthStatus.signedOut);
    }
  }

  /// 실패하면 [ApiException]을 던진다.
  Future<void> login({required String email, required String password}) =>
      _authenticate('/auth/login', {'email': email, 'password': password});

  /// 실패하면 [ApiException]을 던진다.
  Future<void> signUp({
    required String email,
    required String password,
    required String nickname,
  }) => _authenticate('/auth/signup', {
    'email': email,
    'password': password,
    'nickname': nickname,
  });

  Future<void> logout() async {
    await _tokenStore.clear();
    _set(AuthStatus.signedOut);
  }

  /// 기록이 채워진 임시 계정으로 시작한다. 실패하면 [ApiException]을 던진다.
  Future<void> startDemo() => _authenticate('/auth/demo', const {});

  /// 다른 기기의 로그인은 풀리고 이 기기만 이어진다. 실패하면 [ApiException]을 던진다.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final json = await authorized(
      (token) => _api.put(
        '/me/password',
        token: token,
        body: {'currentPassword': currentPassword, 'newPassword': newPassword},
      ),
    );
    await _signIn(json);
  }

  /// 서버의 모든 데이터를 지우고 로그아웃한다. 실패하면 [ApiException]을 던진다.
  Future<void> deleteAccount({required String password}) async {
    await authorized(
      (token) =>
          _api.post('/me/deletion', token: token, body: {'password': password}),
    );
    await logout();
  }

  /// 저장된 토큰으로 요청한다. 토큰이 만료됐으면 로그아웃하고 오류를 그대로 던진다.
  Future<T> authorized<T>(Future<T> Function(String token) request) async {
    final token = await _tokenStore.read();
    if (token == null) {
      throw const ApiException('로그인이 필요해요.', statusCode: 401);
    }
    try {
      return await request(token);
    } on ApiException catch (e) {
      if (e.isUnauthorized) await logout();
      rethrow;
    }
  }

  Future<void> _authenticate(String path, Map<String, dynamic> body) async {
    await _signIn(await _api.post(path, body: body));
  }

  /// 서버가 새로 준 토큰을 저장하고 로그인 상태로 바꾼다.
  Future<void> _signIn(Map<String, dynamic> json) async {
    await _tokenStore.write(json['token'] as String);
    _set(AuthStatus.signedIn, _parseUser(json));
  }

  User _parseUser(Map<String, dynamic> json) =>
      User.fromJson(json['user'] as Map<String, dynamic>);

  void _set(AuthStatus status, [User? user]) {
    _status = status;
    _user = user;
    notifyListeners();
  }
}
