import 'package:flutter/material.dart';
import '../config/design_tokens.dart';
import 'mobile_section.dart';
import '../utils/student_presentation.dart';

/// Intrinsic-height topic surface shared by stage and grade catalogs.
/// Access decisions and all navigation remain owned by the caller.
class AtlasTopicCard extends StatelessWidget {
  final Widget artwork;
  final Color accent;
  final String title;
  final String count;
  final String? progressLabel;
  final double? progress;
  final String? status;
  final String openLabel;
  final String skillsLabel;
  final String restartLabel;
  final VoidCallback? onOpen;
  final VoidCallback? onHeaderTap;
  final VoidCallback? onSkills;
  final VoidCallback? onRestart;
  final bool locked;
  final StudentPresentation presentation;

  const AtlasTopicCard({
    super.key,
    required this.artwork,
    required this.accent,
    required this.title,
    required this.count,
    this.progressLabel,
    this.progress,
    this.status,
    required this.openLabel,
    required this.skillsLabel,
    required this.restartLabel,
    this.onOpen,
    this.onHeaderTap,
    this.onSkills,
    this.onRestart,
    this.locked = false,
    this.presentation = StudentPresentation.standard,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final early=presentation==StudentPresentation.early;
    final professional=presentation==StudentPresentation.professional;
    final discovery=presentation==StudentPresentation.discovery;
    final independent=presentation==StudentPresentation.independent;
    final prominent=early||discovery||independent;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: locked ? 156 : 0),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: early?14:discovery?12:professional||independent?8:9),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: locked ? null : onHeaderTap ?? onOpen,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    SizedBox.square(dimension: 34, child: FittedBox(child: SizedBox.square(dimension: 46, child: Center(child: artwork)))),
                    const SizedBox(width: 8),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(count, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                      if (status != null)
                        Text(status!, style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
                    ])),
                    if (locked) Icon(Icons.lock_outline_rounded, color: accent, size: 20),
                  ]),
                  const SizedBox(height: 6),
                  Text(title, style: (early?theme.textTheme.titleLarge:discovery?theme.textTheme.titleMedium:theme.textTheme.titleSmall)?.copyWith(fontWeight: FontWeight.w800, height: 1.2)),
                ]),
              ),
              if (progressLabel != null || progress != null) ...[
                const SizedBox(height: 10),
                if (progressLabel != null)
                  Text(progressLabel!, style: theme.textTheme.labelSmall),
                if (progress != null) ...[
                  const SizedBox(height: 4),
                  LearningProgressBar(value: progress!),
                ],
              ],
              if (!locked) ...[
                const SizedBox(height: 6),
                const Divider(height: 1),
                if(prominent)Padding(padding:const EdgeInsets.only(top:8),child:FilledButton.icon(
                  key:ValueKey(early?'early-practice-action':'adaptive-practice-action'),
                  onPressed:onOpen,icon:const Icon(Icons.menu_book_outlined,size:18),label:Text(openLabel),
                  style:FilledButton.styleFrom(minimumSize:const Size(0,48),shape:const RoundedRectangleBorder()),
                )),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    if(!prominent)TextButton.icon(
                      onPressed: onOpen,
                      icon: const Icon(Icons.menu_book_outlined, size: 18),
                      label: Text(openLabel),
                      style: TextButton.styleFrom(minimumSize: const Size(44, 44), padding: const EdgeInsets.symmetric(horizontal: 8)),
                    ),
                    if (onSkills != null)
                      IconButton(tooltip: skillsLabel, onPressed: onSkills, icon: Icon(Icons.fact_check_outlined, color: accent)),
                    if (onRestart != null)
                      IconButton(tooltip: restartLabel, onPressed: onRestart, icon: Icon(Icons.restart_alt_rounded, color: accent)),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
