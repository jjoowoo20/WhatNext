import 'package:flutter/material.dart';

import 'auth_controller.dart';
import 'auth_screen.dart';

/// 로그인이 필요한 일을 하기 전에 부른다. 로그아웃 상태면 로그인 화면을 띄우고,
/// 결국 로그인된 상태인지 돌려준다.
Future<bool> ensureSignedIn(BuildContext context, AuthController auth) async {
  if (auth.status != AuthStatus.signedIn) {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => AuthScreen(auth: auth)));
  }
  return auth.status == AuthStatus.signedIn;
}
