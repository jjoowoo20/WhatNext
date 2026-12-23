String formatCost(int won) {
  if (won == 0) return '무료';
  final digits = won.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => ',',
  );
  return '예상 $digits원';
}

String formatDuration(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return ['약', if (hours > 0) '$hours시간', if (rest > 0) '$rest분'].join(' ');
}
