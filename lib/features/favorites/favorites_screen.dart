import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../data/activity_repository.dart';
import '../../models/activity.dart';
import 'favorite_button.dart';
import 'favorites_controller.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({
    super.key,
    required this.favorites,
    required this.activityRepository,
  });

  final FavoritesController favorites;
  final ActivityRepository activityRepository;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late final Future<Map<String, Activity>> _activities = _loadActivities();

  Future<Map<String, Activity>> _loadActivities() async => {
    for (final a in await widget.activityRepository.fetchAll()) a.id: a,
  };

  @override
  Widget build(BuildContext context) {
    final favorites = widget.favorites;
    return Scaffold(
      appBar: AppBar(title: const Text('즐겨찾기')),
      body: FutureBuilder(
        future: _activities,
        builder: (context, snapshot) => ListenableBuilder(
          listenable: favorites,
          builder: (context, _) {
            if (snapshot.hasError) {
              return const Center(child: Text('활동을 불러오지 못했어요.'));
            }
            final activities = snapshot.data;
            final ids = favorites.ids;
            final error = favorites.loadError;
            if (ids == null && error != null) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(error),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: favorites.load,
                      child: const Text('다시 시도'),
                    ),
                  ],
                ),
              );
            }
            if (ids == null || activities == null) {
              return const Center(child: CircularProgressIndicator());
            }
            // 앱에서 빠진 활동의 id가 서버에 남아 있을 수 있어 건너뛴다.
            final items = [for (final id in ids) ?activities[id]];
            if (items.isEmpty) {
              return const Center(
                child: Text(
                  '아직 즐겨찾기가 없어요.\n추천 결과에서 하트를 눌러 보세요.',
                  textAlign: TextAlign.center,
                ),
              );
            }
            return ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, i) {
                final activity = items[i];
                return ListTile(
                  key: ValueKey(activity.id),
                  title: Text(activity.name),
                  subtitle: Text(
                    '${formatEstimatedCost(activity.estimatedCost)} · '
                    '${formatEstimatedDuration(activity.durationMinutes)}',
                  ),
                  trailing: FavoriteButton(
                    favorites: favorites,
                    activityId: activity.id,
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
