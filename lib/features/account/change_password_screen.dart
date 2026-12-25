import 'package:flutter/material.dart';

import '../../widgets/primary_button.dart';
import '../auth/auth_controller.dart';
import '../auth/password_rules.dart';
import 'account_form.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, required this.auth});

  final AuthController auth;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _repeated = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _repeated.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AccountForm(
      title: '비밀번호 변경',
      doneMessage: '비밀번호를 바꿨어요.',
      onSubmit: () => widget.auth.changePassword(
        currentPassword: _current.text,
        newPassword: _new.text,
      ),
      fieldsBuilder: (enabled, submit) => [
        PasswordField(
          controller: _current,
          label: '지금 비밀번호',
          enabled: enabled,
          validator: validateExistingPassword,
        ),
        const SizedBox(height: 16),
        PasswordField(
          controller: _new,
          label: '새 비밀번호',
          helperText: '8자 이상',
          isNew: true,
          enabled: enabled,
          validator: validateNewPassword,
        ),
        const SizedBox(height: 16),
        PasswordField(
          controller: _repeated,
          label: '새 비밀번호 확인',
          isNew: true,
          enabled: enabled,
          validator: (value) => value == _new.text ? null : '새 비밀번호와 달라요.',
          onSubmitted: submit,
        ),
        const SizedBox(height: 16),
        Text(
          '바꾸면 다른 기기에서는 다시 로그인해야 해요.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
      buttonBuilder: (submit) => PrimaryButton(
        label: submit == null ? '잠시만요…' : '바꾸기',
        onPressed: submit,
      ),
    );
  }
}
