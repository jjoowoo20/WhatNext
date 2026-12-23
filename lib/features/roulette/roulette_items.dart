import 'package:flutter/foundation.dart';

/// 룰렛에 들어갈 항목. 추천 결과 화면과 룰렛 탭이 함께 쓴다.
class RouletteItems extends ChangeNotifier {
  static const minCount = 2;
  static const maxCount = 10;

  final List<String> _names = [];

  List<String> get names => List.unmodifiable(_names);

  void replaceAll(Iterable<String> names) {
    _names
      ..clear()
      ..addAll(names.toSet().take(maxCount));
    notifyListeners();
  }

  /// 추가하지 못하면 사용자에게 보여줄 이유를, 추가하면 null을 돌려준다.
  String? add(String input) {
    final name = input.trim();
    if (name.isEmpty) return '항목 이름을 입력해 주세요.';
    if (_names.contains(name)) return '이미 있는 항목이에요.';
    if (_names.length >= maxCount) return '최대 $maxCount개까지 넣을 수 있어요.';
    _names.add(name);
    notifyListeners();
    return null;
  }

  void remove(String name) {
    if (_names.remove(name)) notifyListeners();
  }
}
