import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:whatnext/data/api_client.dart';
import 'package:whatnext/data/token_store.dart';
import 'package:whatnext/features/auth/auth_controller.dart';
import 'package:whatnext/features/favorites/favorites_controller.dart';
import 'package:whatnext/features/records/records_controller.dart';

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.token]);

  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async => this.token = token;

  @override
  Future<void> clear() async => token = null;
}

RecordsController fakeRecords(
  AuthController auth, [
  MockClientHandler? handler,
]) => RecordsController(
  api: ApiClient(
    baseUrl: 'http://test',
    client: MockClient(
      handler ?? (_) async => http.Response('{"records": []}', 200),
    ),
  ),
  auth: auth,
);

FavoritesController fakeFavorites(
  AuthController auth, [
  MockClientHandler? handler,
]) => FavoritesController(
  api: ApiClient(
    baseUrl: 'http://test',
    client: MockClient(
      handler ?? (_) async => http.Response('{"activityIds": []}', 200),
    ),
  ),
  auth: auth,
);

AuthController fakeAuth(MockClientHandler handler, {TokenStore? tokenStore}) =>
    AuthController(
      api: ApiClient(baseUrl: 'http://test', client: MockClient(handler)),
      tokenStore: tokenStore ?? MemoryTokenStore(),
    );

/// 서버 없이 로그아웃 상태로 시작한다.
AuthController signedOutAuth() =>
    fakeAuth((_) async => http.Response('', 500))..restore();
