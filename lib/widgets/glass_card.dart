import 'dart:ui';
import 'package:flutter/material.dart';
import '../config/design_tokens.dart';
import '../config/atlas_geometry_tokens.dart';

/// A flat geometric surface with optional interaction and custom decoration.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final double blur;
  final Color? color;
  final BorderSide? border;
  final Color? atlasAccent;
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.gradient,
    this.blur = 0,
    this.color,
    this.border,
    this.atlasAccent,
  });
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final radius = AtlasGeometryTokens.surfaceRadius.resolve(Directionality.of(context));
    final effectiveBorder =
        border ?? BorderSide(color: scheme.outline.withValues(alpha: 0.88));
    final decoration = BoxDecoration(
        // Preserve caller-provided translucent tints. Overriding their
        // alpha to 1 made the green/red answer-result cards opaque in dark mode.
        color: gradient == null
            ? (color ?? scheme.surface.withValues(
                alpha: blur > 0 ? (isDark ? 0.84 : 0.90) : 1,
              ))
            : null,
        gradient: gradient,
        borderRadius: radius,
        border: Border.fromBorderSide(effectiveBorder),
      );
    // Ink is painted on its Material ancestor, so taps, keyboard focus
    // and ripples stay visible ABOVE the opaque/gradient card background.
    Widget content = onTap == null
        ? Container(
            padding: padding,
            decoration: decoration,
            child: child,
          )
        : Material(
            color: Colors.transparent,
            child: Ink(
              decoration: decoration,
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: Padding(padding: padding, child: child),
              ),
            ),
          );
    if (blur > 0) {
      content = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: content,
        ),
      );
    }
    return CustomPaint(
      foregroundPainter: _AtlasCornerPainter(Directionality.of(context), atlasAccent),
      child: content,
    );
  }
}

/// Matches the Web Atlas corner registration mark without adding layout space.
class _AtlasCornerPainter extends CustomPainter {
  const _AtlasCornerPainter(this.direction, this.accent);
  final TextDirection direction;
  final Color? accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 20 || size.height < 20) return;
    canvas.save();
    if (direction == TextDirection.rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    final corner = Path()
      ..moveTo(1, 19)
      ..lineTo(1, 6)
      ..quadraticBezierTo(1, 1, 6, 1)
      ..lineTo(19, 1);
    canvas.drawPath(corner, Paint()
      ..color = (accent ?? AppColors.brandPurple).withValues(alpha: accent == null ? 0.52 : 0.65)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AtlasCornerPainter oldDelegate) =>
      oldDelegate.direction != direction || oldDelegate.accent != accent;
}
