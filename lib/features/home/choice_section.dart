import 'package:flutter/material.dart';

/// 제목과 함께 하나만 고를 수 있는 선택지를 같은 너비의 칸으로 보여준다.
/// 칸은 주어진 높이를 채우므로 높이가 정해진 곳에서 쓴다.
class ChoiceSection<T> extends StatelessWidget {
  const ChoiceSection({
    super.key,
    required this.title,
    required this.options,
    required this.labelOf,
    required this.selected,
    required this.onSelected,
    this.iconOf,
  });

  final String title;
  final List<T> options;
  final String Function(T) labelOf;
  final IconData Function(T)? iconOf;
  final T? selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, option) in options.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _ChoiceTile(
                      label: labelOf(option),
                      icon: iconOf?.call(option),
                      selected: option == selected,
                      onTap: () => onSelected(option),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected ? colors.primary : colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    color: selected ? colors.onPrimary : colors.primary,
                  ),
                  const SizedBox(height: 4),
                ],
                // 긴 글자는 줄이되, 옆 칸과 높이가 달라지지 않게 투명한 기준을 둔다.
                Stack(
                  alignment: Alignment.center,
                  children: [
                    ExcludeSemantics(
                      child: Text(' ', style: theme.textTheme.labelLarge),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: selected ? colors.onPrimary : colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
