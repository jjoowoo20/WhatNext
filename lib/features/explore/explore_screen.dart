import 'package:flutter/material.dart';

import '../../data/activity_repository.dart';
import '../../models/activity.dart';
import '../activities/activity_card.dart';
import '../favorites/favorites_controller.dart';

enum _Category {
  all('전체'),
  indoor('실내'),
  outdoor('실외'),
  free('무료'),
  home('집에서');

  const _Category(this.label);
  final String label;

  bool contains(Activity a) => switch (this) {
    all => true,
    indoor => a.isIndoor,
    outdoor => !a.isIndoor,
    free => a.estimatedCost == 0,
    home => a.placeKeyword == null,
  };
}

/// 상황을 입력하지 않고 모든 활동을 분류와 이름으로 둘러본다.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({
    super.key,
    required this.activityRepository,
    required this.favorites,
    required this.onRecord,
    required this.onFindPlaces,
  });

  final ActivityRepository activityRepository;
  final FavoritesController favorites;
  final ValueChanged<String> onRecord;
  final ValueChanged<Activity> onFindPlaces;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late final Future<List<Activity>> _activities = widget.activityRepository
      .fetchAll();
  _Category _category = _Category.all;
  String _query = '';

  bool _matches(Activity a) =>
      _category.contains(a) &&
      a.name.replaceAll(' ', '').contains(_query.replaceAll(' ', ''));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('탐색')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: TextField(
              onChanged: (value) => setState(() => _query = value.trim()),
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: '활동 이름으로 찾기',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          DefaultTabController(
            length: _Category.values.length,
            child: TabBar(
              onTap: (i) => setState(() => _category = _Category.values[i]),
              tabs: [for (final c in _Category.values) Tab(text: c.label)],
            ),
          ),
          Expanded(
            child: FutureBuilder(
              future: _activities,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('활동을 불러오지 못했어요.'));
                }
                final activities = snapshot.data;
                if (activities == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                final found = activities.where(_matches).toList();
                if (found.isEmpty) {
                  return const Center(child: Text('찾는 활동이 없어요.'));
                }
                return SingleChildScrollView(
                  // 분류나 검색어를 바꾸면 맨 위부터 보여준다.
                  key: ValueKey((_category, _query)),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: ActivityGrid(
                    cards: [
                      for (final a in found)
                        ActivityCard(
                          key: ValueKey(a.id),
                          activity: a,
                          favorites: widget.favorites,
                          onRecord: widget.onRecord,
                          onFindPlaces: widget.onFindPlaces,
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
