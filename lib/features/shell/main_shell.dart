import 'package:flutter/material.dart';

import '../../data/activity_repository.dart';
import '../../data/location_source.dart';
import '../../data/photo_source.dart';
import '../../data/place_source.dart';
import '../../models/activity.dart';
import '../auth/auth_controller.dart';
import '../explore/explore_screen.dart';
import '../favorites/favorites_controller.dart';
import '../home/home_screen.dart';
import '../my/my_screen.dart';
import '../places/places_screen.dart';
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
    required this.places,
    required this.location,
    required this.photos,
    required this.activityRepository,
  });

  final AuthController auth;
  final RecordsController records;
  final FavoritesController favorites;
  final WeatherController weather;
  final PlaceSource places;
  final LocationSource location;
  final PhotoSource photos;
  final ActivityRepository activityRepository;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _rouletteIndex = 2;

  final _rouletteItems = RouletteItems();
  int _index = 0;

  /// 룰렛은 이름만 알고 있어 활동을 되찾는 데 쓴다. 불러오기 전에는 비어 있다.
  Map<String, Activity> _activitiesByName = const {};

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    final activities = await widget.activityRepository.fetchAll();
    if (!mounted) return;
    setState(() {
      _activitiesByName = {for (final a in activities) a.name: a};
    });
  }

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
  void _recordActivity(String name) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecordFormScreen.create(
          auth: widget.auth,
          records: widget.records,
          photos: widget.photos,
          activityName: name,
          activity: _activitiesByName[name],
        ),
      ),
    );
  }

  void _findPlaces(Activity activity) {
    final keyword = activity.placeKeyword;
    if (keyword == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlacesScreen(
          activity: activity,
          keyword: keyword,
          places: widget.places,
          location: widget.location,
        ),
      ),
    );
  }

  VoidCallback? _placesActionFor(String name) {
    final activity = _activitiesByName[name];
    return activity?.placeKeyword == null ? null : () => _findPlaces(activity!);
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
            onFindPlaces: _findPlaces,
          ),
          ExploreScreen(
            activityRepository: widget.activityRepository,
            favorites: widget.favorites,
            onRecord: _recordActivity,
            onFindPlaces: _findPlaces,
          ),
          RouletteScreen(
            items: _rouletteItems,
            onRecord: _recordActivity,
            placesActionFor: _placesActionFor,
          ),
          StatsScreen(
            auth: widget.auth,
            records: widget.records,
            activityRepository: widget.activityRepository,
          ),
          MyScreen(
            auth: widget.auth,
            photos: widget.photos,
            records: widget.records,
            favorites: widget.favorites,
            activityRepository: widget.activityRepository,
            onRecord: _recordActivity,
            onFindPlaces: _findPlaces,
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
