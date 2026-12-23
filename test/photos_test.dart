import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:whatnext/data/photo_source.dart';
import 'package:whatnext/features/auth/auth_controller.dart';
import 'package:whatnext/features/records/record_form_screen.dart';
import 'package:whatnext/features/records/record_photo.dart';
import 'package:whatnext/features/records/records_controller.dart';
import 'package:whatnext/features/records/records_screen.dart';

import 'support/fake_auth.dart';

/// 1×1 PNG.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9'
  'awAAAABJRU5ErkJggg==',
);

/// 기록 하나와 그 사진을 담는 가짜 서버.
class _FakeServer {
  Map<String, dynamic>? record;
  Uint8List? photo;
  int created = 0;
  int downloads = 0;
  bool failUploads = false;
  int _version = 0;

  Future<http.Response> handle(http.Request request) async {
    final isPhoto = request.url.path.endsWith('/photo');
    switch ((request.method, isPhoto)) {
      case ('GET', false):
        return _json(200, {
          'records': [?record],
        });
      case ('POST', false):
        created++;
        record = {'id': 1, ..._body(request), 'photoVersion': null};
      case ('PUT', false):
        record!.addAll(_body(request));
      case ('PUT', true):
        if (failUploads) return _json(500, {'error': '서버 오류'});
        photo = request.bodyBytes;
        record!['photoVersion'] = 'v${++_version}';
      case ('DELETE', true):
        photo = null;
        record!['photoVersion'] = null;
      case ('GET', true):
        downloads++;
        return http.Response.bytes(photo!, 200);
    }
    return _json(200, {'record': record});
  }

  static Map<String, dynamic> _body(http.Request request) =>
      jsonDecode(request.body) as Map<String, dynamic>;

  static http.Response _json(int status, Object body) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);
}

void main() {
  late _FakeServer server;
  late AuthController auth;
  late RecordsController records;

  setUp(() async {
    server = _FakeServer();
    auth = fakeAuth(
      (_) async => http.Response(
        '{"user": {"id": 1, "email": "a@example.com", "nickname": "a"}}',
        200,
      ),
      tokenStore: MemoryTokenStore('saved'),
    );
    await auth.restore();
    records = fakeRecords(auth, server.handle);
    await records.load();
  });

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> pumpForm(WidgetTester tester, PhotoSource photos) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RecordFormScreen.create(
          auth: auth,
          records: records,
          photos: photos,
          activityName: '볼링',
        ),
      ),
    );
    await tester.tap(find.byTooltip('5점'));
    await tester.enterText(find.byType(TextFormField).at(0), '60');
    await tester.enterText(find.byType(TextFormField).at(1), '0');
  }

  testWidgets('사진이 실패하면 기록을 중복해서 만들지 않고 다시 올린다', (tester) async {
    server.failUploads = true;
    await pumpForm(tester, FakePhotoSource(photo: _png));
    await tapText(tester, '사진 추가 (선택)');
    expect(find.byType(PhotoImage), findsOneWidget);

    await tapText(tester, '저장');
    expect(find.textContaining('기록은 저장했지만'), findsOneWidget);
    expect(server.photo, isNull);

    server.failUploads = false;
    await tapText(tester, '저장');
    expect(server.created, 1);
    expect(server.photo, _png);
    expect(records.records!.single.photoVersion, 'v1');
  });

  testWidgets('목록에서 사진을 보고, 기록을 고치며 뺄 수 있다', (tester) async {
    server
      ..record = {
        'id': 1,
        'activityId': null,
        'activityName': '볼링',
        'rating': 5,
        'comment': '',
        'durationMinutes': 60,
        'cost': 0,
        'doneOn': '2026-12-20',
        'photoVersion': 'v0',
      }
      ..photo = _png;
    await records.load();
    await tester.pumpWidget(
      MaterialApp(
        home: RecordsScreen(
          auth: auth,
          records: records,
          photos: FakePhotoSource(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PhotoImage), findsOneWidget);

    await tapText(tester, '볼링');
    expect(find.byType(PhotoImage), findsOneWidget);
    // 목록에서 받은 사진을 다시 받지 않는다.
    expect(server.downloads, 1);

    await tapText(tester, '사진 빼기');
    expect(server.photo, isNotNull, reason: '저장하기 전에는 지우지 않는다');
    await tapText(tester, '저장');
    expect(server.photo, isNull);
    expect(find.byType(PhotoImage), findsNothing);
  });

  testWidgets('카메라와 앨범을 고를 수 있고, 거부하면 이유를 보여준다', (tester) async {
    final photos = FakePhotoSource(photo: _png, hasCamera: true);
    await pumpForm(tester, photos);
    await tapText(tester, '사진 추가 (선택)');
    await tapText(tester, '사진 찍기');
    expect(photos.usedCamera, isTrue);

    photos.error = const PhotoException('사진 권한이 꺼져 있어요.');
    await tapText(tester, '사진 바꾸기');
    await tapText(tester, '앨범에서 고르기');
    expect(photos.usedCamera, isFalse);
    expect(find.text('사진 권한이 꺼져 있어요.'), findsOneWidget);
    // 새 사진을 못 가져와도 먼저 고른 사진은 남는다.
    expect(find.byType(PhotoImage), findsOneWidget);
  });
}
