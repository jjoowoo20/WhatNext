import 'package:flutter/material.dart';

import '../../widgets/placeholder_view.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(
      title: '통계',
      icon: Icons.bar_chart,
      description: '내 활동 기록을 모아 보는 화면이에요.',
    );
  }
}
