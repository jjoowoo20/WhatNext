import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../widgets/primary_button.dart';
import 'auth_controller.dart';
import 'demo_button.dart';
import 'password_rules.dart';

/// 로그인과 회원가입을 한 화면에서 전환한다. 성공하면 스스로 닫힌다.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.auth});

  final AuthController auth;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _nickname = TextEditingController();

  bool _isSignUp = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final email = _email.text.trim();
      if (_isSignUp) {
        await widget.auth.signUp(
          email: email,
          password: _password.text,
          nickname: _nickname.text.trim(),
        );
      } else {
        await widget.auth.login(email: email, password: _password.text);
      }
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.message;
      });
    }
  }

  void _toggleMode() {
    _formKey.currentState!.reset();
    setState(() {
      _isSignUp = !_isSignUp;
      _error = null;
    });
  }

  String? _validateEmail(String? value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((value ?? '').trim())
      ? null
      : '이메일 형식을 확인해 주세요.';

  String? _validateNickname(String? value) =>
      (value ?? '').trim().isEmpty ? '닉네임을 입력해 주세요.' : null;

  @override
  Widget build(BuildContext context) {
    final title = _isSignUp ? '회원가입' : '로그인';
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _email,
                    enabled: !_submitting,
                    validator: _validateEmail,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(labelText: '이메일'),
                  ),
                  if (_isSignUp) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nickname,
                      enabled: !_submitting,
                      validator: _validateNickname,
                      maxLength: 20,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.nickname],
                      decoration: const InputDecoration(
                        labelText: '닉네임',
                        counterText: '',
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _password,
                    enabled: !_submitting,
                    validator: _isSignUp
                        ? validateNewPassword
                        : validateExistingPassword,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    autofillHints: [
                      _isSignUp
                          ? AutofillHints.newPassword
                          : AutofillHints.password,
                    ],
                    decoration: InputDecoration(
                      labelText: '비밀번호',
                      helperText: _isSignUp ? '8자 이상' : null,
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 16),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  PrimaryButton(
                    onPressed: _submitting ? null : _submit,
                    label: _submitting ? '잠시만요…' : '$title하기',
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _submitting ? null : _toggleMode,
                    child: Text(_isSignUp ? '이미 계정이 있어요' : '처음이에요. 가입할래요'),
                  ),
                  DemoButton(
                    auth: widget.auth,
                    onStarted: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
