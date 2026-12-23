import 'package:flutter/material.dart';

const _maxStars = 5;
const _starColor = Color(0xFFF5A623);

class StarRatingInput extends StatelessWidget {
  const StarRatingInput({
    super.key,
    required this.rating,
    required this.onChanged,
  });

  /// 아직 고르지 않았으면 0.
  final int rating;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var star = 1; star <= _maxStars; star++)
          IconButton(
            tooltip: '$star점',
            isSelected: star <= rating,
            iconSize: 40,
            color: _starColor,
            onPressed: onChanged == null ? null : () => onChanged(star),
            icon: const Icon(Icons.star_border_rounded),
            selectedIcon: const Icon(Icons.star_rounded, color: _starColor),
          ),
      ],
    );
  }
}

class StarRatingDisplay extends StatelessWidget {
  const StarRatingDisplay(this.rating, {super.key});

  final int rating;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '별점 $rating점',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var star = 1; star <= _maxStars; star++)
            Icon(
              star <= rating ? Icons.star_rounded : Icons.star_border_rounded,
              size: 20,
              color: _starColor,
            ),
        ],
      ),
    );
  }
}
