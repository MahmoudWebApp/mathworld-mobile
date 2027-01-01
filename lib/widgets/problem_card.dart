import 'package:flutter/material.dart';

import '../config/design_tokens.dart';
import '../config/atlas_geometry_tokens.dart';
import 'topic_geometry_glyph.dart';
import '../models/problem.dart';
import '../utils/layout_utils.dart';
import 'glass_card.dart';
import 'rich_math_text.dart';
import '../utils/locale_text.dart';

/// Displays a compact localized problem preview with rendered math content.
class ProblemCard extends StatelessWidget {
  final ProblemPreview problem;
  final VoidCallback onTap;
  final bool showCategory;
  final bool showReset;
  /// Dense review collections omit redundant stage context without altering routing.
  final bool compactCollection;
  final VoidCallback? onReset;
  final VoidCallback? onRemoveFavorite;
  final bool favoriteRemovalBusy;

  const ProblemCard({
    super.key,
    required this.problem,
    required this.onTap,
    this.showCategory = true,
    this.showReset = false,
    this.compactCollection = false,
    this.onReset,
    this.onRemoveFavorite,
    this.favoriteRemovalBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang = Localizations.localeOf(context).languageCode;
    final needsReview = problem.progressKnown && !problem.isSolved && problem.hasAttempted;
    final rose = isDark ? const Color(0xFFFDA4AF) : const Color(0xFFBE123C);
    final titleColor = isDark ? AppColors.darkText : AppColors.lightText;
    final stageAccent = AppColors.stageForIdentity(problem.stageId, problem.stageName);
    final pointsColor = AppColors.pointsGold(context);

    final glyph = topicGeometryPaths(problem.categoryId);
    return GlassCard(
      atlasAccent: stageAccent,
      onTap: onTap,
      color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: compactCollection ? 8 : 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Container(width:compactCollection?28:34,height:compactCollection?28:34,alignment:Alignment.center,
              decoration:BoxDecoration(color:stageAccent.withValues(alpha:.10),borderRadius:AtlasGeometryTokens.actionRadius.resolve(Directionality.of(context))),
              child:glyph==null?Icon(Icons.functions_rounded,color:stageAccent,size:20):TopicGeometryGlyph(paths:glyph,color:stageAccent,size:26)),
            const SizedBox(width:AppSpacing.sm),
            Expanded(child:RichMathText(text:problem.title,inline:true,maxLines:3,overflow:TextOverflow.ellipsis,
              style:Theme.of(context).textTheme.titleSmall?.copyWith(color:titleColor,fontWeight:FontWeight.w700,height:1.35))),
          ]),
          const SizedBox(height:6),
          Wrap(spacing:5,runSpacing:4,children:[
            if(!compactCollection&&showCategory&&(problem.stageName?.trim().isNotEmpty??false))
              _MetaPill(icon:Icons.school_outlined,label:problem.stageName!,color:stageAccent),
            if(showCategory&&problem.categoryName.trim().isNotEmpty)
              _MetaPill(icon:Icons.category_outlined,label:problem.categoryName,color:stageAccent),
            if (problem.progressKnown && problem.isSolved)
              _StatusIcon(icon: Icons.check_circle_outline_rounded, label: pickLocaleText(lang, 'محلولة', 'Solved', 'Opgelost'), color: isDark ? const Color(0xFF34D399) : const Color(0xFF047857)),
            if (needsReview)
              _MetaPill(icon: Icons.error_outline_rounded, label: pickLocaleText(lang, 'تحتاج مراجعة', 'Needs review', 'Opnieuw bekijken'), color: rose, tintLabel: true),
            if (problem.progressKnown && !problem.isSolved && !problem.hasAttempted)
              _MetaPill(icon: Icons.auto_awesome_rounded, label: pickLocaleText(lang, 'جديدة', 'New', 'Nieuw'), color: isDark ? const Color(0xFFFF79BE) : const Color(0xFFC51678), tintLabel: true),
          ]),
          if (compactCollection)
            SizedBox(width: double.infinity, child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 0,
              children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.star_rounded, size: 18, color: pointsColor),
                  const SizedBox(width: 4),
                  Text('${problem.points}', style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: pointsColor, fontWeight: FontWeight.w800,
                    shadows: isDark ? null : AppColors.rewardKeyline,
                  )),
                  if(problem.isFavorite && onRemoveFavorite == null && !favoriteRemovalBusy) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.favorite_rounded, color: AppColors.error, size: 16),
                  ],
                ]),
                TextButton.icon(
                  onPressed: onTap,
                  icon: LayoutUtils.forwardIcon(context, size: 18, color: needsReview ? rose : stageAccent),
                  label: Text(needsReview ? pickLocaleText(lang, 'راجع الخطأ', 'Review mistake', 'Fout bekijken') : pickLocaleText(lang, 'عرض', 'View', 'Bekijken')),
                  style: TextButton.styleFrom(foregroundColor: needsReview ? rose : stageAccent,
                    minimumSize: const Size(44, 44), padding: const EdgeInsets.symmetric(horizontal: 8)),
                ),
                if (showReset && problem.isSolved)
                  IconButton(
                    tooltip: pickLocaleText(lang, 'إعادة التدريب', 'Restart practice', 'Opnieuw oefenen'),
                    onPressed: onReset,
                    icon: const Icon(Icons.restart_alt, size: 20),
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  ),
                if (onRemoveFavorite != null || favoriteRemovalBusy)
                  IconButton(
                    tooltip: pickLocaleText(lang, 'إزالة من المفضلة', 'Remove favorite', 'Uit favorieten verwijderen'),
                    onPressed: favoriteRemovalBusy ? null : onRemoveFavorite,
                    color: rose,
                    icon: favoriteRemovalBusy
                        ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.heart_broken_outlined, size: 20),
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  ),
              ],
            ))
          else ...[
          const SizedBox(height:5),
          Divider(height:1,color:Theme.of(context).colorScheme.outlineVariant.withValues(alpha:.65)),
          const SizedBox(height:5),
          Row(children:[
            Icon(Icons.star_rounded,size:18,color:pointsColor),
            const SizedBox(width:4),
            Text('${problem.points}',style:Theme.of(context).textTheme.labelLarge?.copyWith(color:pointsColor,fontWeight:FontWeight.w800,shadows:isDark?null:AppColors.rewardKeyline)),
            if(problem.isFavorite && onRemoveFavorite == null && !favoriteRemovalBusy)...[const SizedBox(width:6),const Icon(Icons.favorite_rounded,color:AppColors.error,size:16)],
            const Spacer(),
            Flexible(child:Text(needsReview ? pickLocaleText(lang, 'راجع الخطأ', 'Review mistake', 'Fout bekijken') : pickLocaleText(lang, 'عرض', 'View', 'Bekijken'),
              style:Theme.of(context).textTheme.labelLarge?.copyWith(color:needsReview ? rose : stageAccent,fontWeight:FontWeight.w800))),
            const SizedBox(width:4),
            LayoutUtils.forwardIcon(context,size:18,color:needsReview ? rose : stageAccent),
          ]),
          if ((showReset && problem.isSolved) || onRemoveFavorite != null || favoriteRemovalBusy)
            Wrap(spacing: 8, runSpacing: 4, children: [
              if (showReset && problem.isSolved)
                TextButton.icon(
                  onPressed: onReset, icon: const Icon(Icons.restart_alt,size:18),
                  label: Text(pickLocaleText(lang,'إعادة التدريب','Restart practice','Opnieuw oefenen')),
                  style: TextButton.styleFrom(minimumSize: const Size(44,44)),
                ),
              if (onRemoveFavorite != null || favoriteRemovalBusy)
                TextButton.icon(
                  onPressed: favoriteRemovalBusy ? null : onRemoveFavorite,
                  icon: favoriteRemovalBusy
                      ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.heart_broken_outlined, size: 18),
                  label: Text(pickLocaleText(lang, 'إزالة من المفضلة', 'Remove favorite', 'Uit favorieten verwijderen')),
                  style: TextButton.styleFrom(foregroundColor: rose, minimumSize: const Size(44,44)),
                ),
          ]),
          ],
        ],
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatusIcon({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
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

  const _MetaPill({
    required this.icon,
    required this.label,
    required this.color,
    this.tintLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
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
