import 'package:flutter_test/flutter_test.dart';
import 'package:whatnext/core/formatters.dart';

void main() {
  test('비용과 시간을 읽기 쉽게 표시한다', () {
    expect(formatCost(0), '무료');
    expect(formatCost(500), '예상 500원');
    expect(formatCost(8000), '예상 8,000원');
    expect(formatCost(1234567), '예상 1,234,567원');
    expect(formatDuration(30), '약 30분');
    expect(formatDuration(60), '약 1시간');
    expect(formatDuration(150), '약 2시간 30분');
  });
}
