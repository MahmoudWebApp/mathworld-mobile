import 'package:flutter/material.dart';
import 'atlas_home_panel.dart';

/// Shared native heading for saved, solved and review collections.
class PracticeCollectionHeader extends StatelessWidget {
  const PracticeCollectionHeader({
    super.key,
    required this.title,
    required this.kicker,
    required this.accent,
    required this.icon,
    this.count,
    this.countLabel,
  });

  final String title;
  final String kicker;
  final Color accent;
  final IconData icon;
  final int? count;
  final String? countLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AtlasHomePanel(
      index: kicker,
      accent: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 28, color: accent),
              const SizedBox(width: 12),
              Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
            ],
          ),
          if (count != null) ...[
            const SizedBox(height: 12),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                Text('$count', style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900, color: accent)),
                if (countLabel != null)
                  Text(countLabel!, style: theme.textTheme.bodySmall),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
