import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:whatnext/app.dart';
import 'package:whatnext/data/api_client.dart';
import 'package:whatnext/features/auth/auth_controller.dart';
import 'package:whatnext/features/favorites/favorite_button.dart';
import 'package:whatnext/features/favorites/favorites_controller.dart';

import 'support/fake_auth.dart';

http.Response _json(int status, Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

/// 로그인에 항상 성공하는 인증.
AuthController _auth({String? savedToken}) => fakeAuth(
  (_) async => _json(200, {
    'token': 'new',
    'user': {'id': 1, 'email': 'a@example.com', 'nickname': '민수'},
  }),
  tokenStore: MemoryTokenStore(savedToken),
);

void main() {
  late List<String> saved;
  late bool failChanges;

  setUp(() {
    saved = [];
    failChanges = false;
  });

  Future<http.Response> handle(http.Request request) async {
    if (request.method == 'GET') return _json(200, {'activityIds': saved});
    if (failChanges) return _json(500, {'error': '실패했어요.'});
    final id = request.url.pathSegments.last;
    saved.remove(id);
    if (request.method == 'PUT') saved.insert(0, id);
    return http.Response('', 204);
  }

  testWidgets('하트를 눌러 저장하고 마이 탭에서 해제할 수 있다', (tester) async {
    final auth = _auth(savedToken: 'saved');
    await auth.restore();
    await tester.pumpWidget(
      WhatNextApp(
        auth: auth,
        records: fakeRecords(auth),
        favorites: fakeFavorites(auth, handle),
        weather: unknownWeather(),
        places: FakePlaceSource(),
        location: FakeLocationSource(),
      ),
    );

    Future<void> tapText(String text) async {
      await tester.ensureVisible(find.text(text).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(text).last);
      await tester.pumpAndSettle();
    }

    for (final label in ['30분', '무료', '혼자', '피곤함', '추천 받기']) {
      await tapText(label);
    }
    await tester.tap(find.byTooltip('즐겨찾기 추가').first);
    await tester.pumpAndSettle();
    expect(saved, hasLength(1));
    expect(find.byTooltip('즐겨찾기 해제'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapText('마이');
    await tapText('즐겨찾기');
    await tester.tap(find.byTooltip('즐겨찾기 해제'));
    await tester.pumpAndSettle();
    expect(saved, isEmpty);
    expect(find.textContaining('아직 즐겨찾기가 없어요.'), findsOneWidget);
  });

  Future<void> pumpButton(WidgetTester tester, FavoritesController favorites) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FavoriteButton(favorites: favorites, activityId: 'walk'),
          ),
        ),
      );

  testWidgets('실패하면 하트를 되돌리고 이유를 보여준다', (tester) async {
    failChanges = true;
    final auth = _auth(savedToken: 'saved');
    await auth.restore();
    await pumpButton(tester, fakeFavorites(auth, handle));

    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();

    expect(find.text('실패했어요.'), findsOneWidget);
    expect(find.byTooltip('즐겨찾기 추가'), findsOneWidget);
  });

  testWidgets('로그아웃 상태면 로그인한 뒤 이어서 저장한다', (tester) async {
    final auth = _auth();
    await auth.restore();
    // 이미 저장해 둔 다른 활동도 그대로 남아야 한다.
    saved = ['bowling'];
    await pumpButton(tester, fakeFavorites(auth, handle));

    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, '이메일'),
      'a@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, '비밀번호'),
      'password-1',
    );
    await tester.tap(find.text('로그인하기'));
    await tester.pumpAndSettle();

    expect(saved, ['walk', 'bowling']);
    expect(find.byTooltip('즐겨찾기 해제'), findsOneWidget);
  });

  test('불러오는 중 로그아웃하면 이전 계정의 목록을 버린다', () async {
    final auth = _auth(savedToken: 'saved');
    await auth.restore();
    final response = Completer<http.Response>();
    final favorites = fakeFavorites(auth, (_) => response.future);
    final loading = favorites.load();

    await auth.logout();
    response.complete(
      _json(200, {
        'activityIds': ['walk'],
      }),
    );
    await loading;

    expect(favorites.ids, isNull);
    await expectLater(
      favorites.setFavorite('walk', true),
      throwsA(isA<ApiException>()),
    );
  });
}
