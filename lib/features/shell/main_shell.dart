import 'package:flutter/material.dart';

import '../../data/activity_repository.dart';
import '../auth/auth_controller.dart';
import '../explore/explore_screen.dart';
import '../favorites/favorites_controller.dart';
import '../home/home_screen.dart';
import '../my/my_screen.dart';
import '../records/record_form_screen.dart';
import '../records/records_controller.dart';
import '../roulette/roulette_items.dart';
import '../roulette/roulette_screen.dart';
import '../stats/stats_screen.dart';
import '../weather/weather_controller.dart';

/// 하단 네비게이션 바와 다섯 개 탭을 담는 최상위 화면.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.auth,
    required this.records,
    required this.favorites,
    required this.weather,
    required this.activityRepository,
  });

  final AuthController auth;
  final RecordsController records;
  final FavoritesController favorites;
  final WeatherController weather;
  final ActivityRepository activityRepository;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _rouletteIndex = 2;

  final _rouletteItems = RouletteItems();
  int _index = 0;

  @override
  void dispose() {
    _rouletteItems.dispose();
    super.dispose();
  }

  void _openRoulette(List<String> names) {
    _rouletteItems.replaceAll(names);
    setState(() => _index = _rouletteIndex);
  }

  /// 추천과 룰렛의 "해봤어요". 앱에 있는 활동이면 예상 시간과 비용을 채워 준다.
  Future<void> _recordActivity(String name) async {
    final activities = await widget.activityRepository.fetchAll();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecordFormScreen.create(
          auth: widget.auth,
          records: widget.records,
          activityName: name,
          activity: activities.where((a) => a.name == name).firstOrNull,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 탭을 옮겨도 각 화면의 상태가 유지되도록 IndexedStack을 쓴다.
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(
            activityRepository: widget.activityRepository,
            records: widget.records,
            favorites: widget.favorites,
            weather: widget.weather,
            onSendToRoulette: _openRoulette,
            onRecord: _recordActivity,
          ),
          ExploreScreen(
            activityRepository: widget.activityRepository,
            favorites: widget.favorites,
            onRecord: _recordActivity,
          ),
          RouletteScreen(items: _rouletteItems, onRecord: _recordActivity),
          StatsScreen(
            auth: widget.auth,
            records: widget.records,
            activityRepository: widget.activityRepository,
          ),
          MyScreen(
            auth: widget.auth,
            records: widget.records,
            favorites: widget.favorites,
            activityRepository: widget.activityRepository,
            onRecord: _recordActivity,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: '홈',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: '탐색',
          ),
          NavigationDestination(
            icon: Icon(Icons.casino_outlined),
            selectedIcon: Icon(Icons.casino),
            label: '룰렛',
          ),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: '통계'),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: '마이',
          ),
        ],
      ),
    );
  }
}
