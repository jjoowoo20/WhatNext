import 'package:flutter/material.dart';

import '../../widgets/placeholder_view.dart';

class MyScreen extends StatelessWidget {
  const MyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(
      title: '마이',
      icon: Icons.person_outline,
      description: '프로필과 즐겨찾기를 관리하는 화면이에요.',
    );
  }
}
