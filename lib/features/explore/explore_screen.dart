import 'package:flutter/material.dart';

import '../../widgets/placeholder_view.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(
      title: '탐색',
      icon: Icons.map_outlined,
      description: '내 주변 놀거리를 찾는 화면이에요.',
    );
  }
}
