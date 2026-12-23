import 'dart:math';

const _fullTurn = 2 * pi;

/// 회전판이 시계 방향으로 [rotation]만큼 돌았을 때 맨 위 화살표가 가리키는 칸.
///
/// 회전하지 않은 상태에서 0번 칸은 맨 위에서 시작해 시계 방향으로 이어진다.
int indexAtPointer(double rotation, int count) {
  final angle = -rotation % _fullTurn;
  return min(count - 1, angle ~/ (_fullTurn / count));
}

/// 무작위 칸에 멈추는 회전값. [current]에서 최소 [turns]바퀴를 더 돈다.
double randomLanding({
  required double current,
  required int count,
  required Random random,
  int turns = 6,
}) {
  final index = random.nextInt(count);
  // 경계선에 걸려 헷갈리지 않도록 칸의 안쪽에 멈춘다.
  final position = 0.15 + 0.7 * random.nextDouble();
  final angle = (index + position) * _fullTurn / count;
  return current + turns * _fullTurn + (-angle - current) % _fullTurn;
}
