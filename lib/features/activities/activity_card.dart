import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../models/activity.dart';
import '../../services/recommender.dart';
import '../../widgets/activity_emblem.dart';
import '../favorites/favorite_button.dart';
import '../favorites/favorites_controller.dart';

/// 둥근 그림이 위로 튀어나온 활동 카드. 추천, 탐색, 즐겨찾기에서 함께 쓴다.
class ActivityCard extends StatelessWidget {
  const ActivityCard({
    super.key,
    required this.activity,
    required this.favorites,
    required this.onRecord,
    required this.onFindPlaces,
    this.recommendation,
  });

  final Activity activity;
  final FavoritesController favorites;
  final ValueChanged<String> onRecord;
  final ValueChanged<Activity> onFindPlaces;

  /// 있으면 적합도와 추천 이유를 함께 보여준다.
  final Recommendation? recommendation;

  static const _emblemSize = 84.0;
  static const _overhang = 32.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final recommendation = this.recommendation;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: _overhang),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                12,
                _emblemSize - _overhang + 12,
                12,
                4,
              ),
              child: Column(
                children: [
                  Text(
                    activity.name,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${formatEstimatedCost(activity.estimatedCost)} · '
                    '${formatEstimatedDuration(activity.durationMinutes)}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  if (recommendation != null) ...[
                    const SizedBox(height: 8),
                    MatchScore(recommendation.score),
                    const SizedBox(height: 4),
                    Text(
                      // 좁은 카드에서 한 줄에 들어가도록 앞의 두 개만 보여준다.
                      recommendation.reasons.take(2).join(' · '),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const Spacer(),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => onRecord(activity.name),
                    child: const Text('해봤어요'),
                  ),
                ],
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ActivityEmblem(activityId: activity.id, size: _emblemSize),
        ),
        if (activity.placeKeyword != null)
          Positioned(
            top: _overhang,
            left: 0,
            child: FindPlacesButton(onPressed: () => onFindPlaces(activity)),
          ),
        Positioned(
          top: _overhang,
          right: 0,
          child: FavoriteButton(favorites: favorites, activityId: activity.id),
        ),
      ],
    );
  }
}

class FindPlacesButton extends StatelessWidget {
  const FindPlacesButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: '주변에서 찾기',
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      onPressed: onPressed,
      icon: const Icon(Icons.place_outlined),
    );
  }
}

class MatchScore extends StatelessWidget {
  const MatchScore(this.score, {super.key});

  final int score;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text('적합도', style: theme.textTheme.bodySmall),
        const SizedBox(width: 4),
        Text(
          '$score%',
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// 카드를 화면 너비에 맞는 칸 수로 늘어놓고, 같은 줄의 높이를 맞춘다.
class ActivityGrid extends StatelessWidget {
  const ActivityGrid({super.key, required this.cards});

  final List<Widget> cards;

  static const _gap = 12.0;
  static const _minCardWidth = 150.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = max(
          1,
          (constraints.maxWidth + _gap) ~/ (_minCardWidth + _gap),
        ).clamp(1, 4);
        return Column(
          children: [
            for (var row = 0; row < cards.length; row += columns)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = row; i < row + columns; i++) ...[
                        if (i > row) const SizedBox(width: _gap),
                        Expanded(
                          child: i < cards.length
                              ? cards[i]
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
