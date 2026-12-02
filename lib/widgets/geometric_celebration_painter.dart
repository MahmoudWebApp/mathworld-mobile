import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Shared bounded mathematical motion. No external assets or network calls.
class GeometricCelebrationPainter extends CustomPainter {
  const GeometricCelebrationPainter(this.progress, {this.premium = false});
  final double progress;
  final bool premium;

  Path polygon(Offset center, double radius, int sides, double rotation) {
    final path = Path();
    for (var i = 0; i < sides; i++) {
      final angle = rotation + i * math.pi * 2 / sides;
      final x = center.dx + math.cos(angle) * radius;
      final y = center.dy + math.sin(angle) * radius;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.clamp(0.0, 1.0).toDouble();
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final colors = premium
        ? const [Color(0xFFEAB308), Color(0xFFFFE5A3), Color(0xFFB98535)]
        : const [Color(0xFF5C24FF), Color(0xFFFF2399), Color(0xFFF5C518)];
    for (var i = 0; i < 3; i++) {
      final ring = Paint()
        ..color = colors[i].withValues(alpha: .45 * (1 - t))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      canvas.drawPath(polygon(center, radius * (.38 + i * .18 + t * .08), 6,
          i * .26 + t * (i.isEven ? .6 : -.6)), ring);
    }
    final travel = Curves.easeOutCubic.transform(t);
    for (var i = 0; i < 28; i++) {
      final angle = i * 2.399963;
      final distance = radius * (.28 + travel * (.25 + (i % 6) * .07));
      final position = center + Offset(math.cos(angle), math.sin(angle)) * distance;
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: (1 - t) * .95)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8;
      canvas.drawPath(polygon(position, 3.0 + i % 4, 3 + i % 4, angle + t * 2), paint);
    }
    if (!premium) {
      final emblem = polygon(center, radius * .28, 6, -math.pi / 2);
      final paint = Paint()..shader = const LinearGradient(
        colors: [Color(0xFF5C24FF), Color(0xFFFF2399)],
      ).createShader(Rect.fromCircle(center: center, radius: radius * .28));
      canvas.drawPath(emblem, paint);
    }
  }

  @override
  bool shouldRepaint(covariant GeometricCelebrationPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.premium != premium;
}
