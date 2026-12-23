import 'package:flutter_test/flutter_test.dart';
import 'package:whatnext/core/formatters.dart';

void main() {
  test('비용, 시간, 날짜를 읽기 쉽게 표시한다', () {
    expect(formatAmount(0), '0원');
    expect(formatWon(0), '무료');
    expect(formatWon(500), '500원');
    expect(formatWon(1234567), '1,234,567원');
    expect(formatEstimatedCost(0), '무료');
    expect(formatEstimatedCost(8000), '예상 8,000원');
    expect(formatMinutes(150), '2시간 30분');
    expect(formatEstimatedDuration(30), '약 30분');
    expect(formatEstimatedDuration(60), '약 1시간');
    expect(formatDistance(350), '350m');
    expect(formatDistance(1240), '1.2km');
    expect(formatDate(DateTime(2026, 12, 3)), '2026. 12. 3.');
  });
}
