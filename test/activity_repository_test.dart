import 'package:flutter_test/flutter_test.dart';
import 'package:whatnext/data/activity_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('활동 데이터가 모두 올바르게 읽힌다', () async {
    final activities = await const AssetActivityRepository().fetchAll();

    expect(activities, isNotEmpty);
    expect(activities.map((a) => a.id).toSet(), hasLength(activities.length));
    for (final a in activities) {
      expect(a.estimatedCost, greaterThanOrEqualTo(0), reason: a.id);
      expect(a.durationMinutes, greaterThan(0), reason: a.id);
      expect(a.companions, isNotEmpty, reason: a.id);
      expect(a.moods, isNotEmpty, reason: a.id);
    }
  });
}
