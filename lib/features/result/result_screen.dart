import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../data/activity_repository.dart';
import '../../models/activity.dart';
import '../../models/situation.dart';
import '../../models/weather.dart';
import '../../services/recommender.dart';
import '../../services/taste_profile.dart';
import '../../widgets/activity_emblem.dart';
import '../../widgets/panel.dart';
import '../../widgets/primary_button.dart';
import '../activities/activity_card.dart';
import '../favorites/favorite_button.dart';
import '../favorites/favorites_controller.dart';
import '../records/records_controller.dart';
import '../roulette/roulette_items.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.activityRepository,
    required this.records,
    required this.favorites,
    required this.weather,
    required this.situation,
    required this.onSendToRoulette,
    required this.onRecord,
    required this.onFindPlaces,
  });

  final ActivityRepository activityRepository;
  final RecordsController records;
  final FavoritesController favorites;
  final Weather? weather;
  final Situation situation;

  /// 추천 활동 이름을 룰렛에 넣고 룰렛 탭으로 이동한다.
  final ValueChanged<List<String>> onSendToRoulette;

  /// 해본 활동의 이름으로 기록 화면을 연다.
  final ValueChanged<String> onRecord;
  final ValueChanged<Activity> onFindPlaces;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  /// 1위와 두 칸씩 네 줄.
  static const _maxResults = 9;

  /// 룰렛에는 상위 추천만 넣어 글자가 읽히게 한다.
  static const _rouletteCount = 6;

  /// 보는 동안 하트를 눌러도 순서가 바뀌지 않게 한 번만 계산한다.
  late final Future<List<Recommendation>> _results = _load();

  Future<List<Recommendation>> _load() async {
    final activities = await widget.activityRepository.fetchAll();
    final taste = TasteProfile.from(
      activities: activities,
      records: widget.records.records ?? const [],
      favoriteIds: widget.favorites.ids ?? const {},
    );
    return Recommender(
      taste: taste,
      weather: widget.weather,
    ).recommend(activities, widget.situation).take(_maxResults).toList();
  }

  void _sendToRoulette(List<Recommendation> results) {
    Navigator.of(context).pop();
    widget.onSendToRoulette([
      for (final r in results.take(_rouletteCount)) r.activity.name,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('추천 결과')),
      body: FutureBuilder(
        future: _results,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('활동을 불러오지 못했어요.'));
          }
          final results = snapshot.data;
          if (results == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (results.isEmpty) {
            return const Center(
              child: Text(
                '조건에 맞는 활동이 없어요.\n시간이나 예산을 바꿔 보세요.',
                textAlign: TextAlign.center,
              ),
            );
          }
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _BestCard(
                        results.first,
                        favorites: widget.favorites,
                        onRecord: widget.onRecord,
                        onFindPlaces: widget.onFindPlaces,
                      ),
                      const SizedBox(height: 20),
                      ActivityGrid(
                        cards: [
                          for (final r in results.skip(1))
                            ActivityCard(
                              activity: r.activity,
                              favorites: widget.favorites,
                              onRecord: widget.onRecord,
                              onFindPlaces: widget.onFindPlaces,
                              recommendation: r,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (results.length >= RouletteItems.minCount)
                SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: PrimaryButton(
                    onPressed: () => _sendToRoulette(results),
                    icon: Icons.casino_outlined,
                    label: '룰렛으로 정하기',
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// 1위 추천을 크게 보여준다.
class _BestCard extends StatelessWidget {
  const _BestCard(
    this.result, {
    required this.favorites,
    required this.onRecord,
    required this.onFindPlaces,
  });

  final Recommendation result;
  final FavoritesController favorites;
  final ValueChanged<String> onRecord;
  final ValueChanged<Activity> onFindPlaces;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final activity = result.activity;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
      child: Column(
        children: [
          Row(
            children: [
              ActivityEmblem(activityId: activity.id, size: 104),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '지금 딱 맞는 1순위',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(activity.name, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 4),
                    Text(
                      '${formatEstimatedCost(activity.estimatedCost)} · '
                      '${formatEstimatedDuration(activity.durationMinutes)}',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(result.reasons.take(3).join(' · '), style: muted),
                  ],
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              MatchScore(result.score),
              const Spacer(),
              if (activity.placeKeyword != null)
                FindPlacesButton(onPressed: () => onFindPlaces(activity)),
              FavoriteButton(favorites: favorites, activityId: activity.id),
              TextButton(
                onPressed: () => onRecord(activity.name),
                child: const Text('해봤어요'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
