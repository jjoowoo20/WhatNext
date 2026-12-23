import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../data/activity_repository.dart';
import '../../models/situation.dart';
import '../../services/recommender.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.activityRepository,
    required this.situation,
  });

  final ActivityRepository activityRepository;
  final Situation situation;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  static const _maxResults = 10;

  late final Future<List<Recommendation>> _results = _load();

  Future<List<Recommendation>> _load() async {
    final activities = await widget.activityRepository.fetchAll();
    return const Recommender()
        .recommend(activities, widget.situation)
        .take(_maxResults)
        .toList();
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
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: results.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _ResultCard(results[i], highlighted: i == 0),
          );
        },
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard(this.result, {required this.highlighted});

  final Recommendation result;

  /// 1위 추천은 색을 다르게 해 눈에 띄게 한다.
  final bool highlighted;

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
        padding: const EdgeInsets.all(16),
        child: Row(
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
                    '${formatCost(activity.estimatedCost)} · '
                    '${formatDuration(activity.durationMinutes)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: foreground,
                    ),
                  ),
                  if (result.reasons.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      result.reasons.join(' · '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ],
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
                  style: theme.textTheme.bodySmall?.copyWith(color: foreground),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
