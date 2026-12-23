import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:whatnext/app.dart';
import 'package:whatnext/features/auth/auth_controller.dart';
import 'package:whatnext/features/records/record_form_screen.dart';
import 'package:whatnext/features/records/records_controller.dart';
import 'package:whatnext/models/activity_record.dart';

import 'support/fake_auth.dart';

http.Response _json(int status, Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

/// 메모리에 기록을 담아 두는 가짜 서버.
class _FakeRecordsServer {
  final List<Map<String, dynamic>> rows = [];
  int _nextId = 1;
  int? failWith;

  Future<http.Response> handle(http.Request request) async {
    final failure = failWith;
    if (failure != null) return _json(failure, {'error': '실패했어요.'});
    expect(request.headers['Authorization'], 'Bearer saved');
    final id = int.tryParse(request.url.pathSegments.last);
    switch (request.method) {
      case 'GET':
        return _json(200, {'records': rows});
      case 'POST':
        final row = {
          'id': _nextId++,
          ...jsonDecode(request.body) as Map<String, dynamic>,
        };
        rows.add(row);
        return _json(201, {'record': row});
      case 'PUT':
        final row = rows.singleWhere((r) => r['id'] == id)
          ..addAll(jsonDecode(request.body) as Map<String, dynamic>);
        return _json(200, {'record': row});
      case 'DELETE':
        rows.removeWhere((r) => r['id'] == id);
        return http.Response('', 204);
    }
    throw StateError(request.method);
  }
}

Map<String, dynamic> _row(int id, String name, String doneOn) => {
  'id': id,
  'activityId': null,
  'activityName': name,
  'rating': 4,
  'comment': '좋았다',
  'durationMinutes': 90,
  'cost': 8000,
  'doneOn': doneOn,
};

Future<AuthController> _signedInAuth() async {
  final auth = fakeAuth(
    (_) async => _json(200, {
      'user': {'id': 1, 'email': 'a@example.com', 'nickname': '민수'},
    }),
    tokenStore: MemoryTokenStore('saved'),
  );
  await auth.restore();
  return auth;
}

void main() {
  late _FakeRecordsServer server;
  late AuthController auth;
  late RecordsController records;

  setUp(() async {
    server = _FakeRecordsServer();
    auth = await _signedInAuth();
    records = fakeRecords(auth, server.handle);
    await records.load();
  });

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('추천 활동을 기록하고, 고치고, 지울 수 있다', (tester) async {
    await tester.pumpWidget(
      WhatNextApp(
        auth: auth,
        records: records,
        favorites: fakeFavorites(auth),
        weather: unknownWeather(),
        places: FakePlaceSource(),
        location: FakeLocationSource(),
      ),
    );
    for (final label in ['30분', '무료', '혼자', '피곤함', '추천 받기']) {
      await tapText(tester, label);
    }
    await tester.tap(find.text('해봤어요').first);
    await tester.pumpAndSettle();

    await tapText(tester, '저장');
    expect(find.text('별점을 골라 주세요.'), findsOneWidget);
    expect(server.rows, isEmpty);

    await tester.tap(find.byTooltip('4점'));
    await tester.enterText(find.byType(TextField).last, ' 개운하다 ');
    await tapText(tester, '저장');

    expect(find.text('기록했어요.'), findsOneWidget);
    final row = server.rows.single;
    expect(row['activityId'], isNotNull);
    expect(row['rating'], 4);
    expect(row['comment'], '개운하다');
    expect(row['durationMinutes'], 30);
    expect(row['cost'], 0);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await tapText(tester, '마이');
    await tapText(tester, '내 활동 기록');
    expect(find.text('개운하다'), findsOneWidget);

    await tapText(tester, '개운하다');
    await tester.tap(find.byTooltip('2점'));
    await tapText(tester, '저장');
    expect(server.rows.single['rating'], 2);
    expect(find.bySemanticsLabel(RegExp('별점 2점')), findsOneWidget);

    await tapText(tester, '개운하다');
    await tester.tap(find.byTooltip('삭제'));
    await tester.pumpAndSettle();
    await tapText(tester, '삭제');
    expect(server.rows, isEmpty);
    expect(find.textContaining('아직 기록이 없어요.'), findsOneWidget);
  });

  testWidgets('저장에 실패하면 입력을 유지하고 이유를 보여준다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RecordFormScreen.create(
          auth: auth,
          records: records,
          photos: FakePhotoSource(),
          activityName: '떡볶이 먹기',
        ),
      ),
    );
    await tester.tap(find.byTooltip('5점'));
    await tapText(tester, '저장');
    expect(find.text('1~1440분'), findsOneWidget);
    expect(find.text('무료면 0원'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), '45');
    await tester.enterText(find.byType(TextFormField).at(1), '4000');
    server.failWith = 500;
    await tapText(tester, '저장');

    expect(find.text('실패했어요.'), findsOneWidget);
    expect(find.text('4000'), findsOneWidget);
  });

  testWidgets('로그아웃 상태면 저장할 때 로그인 화면을 보여준다', (tester) async {
    await auth.logout();
    await tester.pumpWidget(
      MaterialApp(
        home: RecordFormScreen.create(
          auth: auth,
          records: records,
          photos: FakePhotoSource(),
          activityName: '떡볶이 먹기',
        ),
      ),
    );
    await tester.tap(find.byTooltip('5점'));
    await tester.enterText(find.byType(TextFormField).at(0), '45');
    await tester.enterText(find.byType(TextFormField).at(1), '4000');
    await tapText(tester, '저장');

    expect(find.text('로그인하기'), findsOneWidget);
    expect(server.rows, isEmpty);
  });

  test('로그인하면 불러오고 로그아웃하면 비운다', () async {
    server.rows.add(_row(1, '산책하기', '2026-12-01'));
    await records.load();
    expect(records.records, hasLength(1));

    await auth.logout();
    expect(records.records, isNull);
  });

  test('날짜를 고치면 최근 순서를 다시 맞춘다', () async {
    server.rows.addAll([
      _row(2, '볼링', '2026-12-20'),
      _row(1, '산책', '2026-12-01'),
    ]);
    await records.load();
    final walk = records.records!.last;
    await records.update(
      walk,
      Review(
        rating: 5,
        comment: '',
        durationMinutes: 30,
        cost: 0,
        doneOn: DateTime(2026, 12, 21),
      ),
    );
    expect(records.records!.map((r) => r.activityName), ['산책', '볼링']);
  });

  test('토큰이 만료되면 로그아웃한다', () async {
    server.failWith = 401;
    await records.load();
    expect(auth.status, AuthStatus.signedOut);
  });
}
