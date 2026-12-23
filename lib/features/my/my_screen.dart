import 'package:flutter/material.dart';

import '../auth/auth_controller.dart';
import '../auth/auth_screen.dart';

class MyScreen extends StatelessWidget {
  const MyScreen({super.key, required this.auth});

  final AuthController auth;

  void _openAuth(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => AuthScreen(auth: auth)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('마이')),
      body: ListenableBuilder(
        listenable: auth,
        builder: (context, _) => switch (auth.status) {
          AuthStatus.restoring => const Center(
            child: CircularProgressIndicator(),
          ),
          AuthStatus.signedOut => _Message(
            text: '로그인하면 활동 기록과 즐겨찾기를 저장할 수 있어요.',
            buttonLabel: '로그인',
            onPressed: () => _openAuth(context),
          ),
          AuthStatus.unreachable => _Message(
            text: '서버에 연결하지 못했어요.',
            buttonLabel: '다시 시도',
            onPressed: auth.restore,
          ),
          AuthStatus.signedIn => ListView(
            children: [
              ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(auth.user!.nickname),
                subtitle: Text(auth.user!.email),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('로그아웃'),
                onTap: auth.logout,
              ),
            ],
          ),
        },
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.text,
    required this.buttonLabel,
    required this.onPressed,
  });

  final String text;
  final String buttonLabel;
  final VoidCallback onPressed;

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
          ],
        ),
      ),
    );
  }
}
