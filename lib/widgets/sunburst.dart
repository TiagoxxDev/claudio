import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/palette.dart';

/// Estrela de 12 pontas, no espírito da marca.
class Sunburst extends StatelessWidget {
  final double size;
  final Color? color;
  final double rays;

  const Sunburst({super.key, this.size = 22, this.color, this.rays = 12});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SunburstPainter(color ?? Palette.of(context).accent, rays.round()),
    );
  }
}

class _SunburstPainter extends CustomPainter {
  final Color color;
  final int rays;

  _SunburstPainter(this.color, this.rays);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final inner = outer * 0.34;
    final paint = Paint()
      ..color = color
      ..strokeWidth = math.max(1.2, outer * 0.085)
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < rays; i++) {
      final angle = (math.pi * 2 / rays) * i - math.pi / 2;
      final length = i.isEven ? outer : outer * 0.76;
      final start = center + Offset(math.cos(angle), math.sin(angle)) * inner;
      final end = center + Offset(math.cos(angle), math.sin(angle)) * length;
      canvas.drawLine(start, end, paint);
    }
    canvas.drawCircle(center, inner * 0.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SunburstPainter old) =>
      old.color != color || old.rays != rays;
}
