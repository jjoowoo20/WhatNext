import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'data/activity_repository.dart';
import 'features/auth/auth_controller.dart';
import 'features/shell/main_shell.dart';

class WhatNextApp extends StatelessWidget {
  const WhatNextApp({
    super.key,
    required this.auth,
    this.activityRepository = const AssetActivityRepository(),
  });

  final AuthController auth;
  final ActivityRepository activityRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WhatNext',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: MainShell(auth: auth, activityRepository: activityRepository),
    );
  }
}
