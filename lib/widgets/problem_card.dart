import 'package:flutter/material.dart';

import '../config/design_tokens.dart';
import '../models/problem.dart';
import '../utils/layout_utils.dart';
import 'glass_card.dart';
import 'rich_math_text.dart';

/// Displays a spacious localized problem preview with rendered math content.
class ProblemCard extends StatelessWidget {
  final ProblemPreview problem;
  final VoidCallback onTap;
  final bool showCategory;

  const ProblemCard({
    super.key,
    required this.problem,
    required this.onTap,
    this.showCategory = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;
    final stageAccent = AppColors.stageForIdentity(problem.stageId, problem.stageName);

    return GlassCard(
      onTap: onTap,
      color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: stageAccent.withValues(alpha:.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.functions_rounded,
                  color: stageAccent,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: RichMathText(
                  text: problem.title,
                  inline: true,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: titleColor,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Row(mainAxisSize:MainAxisSize.min,children:[
                Icon(Icons.star_rounded,size:17,color:AppColors.pointsGold(context)),
                const SizedBox(width:3),
                Text('${problem.points}',style:Theme.of(context).textTheme.labelMedium?.copyWith(color:AppColors.pointsGold(context),fontWeight:FontWeight.w800)),
              ]),
            ],
          ),
          if ((problem.progressKnown&&!problem.isSolved) || showCategory) const SizedBox(height: AppSpacing.sm),
          if ((problem.progressKnown&&!problem.isSolved) || showCategory) Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (problem.progressKnown&&!problem.isSolved) _MetaPill(
                icon: problem.isSolved
                    ? Icons.check_circle_outline_rounded
                    : problem.hasAttempted
                        ? Icons.error_outline_rounded
                        : Icons.fiber_new_outlined,
                label: problem.isSolved
                    ? (Localizations.localeOf(context).languageCode == 'ar' ? 'محلولة' : 'Solved')
                    : problem.hasAttempted
                        ? (Localizations.localeOf(context).languageCode == 'ar' ? 'تحتاج مراجعة' : 'Needs review')
                        : (Localizations.localeOf(context).languageCode == 'ar' ? 'جديدة' : 'New'),
                color: problem.isSolved ? AppColors.success
                    : problem.hasAttempted ? AppColors.warning
                    : AppColors.pointsGold(context),
                tintLabel: true,
              ),
              if (showCategory && (problem.stageName?.trim().isNotEmpty ?? false)) _MetaPill(
                icon: Icons.school_outlined,
                label: problem.stageName!,
                color: stageAccent,
              ),
              if (showCategory && problem.categoryName.trim().isNotEmpty) _MetaPill(
                icon: Icons.category_outlined,
                label: problem.categoryName,
                color: stageAccent,
              ),

            ],
          ),
          const SizedBox(height:AppSpacing.sm),
          Row(children:[
            if(problem.isSolved) Semantics(label:Localizations.localeOf(context).languageCode=='ar'?'محلولة':'Solved',child:const Icon(Icons.check_circle_rounded,color:AppColors.success,size:20)),
            if(problem.isFavorite) const Padding(padding:EdgeInsetsDirectional.only(start:6),child:Icon(Icons.favorite_rounded,color:AppColors.error,size:18)),
            const Spacer(),
            Text(Localizations.localeOf(context).languageCode=='ar'?'عرض':'View',style:Theme.of(context).textTheme.labelMedium?.copyWith(color:stageAccent,fontWeight:FontWeight.w800)),
            const SizedBox(width:4),LayoutUtils.forwardIcon(context,size:17,color:stageAccent),
          ]),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool tintLabel;

  const _MetaPill({
    required this.icon,
    required this.label,
    required this.color,
    this.tintLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 210),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tintLabel ? (color == AppColors.success ? (Theme.of(context).brightness == Brightness.dark ? const Color(0xFF80D8B7) : const Color(0xFF176B50)) : color) : Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
