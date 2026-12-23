import 'package:flutter_test/flutter_test.dart';
import 'package:whatnext/data/activity_repository.dart';
import 'package:whatnext/models/activity.dart';
import 'package:whatnext/models/situation.dart';
import 'package:whatnext/services/recommender.dart';

Activity _activity(
  String id, {
  int cost = 0,
  int minutes = 60,
  Set<Companion> companions = const {Companion.friends},
  Set<Mood> moods = const {Mood.bored},
  bool isIndoor = true,
}) => Activity(
  id: id,
  name: id,
  estimatedCost: cost,
  durationMinutes: minutes,
  companions: companions,
  moods: moods,
  isIndoor: isIndoor,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const recommender = Recommender();

  test('예산, 시간, 인원, 장소가 맞지 않으면 제외한다', () {
    final results = recommender.recommend(
      [
        _activity('ok', cost: 5000),
        _activity('expensive', cost: 5001),
        _activity('long', minutes: 61),
        _activity('alone', companions: {Companion.alone}),
        _activity('outdoor', isIndoor: false),
      ],
      const Situation(
        availableMinutes: 60,
        budget: 5000,
        companion: Companion.friends,
        mood: Mood.bored,
        isIndoor: true,
      ),
    );

    expect(results.map((r) => r.activity.id), ['ok']);
  });

  test('기분, 시간, 예산에 잘 맞을수록 순위가 높다', () {
    final results = recommender.recommend(
      [
        _activity('wrongMood', moods: {Mood.tired}),
        _activity('short', minutes: 30),
        _activity('best'),
        _activity('fullBudget', cost: 10000),
      ],
      const Situation(
        availableMinutes: 60,
        budget: 10000,
        companion: Companion.friends,
        mood: Mood.bored,
      ),
    );

    expect(
      {for (final r in results) r.activity.id: r.score},
      // 60점 만점을 100점으로 환산한 값.
      {'best': 100, 'fullBudget': 88, 'short': 88, 'wrongMood': 67},
    );
    expect(results.first.activity.id, 'best');
    expect(results.last.activity.id, 'wrongMood');
  });

  test('실제 데이터로 어떤 조건을 골라도 추천이 나온다', () async {
    final activities = await const AssetActivityRepository().fetchAll();
    for (final minutes in [30, 60, 120, null]) {
      for (final budget in [0, 5000, 10000, null]) {
        for (final companion in Companion.values) {
          for (final mood in Mood.values) {
            for (final isIndoor in [null, true, false]) {
              final results = recommender.recommend(
                activities,
                Situation(
                  availableMinutes: minutes,
                  budget: budget,
                  companion: companion,
                  mood: mood,
                  isIndoor: isIndoor,
                ),
              );
              final reason = '$minutes $budget $companion $mood $isIndoor';
              expect(results, isNotEmpty, reason: reason);
              expect(
                results.every((r) => r.score >= 0 && r.score <= 100),
                isTrue,
                reason: reason,
              );
            }
          }
        }
      }
    }
  });
}
