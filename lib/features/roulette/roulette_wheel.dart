import 'dart:math';

import 'package:flutter/material.dart';

import 'roulette_items.dart';

class RouletteWheel extends StatelessWidget {
  const RouletteWheel({super.key, required this.names, required this.rotation});

  final List<String> names;
  final Animation<double> rotation;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned.fill(
            top: 16,
            left: 8,
            right: 8,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: colors.surfaceContainerHigh,
                  width: 10,
                ),
                boxShadow: [
                  BoxShadow(
                    color: colors.primary.withValues(alpha: 0.25),
                    blurRadius: 32,
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: AnimatedBuilder(
                  animation: rotation,
                  builder: (_, child) =>
                      Transform.rotate(angle: rotation.value, child: child),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _WheelPainter(
                        names: names,
                        emptyColor: colors.surfaceContainerHighest,
                        lineColor: colors.surface,
                        textStyle: Theme.of(context).textTheme.labelLarge!
                            .copyWith(color: const Color(0xFF2B1D19)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          CustomPaint(
            size: const Size(32, 36),
            painter: _PointerPainter(
              color: colors.onSurface,
              outlineColor: colors.surface,
            ),
          ),
        ],
      ),
    );
  }
}

class _PointerPainter extends CustomPainter {
  _PointerPainter({required this.color, required this.outlineColor});

  final Color color;

  /// 어떤 색의 칸 위에서도 화살표가 구분되도록 두르는 테두리.
  final Color outlineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas
      ..drawPath(
        path,
        Paint()
          ..color = outlineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PointerPainter old) =>
      old.color != color || old.outlineColor != outlineColor;
}

class _WheelPainter extends CustomPainter {
  _WheelPainter({
    required this.names,
    required this.emptyColor,
    required this.lineColor,
    required this.textStyle,
  });

  final List<String> names;
  final Color emptyColor;
  final Color lineColor;
  final TextStyle textStyle;

  /// 항목이 최대 개수여도 색이 겹치지 않게 [RouletteItems.maxCount]개를 둔다.
  static const _palette = [
    Color(0xFFFF8A6B),
    Color(0xFFFFD166),
    Color(0xFF7BD8B5),
    Color(0xFF8CC8FF),
    Color(0xFFC9A7FF),
    Color(0xFFFFA8C5),
    Color(0xFFB9DE6F),
    Color(0xFFFFB866),
    Color(0xFF7FDCE3),
    Color(0xFFE3C9A8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    if (names.isEmpty) {
      canvas.drawCircle(center, radius, Paint()..color = emptyColor);
      return;
    }

    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweep = 2 * pi / names.length;
    final line = Paint()
      ..color = lineColor
      ..strokeWidth = 2;

    for (var i = 0; i < names.length; i++) {
      canvas.drawArc(
        rect,
        -pi / 2 + i * sweep,
        sweep,
        true,
        Paint()..color = _palette[i % _palette.length],
      );
    }

    const outerPadding = 14.0;
    final hubRadius = radius * 0.14;
    for (var i = 0; i < names.length; i++) {
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(-pi / 2 + i * sweep);
      if (names.length > 1) {
        canvas.drawLine(Offset.zero, Offset(radius, 0), line);
      }
      canvas.rotate(sweep / 2);
      final text = TextPainter(
        text: TextSpan(text: names[i], style: textStyle),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: radius - outerPadding - hubRadius - 6);
      text.paint(
        canvas,
        Offset(radius - outerPadding - text.width, -text.height / 2),
      );
      text.dispose();
      canvas.restore();
    }
    canvas.drawCircle(center, hubRadius, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(_WheelPainter old) =>
      old.names != names ||
      old.emptyColor != emptyColor ||
      old.lineColor != lineColor ||
      old.textStyle != textStyle;
}
