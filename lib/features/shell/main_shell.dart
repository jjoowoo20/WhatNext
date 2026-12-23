import 'package:flutter/material.dart';

import '../../data/activity_repository.dart';
import '../auth/auth_controller.dart';
import '../explore/explore_screen.dart';
import '../home/home_screen.dart';
import '../my/my_screen.dart';
import '../roulette/roulette_items.dart';
import '../roulette/roulette_screen.dart';
import '../stats/stats_screen.dart';

/// 하단 네비게이션 바와 다섯 개 탭을 담는 최상위 화면.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.auth,
    required this.activityRepository,
  });

  final AuthController auth;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 탭을 옮겨도 각 화면의 상태가 유지되도록 IndexedStack을 쓴다.
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(
            activityRepository: widget.activityRepository,
            onSendToRoulette: _openRoulette,
          ),
          const ExploreScreen(),
          RouletteScreen(items: _rouletteItems),
          const StatsScreen(),
          MyScreen(auth: widget.auth),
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
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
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
