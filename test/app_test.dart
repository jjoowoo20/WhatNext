import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whatnext/app.dart';
import 'package:whatnext/data/activity_repository.dart';
import 'package:whatnext/models/activity.dart';

import 'support/fake_auth.dart';

class _FakeRepository implements ActivityRepository {
  _FakeRepository({this.extra = const []});

  final List<Activity> extra;

  @override
  Future<List<Activity>> fetchAll() async => [
    const Activity(
      id: 'walk',
      name: '산책하기',
      estimatedCost: 0,
      durationMinutes: 30,
      companions: {Companion.alone},
      moods: {Mood.healing},
      isIndoor: false,
    ),
    ...extra,
  ];
}

Widget _app(ActivityRepository repository) {
  final auth = signedOutAuth();
  return WhatNextApp(
    auth: auth,
    records: fakeRecords(auth),
    favorites: fakeFavorites(auth),
    weather: unknownWeather(),
    places: FakePlaceSource(),
    location: FakeLocationSource(),
    activityRepository: repository,
  );
}

void main() {
  testWidgets('다섯 개 탭을 이동할 수 있다', (tester) async {
    await tester.pumpWidget(_app(_FakeRepository()));

    const tabs = {
      '탐색': '집에서',
      '룰렛': '항목을 2개 이상 넣어 주세요.',
      '통계': '로그인하면 활동 통계를 볼 수 있어요.',
      '마이': '로그인하면 활동 기록과 즐겨찾기를 저장할 수 있어요.',
      '홈': '지금 어떤 상황이야?',
    };
    for (final MapEntry(key: label, value: content) in tabs.entries) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(find.text(content), findsOneWidget);
    }
  });

  testWidgets('상황을 모두 고르면 추천 결과를 볼 수 있다', (tester) async {
    await tester.pumpWidget(_app(_FakeRepository()));

    Future<void> choose(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await choose('30분');
    await choose('무료');
    await choose('혼자');
    expect(find.text('추천 받기'), findsNothing);
    await choose('힐링하고 싶음');
    await tester.tap(find.text('추천 받기'));
    await tester.pumpAndSettle();

    expect(find.text('산책하기'), findsOneWidget);
    expect(find.text('무료 · 약 30분'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
  });

  testWidgets('조건에 맞는 활동이 없으면 안내한다', (tester) async {
    await tester.pumpWidget(_app(_FakeRepository()));

    for (final label in ['30분', '무료', '가족', '심심함']) {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('추천 받기'));
    await tester.pumpAndSettle();

    expect(find.textContaining('조건에 맞는 활동이 없어요.'), findsOneWidget);
  });

  testWidgets('추천 활동을 룰렛에 넣고 돌릴 수 있다', (tester) async {
    await tester.pumpWidget(
      _app(
        _FakeRepository(
          extra: const [
            Activity(
              id: 'nap',
              name: '낮잠 자기',
              estimatedCost: 0,
              durationMinutes: 30,
              companions: {Companion.alone},
              moods: {Mood.healing},
              isIndoor: true,
            ),
          ],
        ),
      ),
    );

    for (final label in ['30분', '무료', '혼자', '힐링하고 싶음', '추천 받기', '룰렛으로 정하기']) {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    expect(find.widgetWithText(InputChip, '산책하기'), findsOneWidget);
    expect(find.widgetWithText(InputChip, '낮잠 자기'), findsOneWidget);

    await tester.ensureVisible(find.text('돌리기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('돌리기'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('두구두구…'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.textContaining('당첨!'), findsOneWidget);

    await tester.tap(find.text('다시 뽑기'));
    await tester.pumpAndSettle();
    expect(find.textContaining('당첨!'), findsOneWidget);
  });

  testWidgets('홈은 긴 화면을 채우고 짧은 화면에서는 스크롤된다', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final (size, fills) in const [
      (Size(390, 845), true),
      (Size(320, 480), false),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(_app(_FakeRepository()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final gap =
          tester.getTopLeft(find.byType(FilledButton)).dy -
          tester.getBottomLeft(find.text('실내')).dy;
      expect(gap < 60 && gap > 0, fills, reason: '$size $gap');
      await tester.ensureVisible(find.text('실내'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('실내'));
    }
  });
}
