import 'package:flutter/material.dart';

import '../../models/user.dart';
import '../../widgets/action_message.dart';
import 'auth_controller.dart';
import 'demo_button.dart';
import 'ensure_signed_in.dart';

/// 로그인했을 때만 [builder]의 내용을 보여주고, 아니면 로그인을 안내한다.
class SignedInView extends StatelessWidget {
  const SignedInView({
    super.key,
    required this.auth,
    required this.signedOutText,
    required this.builder,
  });

  final AuthController auth;
  final String signedOutText;
  final Widget Function(BuildContext context, User user) builder;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) => switch (auth.status) {
        AuthStatus.restoring => const Center(
          child: CircularProgressIndicator(),
        ),
        AuthStatus.signedOut => ActionMessage(
          text: signedOutText,
          buttonLabel: '로그인',
          onPressed: () => ensureSignedIn(context, auth),
          footer: DemoButton(auth: auth),
        ),
        AuthStatus.unreachable => ActionMessage(
          text: '서버에 연결하지 못했어요.',
          buttonLabel: '다시 시도',
          onPressed: auth.restore,
        ),
        AuthStatus.signedIn => builder(context, auth.user!),
      },
    );
  }
}
