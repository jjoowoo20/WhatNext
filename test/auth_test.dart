import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:whatnext/data/activity_repository.dart';
import 'package:whatnext/data/api_client.dart';
import 'package:whatnext/features/auth/auth_controller.dart';
import 'package:whatnext/features/my/my_screen.dart';

import 'support/fake_auth.dart';

http.Response _json(int status, Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

const _user = {'id': 1, 'email': 'a@example.com', 'nickname': '민수'};

void main() {
  group('AuthController', () {
    test('저장된 토큰으로 로그인을 이어 간다', () async {
      final auth = fakeAuth((request) async {
        expect(request.url.path, '/me');
        expect(request.headers['Authorization'], 'Bearer saved');
        return _json(200, {'user': _user});
      }, tokenStore: MemoryTokenStore('saved'));

      await auth.restore();

      expect(auth.status, AuthStatus.signedIn);
      expect(auth.user!.nickname, '민수');
    });

    test('만료된 토큰은 지우고 로그아웃한다', () async {
      final store = MemoryTokenStore('expired');
      final auth = fakeAuth(
        (_) async => _json(401, {'error': '다시 로그인해 주세요.'}),
        tokenStore: store,
      );

      await auth.restore();

      expect(auth.status, AuthStatus.signedOut);
      expect(store.token, isNull);
    });

    test('서버에 닿지 못하면 토큰을 지우지 않는다', () async {
      final store = MemoryTokenStore('saved');
      final auth = fakeAuth(
        (_) async => throw http.ClientException('offline'),
        tokenStore: store,
      );

      await auth.restore();

      expect(auth.status, AuthStatus.unreachable);
      expect(store.token, 'saved');
    });

    test('JSON이 아닌 오류 응답도 ApiException으로 바꾼다', () async {
      final auth = fakeAuth((_) async => http.Response('<html>', 502));
      await expectLater(
        auth.login(email: 'a@example.com', password: 'x'),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('마이 화면', () {
    testWidgets('가입하면 프로필이 보이고 로그아웃할 수 있다', (tester) async {
      final store = MemoryTokenStore();
      final auth = fakeAuth((request) async {
        expect(request.url.path, '/auth/signup');
        expect(jsonDecode(request.body), {
          'email': 'a@example.com',
          'password': 'password-1',
          'nickname': '민수',
        });
        return _json(201, {'token': 'new', 'user': _user});
      }, tokenStore: store);
      await auth.restore();
      await tester.pumpWidget(
        MaterialApp(
          home: MyScreen(
            auth: auth,
            records: fakeRecords(auth),
            favorites: fakeFavorites(auth),
            activityRepository: const AssetActivityRepository(),
            onRecord: (_) {},
            onFindPlaces: (_) {},
            photos: FakePhotoSource(),
          ),
        ),
      );

      await tester.tap(find.text('로그인'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('처음이에요. 가입할래요'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('회원가입하기'));
      await tester.pumpAndSettle();
      expect(find.text('이메일 형식을 확인해 주세요.'), findsOneWidget);

      Finder field(String label) => find.widgetWithText(TextFormField, label);
      await tester.enterText(field('이메일'), ' a@example.com ');
      await tester.enterText(field('닉네임'), '민수');
      await tester.enterText(field('비밀번호'), 'password-1');
      await tester.ensureVisible(find.text('회원가입하기'));
      await tester.tap(find.text('회원가입하기'));
      await tester.pumpAndSettle();

      expect(find.text('민수'), findsOneWidget);
      expect(store.token, 'new');

      await tester.tap(find.text('로그아웃'));
      await tester.pumpAndSettle();
      expect(find.text('로그인'), findsOneWidget);
      expect(store.token, isNull);
    });

    testWidgets('로그인에 실패하면 서버 메시지를 보여준다', (tester) async {
      final auth = fakeAuth(
        (_) async => _json(401, {'error': '이메일 또는 비밀번호가 맞지 않아요.'}),
      );
      await auth.restore();
      await tester.pumpWidget(
        MaterialApp(
          home: MyScreen(
            auth: auth,
            records: fakeRecords(auth),
            favorites: fakeFavorites(auth),
            activityRepository: const AssetActivityRepository(),
            onRecord: (_) {},
            onFindPlaces: (_) {},
            photos: FakePhotoSource(),
          ),
        ),
      );

      await tester.tap(find.text('로그인'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, '이메일'),
        'a@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, '비밀번호'),
        'wrong',
      );
      await tester.tap(find.text('로그인하기'));
      await tester.pumpAndSettle();

      expect(find.text('이메일 또는 비밀번호가 맞지 않아요.'), findsOneWidget);
      expect(auth.status, AuthStatus.signedOut);
    });
  });
}
