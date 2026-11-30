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
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final needsReview = problem.progressKnown && !problem.isSolved && problem.hasAttempted;
    final rose = isDark ? const Color(0xFFFDA4AF) : const Color(0xFFBE123C);
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;
    final stageAccent = AppColors.stageForIdentity(problem.stageId, problem.stageName);

    return GlassCard(
      onTap: onTap,
      color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
            Container(width:40,height:40,alignment:Alignment.center,
              decoration:BoxDecoration(color:stageAccent.withValues(alpha:.10),borderRadius:BorderRadius.circular(12)),
              child:Icon(Icons.functions_rounded,color:stageAccent,size:22)),
            const SizedBox(width:AppSpacing.sm),
            Expanded(child:RichMathText(text:problem.title,inline:true,maxLines:3,overflow:TextOverflow.ellipsis,
              style:Theme.of(context).textTheme.titleSmall?.copyWith(color:titleColor,fontWeight:FontWeight.w700,height:1.45))),
          ]),
          const SizedBox(height:AppSpacing.md),
          Wrap(spacing:6,runSpacing:6,children:[
            if(showCategory&&(problem.stageName?.trim().isNotEmpty??false))
              _MetaPill(icon:Icons.school_outlined,label:problem.stageName!,color:stageAccent),
            if(showCategory&&problem.categoryName.trim().isNotEmpty)
              _MetaPill(icon:Icons.category_outlined,label:problem.categoryName,color:stageAccent),
            if (problem.progressKnown && problem.isSolved)
              _StatusIcon(icon: Icons.check_circle_outline_rounded, label: isArabic ? 'محلولة' : 'Solved', color: isDark ? const Color(0xFF34D399) : const Color(0xFF047857)),
            if (needsReview)
              _MetaPill(icon: Icons.error_outline_rounded, label: isArabic ? 'تحتاج مراجعة' : 'Needs review', color: rose, tintLabel: true),
            if (problem.progressKnown && !problem.isSolved && !problem.hasAttempted)
              _StatusIcon(icon: Icons.auto_awesome_rounded, label: isArabic ? 'جديدة' : 'New', color: isDark ? const Color(0xFFFF79BE) : const Color(0xFFC51678), background: const Color(0xFFFF2399)),
          ]),
          const SizedBox(height:AppSpacing.sm),
          Divider(height:1,color:Theme.of(context).colorScheme.outlineVariant.withValues(alpha:.65)),
          const SizedBox(height:AppSpacing.sm),
          Row(children:[
            Icon(Icons.star_rounded,size:18,color:AppColors.pointsGold(context)),
            const SizedBox(width:4),
            Text('${problem.points}',style:Theme.of(context).textTheme.labelLarge?.copyWith(color:AppColors.pointsGold(context),fontWeight:FontWeight.w800)),
            if(problem.isFavorite)...[const SizedBox(width:10),const Icon(Icons.favorite_rounded,color:AppColors.error,size:18)],
            const Spacer(),
            Text(needsReview ? (isArabic ? 'راجع الخطأ' : 'Review mistake') : (isArabic ? 'عرض' : 'View'),
              style:Theme.of(context).textTheme.labelLarge?.copyWith(color:needsReview ? rose : stageAccent,fontWeight:FontWeight.w800)),
            const SizedBox(width:4),
            LayoutUtils.forwardIcon(context,size:18,color:needsReview ? rose : stageAccent),
          ]),
        ],
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color? background;

  const _StatusIcon({required this.icon, required this.label, required this.color, this.background});

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: (background ?? color).withValues(alpha: .10),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 17, color: color),
    ),
  );
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool tintLabel;
  final bool solid;

  const _MetaPill({
    required this.icon,
    required this.label,
    required this.color,
    this.tintLabel = false,
    this.solid = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: solid ? color : color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: solid ? Colors.white : color),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 210),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: solid ? Colors.white : tintLabel ? (color == AppColors.success ? (Theme.of(context).brightness == Brightness.dark ? const Color(0xFF80D8B7) : const Color(0xFF176B50)) : color) : Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
