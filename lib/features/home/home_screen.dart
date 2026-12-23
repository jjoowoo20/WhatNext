import 'package:flutter/material.dart';

import '../../data/activity_repository.dart';
import '../../models/activity.dart';
import '../../models/situation.dart';
import '../favorites/favorites_controller.dart';
import '../result/result_screen.dart';
import 'choice_section.dart';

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
    required this.favorites,
    required this.onSendToRoulette,
    required this.onRecord,
  });

  final ActivityRepository activityRepository;
  final FavoritesController favorites;
  final ValueChanged<List<String>> onSendToRoulette;
  final ValueChanged<String> onRecord;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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
          favorites: widget.favorites,
          situation: situation,
          onSendToRoulette: widget.onSendToRoulette,
          onRecord: widget.onRecord,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final situation = _situation;
    return Scaffold(
      appBar: AppBar(title: const Text('WhatNext')),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('지금 어떤 상황이야?', style: textTheme.headlineSmall),
                  const SizedBox(height: 20),
                  ChoiceSection(
                    title: '남은 시간',
                    options: _TimeOption.values,
                    labelOf: (o) => o.label,
                    selected: _time,
                    onSelected: (o) => setState(() => _time = o),
                  ),
                  ChoiceSection(
                    title: '1인 예산',
                    options: _BudgetOption.values,
                    labelOf: (o) => o.label,
                    selected: _budget,
                    onSelected: (o) => setState(() => _budget = o),
                  ),
                  ChoiceSection(
                    title: '누구랑?',
                    options: Companion.values,
                    labelOf: (o) => o.label,
                    selected: _companion,
                    onSelected: (o) => setState(() => _companion = o),
                  ),
                  ChoiceSection(
                    title: '현재 기분',
                    options: Mood.values,
                    labelOf: (o) => o.label,
                    selected: _mood,
                    onSelected: (o) => setState(() => _mood = o),
                  ),
                  ChoiceSection(
                    title: '장소',
                    options: _PlaceOption.values,
                    labelOf: (o) => o.label,
                    selected: _place,
                    onSelected: (o) => setState(() => _place = o),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: situation == null
                    ? null
                    : () => _showResult(situation),
                child: Text(situation == null ? '상황을 모두 골라 주세요' : '추천 받기'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
