String formatAmount(int won) {
  final digits = won.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => ',',
  );
  return '$digits원';
}

/// 활동 하나의 가격. 0원은 무료로 표시한다.
String formatWon(int won) => won == 0 ? '무료' : formatAmount(won);

String formatMinutes(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return [if (hours > 0) '$hours시간', if (rest > 0) '$rest분'].join(' ');
}

String formatEstimatedCost(int won) =>
    won == 0 ? formatWon(won) : '예상 ${formatWon(won)}';

String formatEstimatedDuration(int minutes) => '약 ${formatMinutes(minutes)}';

String formatDistance(int meters) =>
    meters < 1000 ? '${meters}m' : '${(meters / 1000).toStringAsFixed(1)}km';

String formatDate(DateTime date) => '${date.year}. ${date.month}. ${date.day}.';
