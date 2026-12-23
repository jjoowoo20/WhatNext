import 'package:flutter/material.dart';

import 'app.dart';
import 'core/api_config.dart';
import 'data/api_client.dart';
import 'data/token_store.dart';
import 'features/auth/auth_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final auth = AuthController(
    api: ApiClient(baseUrl: ApiConfig.baseUrl),
    tokenStore: const SecureTokenStore(),
  )..restore();
  runApp(WhatNextApp(auth: auth));
}
