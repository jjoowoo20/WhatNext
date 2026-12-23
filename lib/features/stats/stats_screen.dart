import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../data/activity_repository.dart';
import '../../models/activity.dart';
import '../../models/activity_record.dart';
import '../../services/record_stats.dart';
import '../../services/taste_profile.dart';
import '../../widgets/panel.dart';
import '../auth/auth_controller.dart';
import '../auth/signed_in_view.dart';
import '../records/records_controller.dart';
import '../records/records_view.dart';
import 'stats_charts.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({
    super.key,
    required this.auth,
    required this.records,
    required this.activityRepository,
  });

  final AuthController auth;
  final RecordsController records;
  final ActivityRepository activityRepository;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late final Future<List<Activity>> _activities = widget.activityRepository
      .fetchAll();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('통계')),
      body: SignedInView(
        auth: widget.auth,
        signedOutText: '로그인하면 활동 통계를 볼 수 있어요.',
        builder: (context, _) => RecordsView(
          records: widget.records,
          builder: (context, list) => _StatsBody(
            RecordStats.from(list, now: DateTime.now()),
            taste: FutureBuilder(
              future: _activities,
              builder: (context, snapshot) => _TasteSection(
                activities: snapshot.data ?? const [],
                records: list,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatsBody extends StatelessWidget {
  const _StatsBody(this.stats, {required this.taste});

  final RecordStats stats;
  final Widget taste;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            _StatTile(
              icon: Icons.flag_rounded,
              label: '활동 횟수',
              value: '${stats.count}회',
            ),
            const SizedBox(width: 12),
            _StatTile(
              icon: Icons.star_rounded,
              label: '평균 만족도',
              value: '${stats.averageRating.toStringAsFixed(1)}점',
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _StatTile(
              icon: Icons.schedule_rounded,
              label: '즐긴 시간',
              value: formatMinutes(stats.totalMinutes),
            ),
            const SizedBox(width: 12),
            _StatTile(
              icon: Icons.payments_rounded,
              label: '총 지출',
              value: formatAmount(stats.totalCost),
            ),
          ],
        ),
        const SizedBox(height: 12),
        taste,
        const SizedBox(height: 12),
        _Section(
          title: '월별 활동 횟수',
          child: ColumnChart(
            bars: [
              for (final m in stats.monthlyCounts)
                ChartBar(
                  label: '${m.month.month}월',
                  value: m.count,
                  valueLabel: '${m.count}회',
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Section(
          title: '가장 많이 한 활동',
          child: RankedBarChart(
            bars: [
              for (final a in stats.mostDone)
                ChartBar(
                  label: a.name,
                  value: a.count,
                  valueLabel:
                      '${a.count}회 · 평균 ${a.averageRating.toStringAsFixed(1)}점',
                ),
            ],
          ),
        ),
        if (stats.mostSpent.isNotEmpty) ...[
          const SizedBox(height: 12),
          _Section(
            title: '지출이 큰 활동',
            child: RankedBarChart(
              bars: [
                for (final a in stats.mostSpent)
                  ChartBar(
                    label: a.name,
                    value: a.totalCost,
                    valueLabel: formatAmount(a.totalCost),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _TasteSection extends StatelessWidget {
  const _TasteSection({required this.activities, required this.records});

  final List<Activity> activities;
  final List<ActivityRecord> records;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final traits = TasteTrait.from(activities: activities, records: records);
    return _Section(
      title: '나의 취향',
      child: traits.isEmpty
          ? const Text(
              '앱에 있는 활동을 ${TasteProfile.minSignals}번 이상 기록하면 '
              '취향을 알려 드려요.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: traits.first.label,
                        style: TextStyle(color: theme.colorScheme.primary),
                      ),
                      const TextSpan(text: ' 활동을 가장 좋아해요'),
                    ],
                  ),
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                RankedBarChart(
                  // 별점은 5점 만점이므로 막대도 5점을 기준으로 그린다.
                  maxValue: 5,
                  bars: [
                    for (final t in traits)
                      ChartBar(
                        label: '${t.label} 활동',
                        value: t.averageRating,
                        valueLabel: '평균 ${t.averageRating.toStringAsFixed(1)}점',
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Panel(
        child: MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 20, color: theme.colorScheme.primary),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              // 금액이 커져도 두 줄로 깨지지 않게 줄여서 맞춘다.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: theme.textTheme.headlineSmall),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}
