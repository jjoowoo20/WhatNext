import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:whatnext/data/activity_repository.dart';
import 'package:whatnext/features/auth/auth_controller.dart';
import 'package:whatnext/features/my/my_screen.dart';

import 'support/fake_auth.dart';

http.Response _json(int status, Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

void main() {
  const user = {'id': 1, 'email': 'a@example.com', 'nickname': '민수'};
  late MemoryTokenStore store;
  late AuthController auth;
  late List<String> requests;

  setUp(() async {
    store = MemoryTokenStore('saved');
    requests = [];
    auth = fakeAuth((request) async {
      if (request.method == 'GET') return _json(200, {'user': user});
      requests.add('${request.method} ${request.url.path}');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if ((body['currentPassword'] ?? body['password']) != 'password-1') {
        return _json(403, {'error': '지금 비밀번호가 맞지 않아요.'});
      }
      return request.url.path == '/me/password'
          ? _json(200, {'token': 'new', 'user': user})
          : http.Response('', 204);
    }, tokenStore: store);
    await auth.restore();
  });

  Future<void> pumpMy(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: MyScreen(
        auth: auth,
        records: fakeRecords(auth),
        photos: FakePhotoSource(),
        favorites: fakeFavorites(auth),
        activityRepository: const AssetActivityRepository(),
        onRecord: (_) {},
        onFindPlaces: (_) {},
      ),
    ),
  );

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  testWidgets('비밀번호를 바꾸고 새 토큰으로 이어 간다', (tester) async {
    await pumpMy(tester);
    await tapText(tester, '비밀번호 변경');

    await tester.enterText(field('지금 비밀번호'), 'wrong');
    await tester.enterText(field('새 비밀번호'), 'password-2');
    await tester.enterText(field('새 비밀번호 확인'), 'password-3');
    await tapText(tester, '바꾸기');
    expect(find.text('새 비밀번호와 달라요.'), findsOneWidget);
    expect(requests, isEmpty);

    await tester.enterText(field('새 비밀번호 확인'), 'password-2');
    await tapText(tester, '바꾸기');
    expect(find.text('지금 비밀번호가 맞지 않아요.'), findsOneWidget);
    // 비밀번호를 틀렸다고 로그아웃되면 안 된다.
    expect(auth.status, AuthStatus.signedIn);
    expect(store.token, 'saved');

    await tester.enterText(field('지금 비밀번호'), 'password-1');
    await tapText(tester, '바꾸기');
    expect(find.text('비밀번호를 바꿨어요.'), findsOneWidget);
    expect(find.text('민수'), findsOneWidget);
    expect(store.token, 'new');
  });

  testWidgets('비밀번호를 확인한 뒤 탈퇴하고 로그아웃한다', (tester) async {
    await pumpMy(tester);
    await tapText(tester, '회원 탈퇴');

    await tapText(tester, '모두 지우고 탈퇴하기');
    expect(find.text('비밀번호를 입력해 주세요.'), findsOneWidget);
    expect(requests, isEmpty);

    await tester.enterText(field('비밀번호 확인'), 'wrong');
    await tapText(tester, '모두 지우고 탈퇴하기');
    expect(auth.status, AuthStatus.signedIn);

    await tester.enterText(field('비밀번호 확인'), 'password-1');
    await tapText(tester, '모두 지우고 탈퇴하기');
    expect(requests.last, 'POST /me/deletion');
    expect(auth.status, AuthStatus.signedOut);
    expect(store.token, isNull);
    expect(find.text('로그인'), findsOneWidget);
  });
}
