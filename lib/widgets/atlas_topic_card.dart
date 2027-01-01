import 'package:flutter/material.dart';
import '../config/design_tokens.dart';
import 'mobile_section.dart';
import '../utils/locale_text.dart';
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
    final standard=presentation==StudentPresentation.standard;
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
                  ConstrainedBox(
                    constraints: BoxConstraints(minHeight: standard?0:MediaQuery.textScalerOf(context).scale(16)*1.35*3),
                    child: Text(title, style: theme.textTheme.titleSmall?.copyWith(fontSize:standard?14:16,fontWeight:FontWeight.w800,height:standard?1.2:1.35)),
                  ),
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
                const SizedBox(height:8),
                LayoutBuilder(builder:(context,constraints){
                  final compact=constraints.maxWidth<220;
                  final rtl=Directionality.of(context)==TextDirection.rtl;
                  final lang=rtl?'ar':(Localizations.maybeLocaleOf(context)?.languageCode=='nl'?'nl':'en');
                  final practice=compact?pickLocaleText(lang,'تدرّب','Practice','Oefenen'):openLabel;
                  final skills=compact?pickLocaleText(lang,'مهارات','Skills','Vaardigheden'):skillsLabel;
                  final theme = Theme.of(context);
                  final label = theme.textTheme.labelLarge;
                  final shape = RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  );
                  final primary=FilledButton(
                    key:ValueKey(early?'early-practice-action':'adaptive-practice-action'),
                    onPressed:onOpen,
                    style:FilledButton.styleFrom(minimumSize:const Size(0,48),padding:const EdgeInsets.symmetric(horizontal:4),shape:shape,textStyle:label),
                    child:Text(practice,textAlign:TextAlign.center),
                  );
                  if(standard && constraints.maxWidth>=220){
                    return Row(children:[Expanded(child:primary),
                      if(onSkills!=null)IconButton(tooltip:skillsLabel,onPressed:onSkills,icon:Icon(Icons.fact_check_outlined,color:accent)),
                      if(onRestart!=null)IconButton(tooltip:restartLabel,onPressed:onRestart,icon:Icon(Icons.restart_alt_rounded,color:accent)),
                    ]);
                  }
                  final stackActions = constraints.maxWidth - (standard && onRestart != null ? 48 : 0) < 116 * MediaQuery.textScalerOf(context).scale(14) / 14;
                  Widget action(Widget button) => stackActions ? SizedBox(width:double.infinity,child:button) : Expanded(child:button);
                  return Flex(direction:stackActions ? Axis.vertical : Axis.horizontal,mainAxisSize:MainAxisSize.min,children:[
                    action(primary),
                    if(onSkills!=null)...[
                      const SizedBox(width:8,height:8),
                      action(Tooltip(message:skillsLabel,child:OutlinedButton(
                        key:const ValueKey('topic-skills-action'),
                        onPressed:onSkills,
                        style:OutlinedButton.styleFrom(minimumSize:const Size(0,48),padding:const EdgeInsets.symmetric(horizontal:4),foregroundColor:theme.colorScheme.primary,backgroundColor:theme.colorScheme.primary.withValues(alpha:.06),side:BorderSide(color:theme.colorScheme.primary.withValues(alpha:.45)),shape:shape,textStyle:label),
                        child:Text(skills,textAlign:TextAlign.center),
                      ))),
                    ],
                    if(standard && onRestart!=null)IconButton(tooltip:restartLabel,onPressed:onRestart,icon:Icon(Icons.restart_alt_rounded,color:accent)),
                  ]);
                }),
                if(!standard && onRestart!=null)
                  Align(alignment:AlignmentDirectional.centerEnd,child:IconButton(tooltip:restartLabel,onPressed:onRestart,icon:Icon(Icons.restart_alt_rounded,color:accent))),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
