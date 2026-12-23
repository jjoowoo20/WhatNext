import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/activity_repository.dart';
import '../../models/activity.dart';
import '../../models/situation.dart';
import '../favorites/favorites_controller.dart';
import '../records/records_controller.dart';
import '../result/result_screen.dart';
import '../weather/weather_controller.dart';
import '../../widgets/primary_button.dart';
import 'choice_section.dart';
import 'home_header.dart';

enum _TimeOption {
  halfHour('30분', 30),
  oneHour('1시간', 60),
  twoHours('2시간', 120),
  long('3시간 이상', null);

  const _TimeOption(this.label, this.minutes);
  final String label;
  final int? minutes;
}

enum _BudgetOption {
  free('무료', 0),
  five('5천 원', 5000),
  ten('1만 원', 10000),
  plenty('2만 원 이상', null);

  const _BudgetOption(this.label, this.won);
  final String label;
  final int? won;
}

enum _PlaceOption {
  any('상관없음', null),
  indoor('실내', true),
  outdoor('실외', false);

  const _PlaceOption(this.label, this.isIndoor);
  final String label;
  final bool? isIndoor;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.activityRepository,
    required this.records,
    required this.favorites,
    required this.weather,
    required this.onSendToRoulette,
    required this.onRecord,
    required this.onFindPlaces,
  });

  final ActivityRepository activityRepository;
  final RecordsController records;
  final FavoritesController favorites;
  final WeatherController weather;
  final ValueChanged<List<String>> onSendToRoulette;
  final ValueChanged<String> onRecord;
  final ValueChanged<Activity> onFindPlaces;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// 태블릿이나 PC에서 선택 칸이 지나치게 커지지 않게 한다.
  static const _maxFormHeight = 760.0;

  /// 아이콘이 있는 칸과 없는 칸의 원래 높이 비율.
  static const _iconFlex = 13;
  static const _plainFlex = 10;

  _TimeOption? _time;
  _BudgetOption? _budget;
  Companion? _companion;
  Mood? _mood;
  _PlaceOption _place = _PlaceOption.any;

  /// 필수 항목을 모두 고르기 전에는 null.
  Situation? get _situation {
    final time = _time;
    final budget = _budget;
    final companion = _companion;
    final mood = _mood;
    if (time == null || budget == null || companion == null || mood == null) {
      return null;
    }
    return Situation(
      availableMinutes: time.minutes,
      budget: budget.won,
      companion: companion,
      mood: mood,
      isIndoor: _place.isIndoor,
    );
  }

  void _showResult(Situation situation) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          activityRepository: widget.activityRepository,
          records: widget.records,
          favorites: widget.favorites,
          weather: widget.weather.current,
          situation: situation,
          onSendToRoulette: widget.onSendToRoulette,
          onRecord: widget.onRecord,
          onFindPlaces: widget.onFindPlaces,
        ),
      ),
    );
  }

  static IconData _companionIcon(Companion companion) => switch (companion) {
    Companion.alone => Icons.person_rounded,
    Companion.friends => Icons.groups_rounded,
    Companion.family => Icons.family_restroom_rounded,
  };

  static IconData _moodIcon(Mood mood) => switch (mood) {
    Mood.bored => Icons.sentiment_neutral_rounded,
    Mood.active => Icons.bolt_rounded,
    Mood.tired => Icons.bedtime_rounded,
    Mood.healing => Icons.spa_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final situation = _situation;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            HomeHeader(auth: widget.favorites.auth, weather: widget.weather),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  // 긴 화면에서는 선택 칸이 남는 높이를 나눠 채우고, 짧으면 스크롤한다.
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: min(
                        constraints.maxHeight - 12,
                        _maxFormHeight,
                      ),
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('지금 어떤 상황이야?', style: textTheme.headlineSmall),
                          const SizedBox(height: 14),
                          Expanded(
                            flex: _plainFlex,
                            child: ChoiceSection(
                              title: '남은 시간',
                              options: _TimeOption.values,
                              labelOf: (o) => o.label,
                              selected: _time,
                              onSelected: (o) => setState(() => _time = o),
                            ),
                          ),
                          Expanded(
                            flex: _plainFlex,
                            child: ChoiceSection(
                              title: '1인 예산',
                              options: _BudgetOption.values,
                              labelOf: (o) => o.label,
                              selected: _budget,
                              onSelected: (o) => setState(() => _budget = o),
                            ),
                          ),
                          Expanded(
                            flex: _iconFlex,
                            child: ChoiceSection(
                              title: '누구랑?',
                              options: Companion.values,
                              iconOf: _companionIcon,
                              labelOf: (o) => o.label,
                              selected: _companion,
                              onSelected: (o) => setState(() => _companion = o),
                            ),
                          ),
                          Expanded(
                            flex: _iconFlex,
                            child: ChoiceSection(
                              title: '현재 기분',
                              options: Mood.values,
                              iconOf: _moodIcon,
                              labelOf: (o) => o.label,
                              selected: _mood,
                              onSelected: (o) => setState(() => _mood = o),
                            ),
                          ),
                          Expanded(
                            flex: _plainFlex,
                            child: ChoiceSection(
                              title: '장소',
                              options: _PlaceOption.values,
                              labelOf: (o) => o.label,
                              selected: _place,
                              onSelected: (o) => setState(() => _place = o),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: PrimaryButton(
                onPressed: situation == null
                    ? null
                    : () => _showResult(situation),
                label: situation == null ? '상황을 모두 골라 주세요' : '추천 받기',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
