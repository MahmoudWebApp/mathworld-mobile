import 'package:flutter/material.dart';
import '../config/design_tokens.dart';

/// Real progress, not decorative geometry: the circular arc is proportional
/// to the current grade completion. Unknown progress has no invented value.
class AtlasLearningProgress extends StatelessWidget {
  final String title;
  final String pointsLabel;
  final String points;
  final String solvedLabel;
  final String solved;
  final String progressLabel;
  final String? progressValue;
  final double? fraction;
  final Color accent;
  const AtlasLearningProgress({
    super.key,
    required this.title,
    required this.pointsLabel,
    required this.points,
    required this.solvedLabel,
    required this.solved,
    required this.progressLabel,
    required this.progressValue,
    required this.fraction,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final value = fraction;
    final normalized = value != null && value.isFinite
        ? value.clamp(0.0, 1.0).toDouble() : null;
    final goldInk = theme.brightness == Brightness.dark
        ? AppColors.rewardGold : AppColors.rewardGoldInk;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(progressValue ?? '—', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
                  Text(progressLabel, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              )),
              const SizedBox(width: 12),
              ExcludeSemantics(child: SizedBox.square(
                dimension: 78,
                child: Stack(alignment: Alignment.center, children: [
                  SizedBox.expand(child: CircularProgressIndicator(
                    value: normalized ?? 0,
                    strokeWidth: 7,
                    backgroundColor: AppColors.progressTrack(context),
                    color: normalized == 1 ? AppColors.success : accent,
                  )),
                  Icon(Icons.insights_rounded, color: scheme.onSurfaceVariant, size: 28),
                ]),
              )),
            ]),
          ),
          const Divider(height: 1),
          LayoutBuilder(builder: (context, constraints) {
            final cells = [
              _ProgressCell(icon: Icons.star_rounded, color: goldInk, value: points, label: pointsLabel),
              _ProgressCell(icon: Icons.check_circle_outline_rounded, color: scheme.onSurface, value: solved, label: solvedLabel),
            ];
            if (constraints.maxWidth < 260 || MediaQuery.textScalerOf(context).scale(16) > 24) {
              return Column(children: [cells[0], const Divider(height: 1), cells[1]]);
            }
            return IntrinsicHeight(child: Row(children: [
              Expanded(child: cells[0]),
              const VerticalDivider(width: 1),
              Expanded(child: cells[1]),
            ]));
          }),
        ],
      ),
    );
  }
}

class _ProgressCell extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;
  const _ProgressCell({required this.icon, required this.color, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(children: [
        Icon(icon, size: 22, color: color),
        const SizedBox(width: 8),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: theme.textTheme.titleMedium?.copyWith(color: color, fontWeight: FontWeight.w800)),
            Text(label, style: theme.textTheme.bodySmall),
          ],
        )),
      ]),
    );
  }
}
