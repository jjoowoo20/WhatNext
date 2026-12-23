import 'package:flutter/material.dart';

import '../../data/activity_repository.dart';
import '../../models/activity.dart';

/// 지금은 전체 활동 목록만 보여준다. 상황 입력과 추천은 이후 추가한다.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.activityRepository});

  final ActivityRepository activityRepository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Future<List<Activity>> _activities = widget.activityRepository
      .fetchAll();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('WhatNext')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('지금 뭐 하지?', style: textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text('고민은 짧게, 즐거움은 길게.', style: textTheme.bodyLarge),
              ],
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
                return ListView.builder(
                  itemCount: activities.length,
                  itemBuilder: (context, i) => _ActivityTile(activities[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile(this.activity);

  final Activity activity;

  @override
  Widget build(BuildContext context) {
    final cost = activity.estimatedCost == 0
        ? '무료'
        : '예상 ${activity.estimatedCost}원';
    return ListTile(
      leading: Icon(
        activity.isIndoor ? Icons.house_outlined : Icons.park_outlined,
      ),
      title: Text(activity.name),
      subtitle: Text('$cost · 약 ${activity.durationMinutes}분'),
    );
  }
}
