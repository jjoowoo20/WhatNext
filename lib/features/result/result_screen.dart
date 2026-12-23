import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../data/activity_repository.dart';
import '../../models/situation.dart';
import '../../services/recommender.dart';
import '../favorites/favorite_button.dart';
import '../favorites/favorites_controller.dart';
import '../roulette/roulette_items.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.activityRepository,
    required this.favorites,
    required this.situation,
    required this.onSendToRoulette,
    required this.onRecord,
  });

  final ActivityRepository activityRepository;
  final FavoritesController favorites;
  final Situation situation;

  /// 추천 활동 이름을 룰렛에 넣고 룰렛 탭으로 이동한다.
  final ValueChanged<List<String>> onSendToRoulette;

  /// 해본 활동의 이름으로 기록 화면을 연다.
  final ValueChanged<String> onRecord;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  static const _maxResults = 10;

  /// 룰렛에는 상위 추천만 넣어 글자가 읽히게 한다.
  static const _rouletteCount = 6;

  late final Future<List<Recommendation>> _results = _load();

  Future<List<Recommendation>> _load() async {
    final activities = await widget.activityRepository.fetchAll();
    return const Recommender()
        .recommend(activities, widget.situation)
        .take(_maxResults)
        .toList();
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
          final list = ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: results.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _ResultCard(
              results[i],
              highlighted: i == 0,
              favorites: widget.favorites,
              onRecord: () => widget.onRecord(results[i].activity.name),
            ),
          );
          if (results.length < RouletteItems.minCount) return list;
          return Column(
            children: [
              Expanded(child: list),
              SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: () => _sendToRoulette(results),
                    icon: const Icon(Icons.casino_outlined),
                    label: const Text('룰렛으로 정하기'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard(
    this.result, {
    required this.highlighted,
    required this.favorites,
    required this.onRecord,
  });

  final Recommendation result;

  /// 1위 추천은 색을 다르게 해 눈에 띄게 한다.
  final bool highlighted;
  final FavoritesController favorites;
  final VoidCallback onRecord;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final activity = result.activity;
    final foreground = highlighted
        ? colors.onPrimaryContainer
        : colors.onSurface;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: highlighted
          ? colors.primaryContainer
          : colors.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activity.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: foreground,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${formatEstimatedCost(activity.estimatedCost)} · '
                        '${formatEstimatedDuration(activity.durationMinutes)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: foreground,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  children: [
                    Text(
                      '${result.score}%',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '적합도',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    result.reasons.join(' · '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: foreground,
                    ),
                  ),
                ),
                FavoriteButton(
                  favorites: favorites,
                  activityId: activity.id,
                  color: foreground,
                ),
                TextButton(
                  onPressed: onRecord,
                  style: TextButton.styleFrom(foregroundColor: foreground),
                  child: const Text('해봤어요'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
