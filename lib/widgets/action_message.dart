import 'package:flutter/material.dart';

/// 안내 문구와 다음에 할 일을 버튼으로 보여준다.
class ActionMessage extends StatelessWidget {
  const ActionMessage({
    super.key,
    required this.text,
    required this.buttonLabel,
    required this.onPressed,
    this.footer,
  });

  final String text;
  final String buttonLabel;
  final VoidCallback onPressed;

  /// 버튼 아래에 놓을 다른 선택지.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onPressed, child: Text(buttonLabel)),
            if (footer != null) ...[const SizedBox(height: 8), footer!],
          ],
        ),
      ),
    );
  }
}
