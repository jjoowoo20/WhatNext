import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../services/record_stats.dart';
import '../auth/auth_controller.dart';
import '../auth/signed_in_view.dart';
import '../records/records_controller.dart';
import '../records/records_view.dart';
import 'stats_charts.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.auth, required this.records});

  final AuthController auth;
  final RecordsController records;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('통계')),
      body: SignedInView(
        auth: auth,
        signedOutText: '로그인하면 활동 통계를 볼 수 있어요.',
        builder: (context, _) => RecordsView(
          records: records,
          builder: (context, list) =>
              _StatsBody(RecordStats.from(list, now: DateTime.now())),
        ),
      ),
    );
  }
}

class _StatsBody extends StatelessWidget {
  const _StatsBody(this.stats);

  final RecordStats stats;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            _StatTile(label: '활동 횟수', value: '${stats.count}회'),
            const SizedBox(width: 12),
            _StatTile(
              label: '평균 만족도',
              value: '${stats.averageRating.toStringAsFixed(1)}점',
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _StatTile(label: '즐긴 시간', value: formatMinutes(stats.totalMinutes)),
            const SizedBox(width: 12),
            _StatTile(label: '총 지출', value: formatAmount(stats.totalCost)),
          ],
        ),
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

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: _Panel(
        child: MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
    return _Panel(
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

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}
