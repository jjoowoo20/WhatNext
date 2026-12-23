import 'package:flutter/material.dart';

import '../../widgets/placeholder_view.dart';

class RouletteScreen extends StatelessWidget {
  const RouletteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(
      title: '룰렛',
      icon: Icons.casino_outlined,
      description: '고민될 때 룰렛으로 정하는 화면이에요.',
    );
  }
}
