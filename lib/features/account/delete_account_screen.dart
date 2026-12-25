import 'package:flutter/material.dart';

import '../../widgets/panel.dart';
import '../auth/auth_controller.dart';
import '../auth/password_rules.dart';
import 'account_form.dart';

/// 되돌릴 수 없으므로 무엇이 지워지는지 알리고 비밀번호를 다시 받는다.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key, required this.auth});

  final AuthController auth;

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return AccountForm(
      title: '회원 탈퇴',
      doneMessage: '탈퇴했어요. 그동안 고마웠어요.',
      onSubmit: () => widget.auth.deleteAccount(password: _password.text),
      fieldsBuilder: (enabled, submit) => [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('모두 지워지고 되돌릴 수 없어요', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              const Text('· 계정과 닉네임\n· 활동 기록과 후기, 사진\n· 즐겨찾기와 취향 분석'),
            ],
          ),
        ),
        const SizedBox(height: 24),
        PasswordField(
          controller: _password,
          label: '비밀번호 확인',
          enabled: enabled,
          validator: validateExistingPassword,
          onSubmitted: submit,
        ),
      ],
      buttonBuilder: (submit) => SizedBox(
        height: 52,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
          onPressed: submit,
          child: Text(submit == null ? '잠시만요…' : '모두 지우고 탈퇴하기'),
        ),
      ),
    );
  }
}
