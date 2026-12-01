import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Native, static geometric construction. No ticker or network dependency.
class AtlasHomePanel extends StatelessWidget {
  const AtlasHomePanel({
    super.key,
    required this.child,
    required this.accent,
    required this.index,
    this.showConstruction = true,
  });
  final Widget child;
  final Color accent;
  final String index;
  final bool showConstruction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(color: accent, width: 3),
          bottom: BorderSide(color: colors.outlineVariant),
        ),
      ),
      child: Stack(
        children: [
          if (showConstruction) Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ConstructionPainter(accent, Directionality.of(context)),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (index.isNotEmpty) ...[
                  Text(index, textDirection: TextDirection.ltr,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                ],
                Material(type: MaterialType.transparency, child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConstructionPainter extends CustomPainter {
  const _ConstructionPainter(this.accent, this.direction);
  final Color accent;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final origin = Offset(
      direction == TextDirection.rtl ? 0 : size.width,
      0,
    );
    final pen = Paint()
      ..color = accent.withValues(alpha: .08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final radius = math.min(size.width * .42, size.height * .8);
    for (var i = 1; i <= 5; i++) {
      canvas.drawCircle(origin, radius * i / 5, pen);
    }
    canvas.drawLine(origin, Offset(size.width / 2, size.height / 2), pen);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ConstructionPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.direction != direction;
}
