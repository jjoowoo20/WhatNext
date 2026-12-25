import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import 'auth_controller.dart';

/// 가입하지 않고 기록이 채워진 임시 계정으로 시작한다.
class DemoButton extends StatefulWidget {
  const DemoButton({super.key, required this.auth, this.onStarted});

  final AuthController auth;
  final VoidCallback? onStarted;

  @override
  State<DemoButton> createState() => _DemoButtonState();
}

class _DemoButtonState extends State<DemoButton> {
  bool _busy = false;

  Future<void> _start() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await widget.auth.startDemo();
      if (mounted) widget.onStarted?.call();
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: _busy ? null : _start,
      child: Text(_busy ? '준비하는 중…' : '가입 없이 둘러보기'),
    );
  }
}
