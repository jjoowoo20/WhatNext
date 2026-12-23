import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:whatnext/data/activity_repository.dart';
import 'package:whatnext/features/stats/stats_screen.dart';
import 'package:whatnext/models/activity_record.dart';
import 'package:whatnext/services/record_stats.dart';

import 'support/fake_auth.dart';

var _nextId = 1;

ActivityRecord _record(
  String name,
  DateTime doneOn, {
  String? id,
  int rating = 4,
  int minutes = 60,
  int cost = 0,
}) => ActivityRecord(
  id: _nextId++,
  activityId: id,
  activityName: name,
  review: Review(
    rating: rating,
    comment: '',
    durationMinutes: minutes,
    cost: cost,
    doneOn: doneOn,
  ),
);

void main() {
  final now = DateTime(2026, 2, 10);

  test('합계와 평균을 계산한다', () {
    final stats = RecordStats.from([
      _record('볼링', now, rating: 5, minutes: 90, cost: 8000),
      _record('산책', now, rating: 2, minutes: 30),
    ], now: now);

    expect(stats.count, 2);
    expect(stats.averageRating, 3.5);
    expect(stats.totalMinutes, 120);
    expect(stats.totalCost, 8000);
  });

  test('해가 바뀌어도 최근 6개월을 순서대로 센다', () {
    final stats = RecordStats.from([
      _record('a', DateTime(2026, 2, 1)),
      _record('a', DateTime(2025, 12, 31)),
      _record('a', DateTime(2025, 12, 1)),
      _record('a', DateTime(2025, 9, 1)),
      // 범위 밖이거나 달만 같은 기록은 세지 않는다.
      _record('a', DateTime(2025, 8, 31)),
      _record('a', DateTime(2025, 2, 1)),
    ], now: now);

    expect(
      stats.monthlyCounts.map((m) => (m.month.year, m.month.month, m.count)),
      [
        (2025, 9, 1),
        (2025, 10, 0),
        (2025, 11, 0),
        (2025, 12, 2),
        (2026, 1, 0),
        (2026, 2, 1),
      ],
    );
  });

  test('같은 활동을 묶어 횟수와 지출 순위를 매긴다', () {
    final stats = RecordStats.from([
      _record('볼링장 가기', now, id: 'bowling', cost: 9000),
      // 이름이 바뀌었어도 id가 같으면 같은 활동이다.
      _record('볼링', now, id: 'bowling', cost: 8000),
      _record('떡볶이', now, rating: 5, cost: 4000),
      _record('떡볶이', now, rating: 5, cost: 4000),
      for (final name in ['a', 'b', 'c', 'd']) _record(name, now),
    ], now: now);

    expect(stats.mostDone, hasLength(5));
    // 횟수가 같으면 별점이 높은 쪽이 먼저다.
    expect(stats.mostDone.take(2).map((a) => (a.name, a.count)), [
      ('떡볶이', 2),
      ('볼링장 가기', 2),
    ]);
    expect(stats.mostSpent.map((a) => (a.name, a.totalCost)), [
      ('볼링장 가기', 17000),
      ('떡볶이', 8000),
    ]);
  });

  testWidgets('로그인한 사용자의 통계를 보여준다', (tester) async {
    final auth = fakeAuth(
      (_) async => http.Response(
        '{"user": {"id": 1, "email": "a@example.com", "nickname": "a"}}',
        200,
      ),
      tokenStore: MemoryTokenStore('saved'),
    );
    await auth.restore();
    final today = DateTime.now();
    final free = _record('산책하기', today, rating: 3);
    final records = fakeRecords(
      auth,
      (_) async => http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'records': [
              {
                'id': free.id,
                'activityId': null,
                'activityName': free.activityName,
                ...free.review.toJson(),
              },
            ],
          }),
        ),
        200,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: StatsScreen(
          auth: auth,
          records: records,
          activityRepository: const AssetActivityRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3.0점'), findsOneWidget);
    expect(find.text('0원'), findsOneWidget);
    expect(find.text('${today.month}월'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('1회 · 평균 3.0점'), 100);
    // 돈을 쓴 적이 없으면 지출 그래프는 숨긴다.
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('지출이 큰 활동'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
