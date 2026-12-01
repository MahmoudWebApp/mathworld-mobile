import 'package:flutter/material.dart';
import '../config/design_tokens.dart';
import 'mobile_section.dart';

/// One native achievement surface for home and the full collection.
class AtlasAchievementTile extends StatelessWidget {
  final String name;
  final String stateLabel;
  final IconData icon;
  final bool earned;
  final bool locked;
  final Widget details;
  final VoidCallback? onTap;

  const AtlasAchievementTile({
    super.key,
    required this.name,
    required this.stateLabel,
    required this.icon,
    required this.earned,
    required this.locked,
    required this.details,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final goldInk = theme.brightness == Brightness.dark
        ? AppColors.rewardGold : AppColors.rewardGoldInk;
    final accent = locked ? scheme.onSurfaceVariant : earned ? goldInk : scheme.primary;
    final fill = locked ? scheme.surfaceContainerHighest
        : earned ? Color.alphaBlend(AppColors.rewardGold.withValues(alpha: .07), scheme.surface)
        : scheme.surface;
    return Material(
      color: fill,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: earned && !locked ? goldInk.withValues(alpha: .5) : scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              MobileMedal(icon: icon, earned: earned && !locked, locked: locked, size: 44),
              const SizedBox(width: 8),
              Expanded(child: Text(stateLabel, style: theme.textTheme.labelSmall?.copyWith(
                color: accent, fontWeight: FontWeight.w800))),
            ]),
            const SizedBox(height: 8),
            Text(name, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            details,
          ]),
        ),
      ),
    );
  }
}
