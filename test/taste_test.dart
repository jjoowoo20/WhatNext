import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whatnext/data/activity_repository.dart';
import 'package:whatnext/features/explore/explore_screen.dart';
import 'package:whatnext/models/activity.dart';
import 'package:whatnext/models/activity_record.dart';
import 'package:whatnext/models/situation.dart';
import 'package:whatnext/services/recommender.dart';
import 'package:whatnext/services/taste_profile.dart';

import 'support/fake_auth.dart';

Activity _activity(String id, Mood mood, {bool isIndoor = true}) => Activity(
  id: id,
  name: id,
  estimatedCost: 0,
  durationMinutes: 60,
  companions: {Companion.alone},
  moods: {mood},
  isIndoor: isIndoor,
);

ActivityRecord _record(String? id, int rating) => ActivityRecord(
  id: 0,
  activityId: id,
  activityName: id ?? '직접 추가',
  review: Review(
    rating: rating,
    comment: '',
    durationMinutes: 60,
    cost: 0,
    doneOn: DateTime(2026),
  ),
);

void main() {
  final run = _activity('run', Mood.active, isIndoor: false);
  final bike = _activity('bike', Mood.active, isIndoor: false);
  final nap = _activity('nap', Mood.tired);
  final music = _activity('music', Mood.tired);
  final activities = [run, bike, nap, music];

  group('취향 학습', () {
    test('근거가 3개보다 적거나 앱에 없는 활동뿐이면 판단하지 않는다', () {
      expect(
        TasteProfile.from(
          activities: activities,
          records: [
            _record('run', 5),
            for (var i = 0; i < 5; i++) _record(null, 5),
          ],
          favoriteIds: ['bike', 'removed'],
        ),
        isNull,
      );
    });

    test('해본 활동은 물론 비슷한 활동의 점수도 바뀐다', () {
      final taste = TasteProfile.from(
        activities: activities,
        records: [_record('run', 5), _record('run', 5), _record('nap', 1)],
        favoriteIds: const [],
      )!;
      expect(taste.fit(run), greaterThan(taste.fit(bike)));
      expect(taste.fit(bike), greaterThan(0.5));
      expect(taste.fit(music), lessThan(0.5));
      expect(taste.fit(nap), lessThan(taste.fit(music)));
      for (final a in activities) {
        expect(taste.fit(a), inInclusiveRange(0, 1));
      }
    });

    test('즐겨찾기도 취향에 반영한다', () {
      final taste = TasteProfile.from(
        activities: activities,
        records: [_record('nap', 3), _record('nap', 3)],
        favoriteIds: ['bike'],
      )!;
      expect(taste.fit(run), greaterThan(taste.fit(music)));
    });

    test('추천 순위와 이유에 반영한다', () {
      const situation = Situation(
        companion: Companion.alone,
        mood: Mood.healing,
      );
      final plain = const Recommender().recommend(activities, situation);
      expect(plain.map((r) => r.score).toSet(), hasLength(1));

      final taste = TasteProfile.from(
        activities: activities,
        records: [for (var i = 0; i < 4; i++) _record('nap', 5)],
        favoriteIds: const [],
      );
      final results = Recommender(
        taste: taste,
      ).recommend(activities, situation);
      expect(results.first.activity.id, 'nap');
      expect(results.first.reasons, contains('취향 저격'));
      expect(results.last.reasons, isNot(contains('취향 저격')));
    });

    test('특징별 평균 별점을 높은 순서로 보여준다', () {
      final traits = TasteTrait.from(
        activities: activities,
        records: [_record('run', 5), _record('nap', 2), _record('music', 3)],
      );
      expect(traits.first.averageRating, 5);
      expect(traits.last.averageRating, 2.5);
      expect(traits.map((t) => t.label), containsAll(['활동적인', '실내']));
      expect(
        TasteTrait.from(activities: activities, records: [_record('run', 5)]),
        isEmpty,
      );
    });
  });

  testWidgets('탐색에서 분류와 이름으로 찾을 수 있다', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final auth = signedOutAuth();
    final recorded = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ExploreScreen(
          activityRepository: const AssetActivityRepository(),
          favorites: fakeFavorites(auth),
          onRecord: recorded.add,
          onFindPlaces: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('노래방 가기'), findsOneWidget);

    await tester.tap(find.text('실외'));
    await tester.pumpAndSettle();
    expect(find.text('노래방 가기'), findsNothing);
    expect(find.text('농구하기'), findsOneWidget);

    // 띄어쓰기가 달라도 찾는다.
    await tester.enterText(find.byType(TextField), '동네산책');
    await tester.pumpAndSettle();
    await tester.tap(find.text('해봤어요'));
    expect(recorded, ['동네 산책하기']);

    await tester.enterText(find.byType(TextField), '노래방');
    await tester.pumpAndSettle();
    expect(find.text('찾는 활동이 없어요.'), findsOneWidget);
  });
}
