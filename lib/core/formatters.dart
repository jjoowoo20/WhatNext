String formatWon(int won) {
  if (won == 0) return '무료';
  final digits = won.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => ',',
  );
  return '$digits원';
}

String formatMinutes(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return [if (hours > 0) '$hours시간', if (rest > 0) '$rest분'].join(' ');
}

String formatEstimatedCost(int won) =>
    won == 0 ? formatWon(won) : '예상 ${formatWon(won)}';

String formatEstimatedDuration(int minutes) => '약 ${formatMinutes(minutes)}';

String formatDate(DateTime date) => '${date.year}. ${date.month}. ${date.day}.';
