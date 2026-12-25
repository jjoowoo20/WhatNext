import 'package:flutter/material.dart';

import '../../data/api_client.dart';

/// 비밀번호를 입력받아 서버에 요청하는 계정 화면의 공통 틀.
class AccountForm extends StatefulWidget {
  const AccountForm({
    super.key,
    required this.title,
    required this.fieldsBuilder,
    required this.buttonBuilder,
    required this.onSubmit,
    required this.doneMessage,
  });

  final String title;

  /// [submit]은 마지막 칸에서 완료를 눌렀을 때 부른다.
  final List<Widget> Function(bool enabled, VoidCallback submit) fieldsBuilder;

  /// 요청하는 동안에는 [submit]이 null이다.
  final Widget Function(VoidCallback? submit) buttonBuilder;

  /// 실패하면 [ApiException]을 던진다.
  final Future<void> Function() onSubmit;
  final String doneMessage;

  @override
  State<AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<AccountForm> {
  final _formKey = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit();
      messenger.showSnackBar(SnackBar(content: Text(widget.doneMessage)));
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...widget.fieldsBuilder(!_busy, _submit),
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
                  widget.buttonBuilder(_busy ? null : _submit),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PasswordField extends StatelessWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.enabled,
    required this.validator,
    this.isNew = false,
    this.helperText,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final bool enabled;
  final FormFieldValidator<String> validator;

  /// 비밀번호 관리 앱이 새 비밀번호를 제안하게 한다.
  final bool isNew;
  final String? helperText;

  /// 마지막 칸에만 지정한다.
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final onSubmitted = this.onSubmitted;
    return TextFormField(
      controller: controller,
      enabled: enabled,
      validator: validator,
      obscureText: true,
      autofillHints: [
        isNew ? AutofillHints.newPassword : AutofillHints.password,
      ],
      textInputAction: onSubmitted == null
          ? TextInputAction.next
          : TextInputAction.done,
      onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted(),
      decoration: InputDecoration(labelText: label, helperText: helperText),
    );
  }
}
