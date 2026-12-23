import 'dart:math';

import 'package:flutter/material.dart';

const _barRadius = Radius.circular(4);

class ChartBar {
  const ChartBar({
    required this.label,
    required this.value,
    required this.valueLabel,
  });

  final String label;
  final num value;
  final String valueLabel;
}

num _maxValue(List<ChartBar> bars) => bars.map((b) => b.value).reduce(max);

/// 시간 순서처럼 차례가 있는 값을 세로 막대로 비교한다.
class ColumnChart extends StatelessWidget {
  const ColumnChart({super.key, required this.bars});

  final List<ChartBar> bars;

  static const _maxBarHeight = 112.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final maxValue = max(1, _maxValue(bars));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final bar in bars)
          Expanded(
            child: MergeSemantics(
              child: Column(
                verticalDirection: VerticalDirection.up,
                children: [
                  Text(
                    bar.label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(height: 1, color: colors.outlineVariant),
                  Container(
                    width: 24,
                    height: _maxBarHeight * bar.value / maxValue,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: const BorderRadius.vertical(
                        top: _barRadius,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(bar.valueLabel, style: theme.textTheme.labelMedium),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// 이름이 긴 항목의 순위를 가로 막대로 비교한다.
class RankedBarChart extends StatelessWidget {
  const RankedBarChart({super.key, required this.bars, this.maxValue});

  final List<ChartBar> bars;

  /// 막대가 가득 차는 값. 없으면 가장 큰 값에 맞춘다.
  final num? maxValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final maxValue = this.maxValue ?? _maxValue(bars);
    return Column(
      children: [
        for (final (i, bar) in bars.indexed) ...[
          if (i > 0) const SizedBox(height: 14),
          MergeSemantics(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        bar.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      bar.valueLabel,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: bar.value / maxValue,
                    child: Container(
                      height: 10,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: const BorderRadius.horizontal(
                          right: _barRadius,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
