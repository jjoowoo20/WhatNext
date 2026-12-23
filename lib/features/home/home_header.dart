import 'package:flutter/material.dart';

import '../auth/auth_controller.dart';
import '../weather/weather_badge.dart';
import '../weather/weather_controller.dart';

/// 앱 이름(또는 인사), 오늘 날짜와 날씨.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.auth, required this.weather});

  final AuthController auth;
  final WeatherController weather;

  static const _weekdays = '월화수목금토일';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final now = DateTime.now();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.explore_rounded, size: 28, color: colors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListenableBuilder(
                  listenable: auth,
                  builder: (context, _) {
                    final user = auth.user;
                    return Text(
                      user == null ? 'WhatNext' : '${user.nickname}님, 반가워요',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge,
                    );
                  },
                ),
                Text(
                  '${now.month}월 ${now.day}일 ${_weekdays[now.weekday - 1]}요일',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          WeatherBadge(weather: weather),
        ],
      ),
    );
  }
}
