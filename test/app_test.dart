import 'package:flutter_test/flutter_test.dart';
import 'package:whatnext/app.dart';
import 'package:whatnext/data/activity_repository.dart';
import 'package:whatnext/models/activity.dart';

class _FakeRepository implements ActivityRepository {
  @override
  Future<List<Activity>> fetchAll() async => const [
    Activity(
      id: 'walk',
      name: '산책하기',
      estimatedCost: 0,
      durationMinutes: 30,
      companions: {Companion.alone},
      moods: {Mood.healing},
      isIndoor: false,
    ),
  ];
}

void main() {
  testWidgets('홈에 활동이 보이고 다섯 개 탭을 이동할 수 있다', (tester) async {
    await tester.pumpWidget(WhatNextApp(activityRepository: _FakeRepository()));
    await tester.pumpAndSettle();

    expect(find.text('산책하기'), findsOneWidget);
    expect(find.text('무료 · 약 30분'), findsOneWidget);

    const tabs = {
      '탐색': '내 주변 놀거리를 찾는 화면이에요.',
      '룰렛': '고민될 때 룰렛으로 정하는 화면이에요.',
      '통계': '내 활동 기록을 모아 보는 화면이에요.',
      '마이': '프로필과 즐겨찾기를 관리하는 화면이에요.',
      '홈': '지금 뭐 하지?',
    };
    for (final MapEntry(key: label, value: content) in tabs.entries) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(find.text(content), findsOneWidget);
    }
  });
}
