import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whatnext/features/roulette/roulette_items.dart';
import 'package:whatnext/features/roulette/roulette_math.dart';
import 'package:whatnext/features/roulette/roulette_screen.dart';

void main() {
  group('회전 계산', () {
    test('화살표가 가리키는 칸을 찾는다', () {
      expect(indexAtPointer(0, 4), 0);
      // 시계 방향으로 돌면 마지막 칸부터 화살표에 닿는다.
      expect(indexAtPointer(0.1, 4), 3);
      expect(indexAtPointer(pi / 2 + 0.1, 4), 2);
      expect(indexAtPointer(2 * pi + 0.1, 4), 3);
    });

    test('모든 칸이 고르게 나오고 최소 6바퀴를 돈다', () {
      final random = Random(1);
      for (var count = 2; count <= RouletteItems.maxCount; count++) {
        final hits = List.filled(count, 0);
        var rotation = 0.0;
        for (var i = 0; i < count * 1000; i++) {
          final next = randomLanding(
            current: rotation,
            count: count,
            random: random,
          );
          expect(next - rotation, greaterThan(6 * 2 * pi - 1e-6));
          expect(next - rotation, lessThan(7 * 2 * pi + 1e-6));
          hits[indexAtPointer(next, count)]++;
          rotation = next % (2 * pi);
        }
        for (final h in hits) {
          expect(h, inInclusiveRange(850, 1150), reason: '$count칸: $hits');
        }
      }
    });
  });

  group('항목 관리', () {
    test('공백, 중복, 최대 개수를 막는다', () {
      final items = RouletteItems();
      expect(items.add('  '), isNotNull);
      expect(items.add(' 떡볶이 '), isNull);
      expect(items.add('떡볶이'), isNotNull);
      expect(items.names, ['떡볶이']);
      for (var i = items.names.length; i < RouletteItems.maxCount; i++) {
        expect(items.add('$i'), isNull);
      }
      expect(items.add('초과'), isNotNull);
      expect(items.names, hasLength(RouletteItems.maxCount));
    });
  });

  group('룰렛 화면', () {
    Future<RouletteItems> pumpScreen(
      WidgetTester tester,
      List<String> names,
    ) async {
      final items = RouletteItems()..replaceAll(names);
      await tester.pumpWidget(
        MaterialApp(
          home: RouletteScreen(
            items: items,
            onRecord: (_) {},
            placesActionFor: (_) => null,
          ),
        ),
      );
      return items;
    }

    testWidgets('항목을 추가하고 삭제할 수 있다', (tester) async {
      final items = await pumpScreen(tester, ['A']);

      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'A');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('이미 있는 항목이에요.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'B');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(items.names, ['A', 'B']);
      expect(find.text('이미 있는 항목이에요.'), findsNothing);

      final delete = find.byTooltip('삭제').first;
      await tester.ensureVisible(delete);
      await tester.pumpAndSettle();
      await tester.tap(delete);
      await tester.pumpAndSettle();
      expect(items.names, ['B']);
    });

    testWidgets('도는 중에 항목이 바뀌면 회전을 취소한다', (tester) async {
      final items = await pumpScreen(tester, ['A', 'B', 'C']);
      await tester.ensureVisible(find.text('돌리기'));
      await tester.tap(find.text('돌리기'));
      await tester.pump(const Duration(seconds: 1));

      items.replaceAll(['D', 'E']);
      await tester.pumpAndSettle();

      expect(find.textContaining('당첨!'), findsNothing);
      expect(find.text('룰렛을 돌려 보세요!'), findsOneWidget);
    });
  });
}
