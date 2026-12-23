import 'package:flutter/material.dart';

/// 아직 구현하지 않은 탭에 쓰는 임시 화면.
class PlaceholderView extends StatelessWidget {
  const PlaceholderView({
    super.key,
    required this.title,
    required this.icon,
    required this.description,
  });

  final String title;
  final IconData icon;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(description, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 4),
            Text('준비 중', style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
