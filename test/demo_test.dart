import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:whatnext/data/activity_repository.dart';
import 'package:whatnext/features/auth/auth_controller.dart';
import 'package:whatnext/features/auth/auth_screen.dart';
import 'package:whatnext/features/my/my_screen.dart';

import 'support/fake_auth.dart';

http.Response _json(int status, Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

void main() {
  late bool fail;
  late MemoryTokenStore store;
  late AuthController auth;

  setUp(() async {
    fail = false;
    store = MemoryTokenStore();
    auth = fakeAuth((request) async {
      expect(request.url.path, '/auth/demo');
      if (fail) return _json(503, {'error': '지금 체험하는 사람이 많아요.'});
      return _json(201, {
        'token': 'demo-token',
        'user': {
          'id': 9,
          'email': 'x@demo.invalid',
          'nickname': '체험 사용자',
          'isDemo': true,
        },
      });
    }, tokenStore: store);
    await auth.restore();
  });

  testWidgets('마이에서 둘러보기를 시작하고 끝낼 수 있다', (tester) async {
    await tester.pumpWidget(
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
    await tester.tap(find.text('가입 없이 둘러보기'));
    await tester.pumpAndSettle();

    expect(find.text('체험 사용자'), findsOneWidget);
    expect(find.text('체험 기록은 하루 뒤 사라져요.'), findsOneWidget);
    expect(find.textContaining('demo.invalid'), findsNothing);
    // 비밀번호가 없으므로 비밀번호를 묻는 메뉴는 보여주지 않는다.
    expect(find.text('비밀번호 변경'), findsNothing);
    expect(find.text('회원 탈퇴'), findsNothing);
    expect(store.token, 'demo-token');

    await tester.tap(find.text('체험 끝내기'));
    await tester.pumpAndSettle();
    expect(auth.status, AuthStatus.signedOut);
    expect(find.text('가입 없이 둘러보기'), findsOneWidget);
  });

  testWidgets('로그인 화면에서 시작하면 화면을 닫고, 실패하면 이유를 보여준다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => AuthScreen(auth: auth)),
            ),
            child: const Text('열기'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();

    fail = true;
    await tester.tap(find.text('가입 없이 둘러보기'));
    await tester.pumpAndSettle();
    expect(find.text('지금 체험하는 사람이 많아요.'), findsOneWidget);
    expect(auth.status, AuthStatus.signedOut);

    fail = false;
    await tester.tap(find.text('가입 없이 둘러보기'));
    await tester.pumpAndSettle();
    expect(auth.status, AuthStatus.signedIn);
    expect(find.text('열기'), findsOneWidget);
  });
}
