import 'package:flutter/material.dart';

/// 제목과 함께 하나만 고를 수 있는 선택지를 보여준다.
class ChoiceSection<T> extends StatelessWidget {
  const ChoiceSection({
    super.key,
    required this.title,
    required this.options,
    required this.labelOf,
    required this.selected,
    required this.onSelected,
  });

  final String title;
  final List<T> options;
  final String Function(T) labelOf;
  final T? selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in options)
                ChoiceChip(
                  // 칩의 기본값(fade)은 한글 아래쪽을 흐리게 자른다.
                  label: Text(labelOf(option), overflow: TextOverflow.visible),
                  selected: option == selected,
                  showCheckmark: false,
                  onSelected: (_) => onSelected(option),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
