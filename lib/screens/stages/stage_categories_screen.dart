import 'dart:ui' as ui;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../widgets/mathworld_feedback.dart';
import '../../widgets/locked_category_overlay.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../config/app_routes.dart';
import '../settings/settings_screen.dart';
import '../../config/design_tokens.dart';
import '../../config/atlas_geometry_tokens.dart';
import '../../core/utils/error_message.dart';
import '../../models/category.dart';
import '../../models/stage.dart';
import '../../providers/auth_provider.dart';
import '../../providers/stages_provider.dart';
import '../../providers/stage_category_access_provider.dart';
import '../../providers/learning_journey_provider.dart';
import '../../providers/problems_provider.dart';
import '../../providers/repositories_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/user_lists_provider.dart';
import '../../providers/learning_provider.dart';
import '../../providers/daily_challenge_provider.dart';
import '../../providers/student_badges_provider.dart';
import '../../providers/premium_analytics_provider.dart';
import '../../providers/premium_reports_provider.dart';
import '../../providers/leaderboard_provider.dart';
import '../../utils/layout_utils.dart';
import '../../widgets/app_states.dart';
import '../../widgets/mobile_section.dart';
import '../../widgets/atlas_topic_card.dart';
import '../../widgets/math_background.dart';
import '../../widgets/stage_math_glyph.dart';
import '../../widgets/topic_geometry_glyph.dart';
import '../../widgets/curriculum_framework_note.dart';
import '../../widgets/published_stage_skills_panel.dart';
import '../../widgets/category_skills_dialog.dart';
import '../../widgets/learning_track_workspace.dart';
import '../../providers/learning_tracks_provider.dart';

/// Displays localized categories for the selected educational stage.
class StageCategoriesScreen extends ConsumerWidget {
  final Stage? stage;
  final bool embedded;

  const StageCategoriesScreen({super.key, this.stage, this.embedded = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arguments = this.stage ?? ModalRoute.of(context)?.settings.arguments;
    if (arguments is! Stage) {
      return Scaffold(
        body: AppErrorView(onRetry: () => Navigator.maybePop(context)),
      );
    }

    final stage = arguments;
    final accessState = ref.watch(stageCategoryAccessProvider(stage.id));
    // Actual journey data, never a guessed learning result.
    final journey = ref.watch(learningJourneyProvider).valueOrNull;
    final solvedCounts = <int, int>{};
    if (journey?.stageId == stage.id) {
      for (final result in journey!.categories) {
        solvedCounts[result.categoryId] = result.solvedProblems;
      }
    }
    final user = ref.watch(authProvider.select((state) => state.user));
    final premiumState = user?.role == 'Student'
        ? ref.watch(studentPremiumProvider)
        : null;
    bool canRestartLegacy({int? categoryId}) {
      final owner=ref.read(authProvider).user;
      final progress=ref.read(learningJourneyProvider);
      final catalog=ref.read(stageCategoryAccessProvider(stage.id));
      final entitlement=ref.read(studentPremiumProvider);
      final j=progress.valueOrNull;
      final a=catalog.valueOrNull;
      if(owner?.role!='Student'||owner?.id!=user?.id||owner?.currentStageId!=stage.id||
          progress.isLoading||progress.hasError||catalog.isLoading||catalog.hasError||
          entitlement.isLoading||entitlement.hasError||entitlement.valueOrNull==null||
          j==null||j.stageId!=stage.id||j.trackId!=null||a==null||a.stageId!=stage.id)return false;
      final targets=a.categories.where((c)=>categoryId==null||c.id==categoryId).toList();
      if(targets.isEmpty)return false;
      if(categoryId==null&&(j.totalProblems<=0||j.solvedProblems!=j.totalProblems))return false;
      return targets.every((c)=>(entitlement.valueOrNull==true||a.freeCategoryIds.contains(c.id))&&
        (c.problemsCount??0)>0&&j.categories.any((s)=>s.categoryId==c.id&&s.accessVerified&&!s.isLocked&&s.totalProblems==c.problemsCount&&s.solvedProblems==c.problemsCount));
    }
    Future<void> restartPractice({int? categoryId, required String name}) async {
      if (!canRestartLegacy(categoryId:categoryId)) return;
      final ar = context.locale.languageCode == 'ar';
      final accepted=await showMathWorldConfirmation(context,
        title:ar?'تأكيد إعادة التدريب':'Confirm practice restart',
        message:(categoryId==null?(ar?'إعادة تدريب المرحلة كاملة: ':'Restart the entire stage: '):(ar?'إعادة تدريب الفئة: ':'Restart category: '))+name+'\n\n'+
          (ar?'ستعود المسائل ضمن هذا النطاق جديدة وغير محلولة. يتصفّر تقدم التدريب ودفتر الأخطاء فقط؛ لا تتأثر النطاقات الأخرى، والمفضلة محفوظة. لا يمكن التراجع عن التصفير.':'Questions in this scope become new and unsolved. Only practice progress and error-notebook entries reset; other scopes and favorites remain. This reset cannot be undone.'),
        cancel:ar?'إلغاء':'Cancel',confirm:ar?'تأكيد':'Confirm');
      if (accepted != true || !context.mounted) return;
      if (!canRestartLegacy(categoryId:categoryId)) {
        showMathWorldNotice(context,ar?'تغيّر نطاق التدريب أو لم يعد اكتماله مؤكداً.':'Practice scope or completion changed.',kind:MathWorldNoticeKind.error);
        return;
      }
      try {
        await ref.read(problemsRepositoryProvider).resetPractice(
          stageId: stage.id, categoryId: categoryId);
        if(!context.mounted||ref.read(authProvider).user?.id!=user?.id)return;
        ref.invalidate(learningJourneyProvider);
        ref.invalidate(dashboardProvider);
        ref.invalidate(solvedProvider);
        ref.invalidate(errorNotebookProvider);
        ref.invalidate(favoritesProvider);
        ref.invalidate(problemsProvider);
        ref.invalidate(dailyChallengeProvider);
        ref.invalidate(studentBadgesProvider);
        ref.invalidate(currentGradeReportProvider);
        ref.invalidate(premiumAnalyticsProvider);
        ref.invalidate(filteredPremiumAnalyticsProvider);
        ref.invalidate(leaderboardProvider);
        ref.invalidate(stageCategoryAccessProvider(stage.id));
        if (context.mounted) {
          showMathWorldNotice(context,ar ? 'تم بدء دورة تدريب جديدة في $name.' :
              'A new practice cycle started in $name.',kind:MathWorldNoticeKind.success);
        }
      } catch (error) {
        if (context.mounted) {
          showMathWorldNotice(context,localizedErrorMessage(error),kind:MathWorldNoticeKind.error);
        }
      }
    }

    final localeCode = context.locale.languageCode;

    final content = MathBackground(
      showSymbols: false,
      child: SafeArea(
        top: embedded,
        bottom: !embedded,
        child: accessState.when(
          loading: () => AppContentSkeleton(cards:true,count:4,title:stage.getName(localeCode),sectionTitle:localeCode=='ar'?'الفئات التعليمية':'Learning topics'),
          error: (error, __) => AppErrorView(
            message: localizedErrorMessage(error),
            onRetry: () => ref.invalidate(
              stageCategoryAccessProvider(stage.id),
            ),
          ),
          data: (access) {
            // One verified stage response drives titles, entitlements and
            // published counts. Avoid a second, potentially stale /categories
            // response making the entire stage appear empty or unavailable.
            final categories = access.categories.map((item) => Category(
              id: item.id,
              nameAr: item.nameAr,
              nameEn: item.nameEn,
              descriptionAr: item.descriptionAr,
              descriptionEn: item.descriptionEn,
              icon: item.icon,
              stageId: stage.id,
              order: item.order,
              problemsCount: item.problemsCount,
              solvedCount: solvedCounts[item.id],
            )).toList()..sort((a, b) {
              final order = a.order.compareTo(b.order);
              return order != 0 ? order : a.id.compareTo(b.id);
            });
            final isPremium = premiumState?.valueOrNull ?? false;
            if (categories.isEmpty) {
              return RefreshIndicator(
                onRefresh: () => ref.refresh(stageCategoryAccessProvider(stage.id).future).then((_) {}),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    AppEmptyView(
                      icon: Icons.category_outlined,
                      title: 'no_categories'.tr(),
                      subtitle: 'no_categories_desc'.tr(),
                      action: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        alignment: WrapAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {
                              ref.invalidate(stageCategoryAccessProvider(stage.id));
                            },
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text('retry'.tr()),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }

            // Guests can browse stage metadata, but they have only Free
            // category access. Do not display Premium-only topics as unlocked.
            final isAdmin = user?.role == 'Admin';
            final hasFullAccess = isAdmin || isPremium;
            final ordered = [
              ...categories.where((category) => hasFullAccess ||
                  access.freeCategoryIds.contains(category.id)),
              ...categories.where((category) => !hasFullAccess &&
                  !access.freeCategoryIds.contains(category.id)),
            ];
            final ar = localeCode == 'ar';

            return LayoutBuilder(
              builder: (context, constraints) {
                final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                final width = constraints.maxWidth - 2 * AppSpacing.lg;
                final columns = scale > 1.3 ? 1 : width >= 980 ? 3 : width >= 600 ? 2 : 1;
                final cardWidth = (width - (columns - 1) * AppSpacing.md) / columns;

                Widget cards(List<Category> items) => Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    for (final category in items)
                      SizedBox(width: cardWidth, child: _CategoryCard(
                        category: category,
                        localeCode: localeCode,
                        stageId: stage.id,
                        stageOrder: stage.order,
                        onShowSkills: () => showCategorySkillsDialog(context,
                          category: category, stageId: stage.id, stageOrder: stage.order),
                        onRestart: canRestartLegacy(categoryId:category.id)
                          ? () => restartPractice(categoryId: category.id, name: category.getName(localeCode)) : null,
                        locked: !hasFullAccess && !access.freeCategoryIds.contains(category.id),
                      )),
                  ],
                );

                return RefreshIndicator(
                  onRefresh: () async {
                    await Future.wait([
                      ref.refresh(stageCategoryAccessProvider(stage.id).future),
                      if (user?.role == 'Student')
                        ref.refresh(studentPremiumProvider.future),
                    ]);
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    children: [
                      MobilePanel(borderColor:AppColors.stageForOrder(stage.order),child:Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 48, height: 48, alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.stageForOrder(stage.order).withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: StageMathGlyph(
                              stageOrder: stage.order,
                              color: AppColors.stageForOrder(stage.order),
                              size: 36,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AnimatedBrandHeading(title:ar?'الفئات':'Topics',style:Theme.of(context).textTheme.headlineSmall),
                                Text(
                                  stage.getName(localeCode),
                                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    color: AppColors.stageForOrder(stage.order),
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )),
                      const SizedBox(height: AppSpacing.md),
                      if (canRestartLegacy())
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: OutlinedButton.icon(
                              onPressed: () => restartPractice(
                                name: stage.getName(localeCode)),
                              icon: const Icon(Icons.restart_alt_rounded),
                              label: Text(ar ? 'إعادة تدريب المرحلة' : 'Restart stage'),
                            ),
                          ),
                        ),
                      const CurriculumFrameworkNote(),
                      PublishedStageSkillsPanel(stageId: stage.id, categories: categories),
                      const SizedBox(height: AppSpacing.lg),
                      if (user?.role == 'Student' &&
                          (premiumState?.hasError ?? false)) ...[
                        TextButton.icon(
                          onPressed: () => ref.invalidate(studentPremiumProvider),
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(ar ? 'إعادة تحميل الصلاحيات' : 'Retry access'),
                        ),
                      ],
                      cards(ordered),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
      );
    return embedded
        ? content
        : Scaffold(
            appBar: AppBar(title: Text(
        stage.getName(localeCode),
        style: TextStyle(
          color: AppColors.stageForOrder(stage.order),
          fontWeight: FontWeight.w900,
        ),
      )),
            body: content,
          );
  }
}

/// Shows only categories in the active learning stage. Unlike the original
/// Stage list this follows the user's saved stage preference.
class CurrentStageCategoriesScreen extends ConsumerWidget {
  const CurrentStageCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider.select((state) => state.user));
    final stageId = user?.currentStageId;
    if (stageId == null || user?.role != 'Student') {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: AppEmptyView(
            icon: Icons.school_outlined,
            title: 'choose_learning_stage_title'.tr(),
            subtitle: 'choose_learning_stage_desc'.tr(),
            action: FilledButton.icon(
              onPressed: () => Navigator.pushNamed(
                context,
                AppRoutes.learningStage,
              ),
              icon: Icon(LayoutUtils.forwardArrow(context), textDirection: ui.TextDirection.ltr),
              label: Text('learning_stage'.tr()),
            ),
          ),
        ),
      );
    }

    final trackCatalog = ref.watch(publishedTracksProvider(stageId));
    // Fetch the signed-in student's selection in parallel with the public catalog.
    ref.watch(trackSelectionProvider.select((state)=>state.isLoading));
    // An explicit disabled/legacy API response preserves existing stage UI.
    // A temporary failure must not silently switch a selected track to a stage.
    if (trackCatalog.isLoading && !trackCatalog.hasValue) {
      return AppContentSkeleton(cards:true,title:context.locale.languageCode=='ar'?'الفئات التعليمية':'Learning topics');
    }
    if (trackCatalog.hasError && !trackCatalog.hasValue) {
      return AppErrorView(onRetry: () => ref.invalidate(publishedTracksProvider(stageId)));
    }
    final catalog = trackCatalog.valueOrNull;
    if (catalog != null && catalog.enabled && catalog.items.isNotEmpty) {
      return LearningTrackWorkspace(key: ValueKey('tracks-${user!.id}-$stageId'), stageId: stageId, catalog: catalog);
    }

    return ref.watch(stagesProvider).when(
      loading: () => AppContentSkeleton(cards:true,count:4,title:context.locale.languageCode=='ar'?'الفئات التعليمية':'Learning topics'),
      error: (error, _) => AppErrorView(
        message: localizedErrorMessage(error),
        onRetry: () => ref.invalidate(stagesProvider),
      ),
      data: (stages) {
        for (final stage in stages) {
          if (stage.id == stageId) {
            return StageCategoriesScreen(
              key: ValueKey(stage.id),
              stage: stage,
              embedded: true,
            );
          }
        }
        // A deleted/renamed stage is not a network error. Give learners
        // a direct route to choose a valid stage instead of retrying forever.
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AppEmptyView(
              icon: Icons.school_outlined,
              title: 'choose_learning_stage_title'.tr(),
              subtitle: 'choose_learning_stage_desc'.tr(),
              action: FilledButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
                icon: const Icon(Icons.settings_outlined),
                label: Text('settings'.tr()),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final Category category;
  final String localeCode;
  final int stageId;
  final int stageOrder;
  final bool locked;
  final VoidCallback? onRestart;
  final VoidCallback onShowSkills;

  const _CategoryCard({
    required this.category,
    required this.localeCode,
    required this.stageId,
    required this.stageOrder,
    required this.locked,
    this.onRestart,
    required this.onShowSkills,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AppColors.stageForOrder(stageOrder);
    final title = category.getName(localeCode);
    final noPublishedProblems = category.problemsCount == 0;
    void openQuestions() {
      if (noPublishedProblems) return;
      Navigator.pushNamed(context, AppRoutes.problems, arguments: {
        'categoryId': category.id,
        'stageId': stageId,
        'title': title,
      });
    }

    return LockedCategoryCard(
      locked: locked, accent: accent, arabic: localeCode == 'ar', name: title,
      onUpgrade: () => _showPremiumLockedSheet(context,title),
      child: AtlasTopicCard(
        artwork: Container(
          width: 46, height: 46, alignment: Alignment.center,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isDark ? .17 : .10),
            borderRadius: AtlasGeometryTokens.actionRadius.resolve(Directionality.of(context)),
          ),
          child: _categoryIcon(accent),
        ),
        accent: accent, title: title, locked: locked,
        count: noPublishedProblems
          ? (localeCode == 'ar' ? 'لا توجد مسائل' : 'No problems')
          : category.problemsCount != null
            ? 'problems_count_value'.tr(namedArgs: {'count': '${category.problemsCount}'})
            : 'browse_all'.tr(),
        progressLabel: category.solvedCount != null && category.solvedCount! > 0
          ? (localeCode == 'ar' ? 'تم حل ${category.solvedCount} من ${category.problemsCount ?? 0}'
            : 'Solved ${category.solvedCount} of ${category.problemsCount ?? 0}') : null,
        progress: category.progress,
        openLabel: localeCode == 'ar' ? 'عرض المسائل' : 'View questions',
        skillsLabel: localeCode == 'ar' ? 'عرض المهارات' : 'View skills',
        restartLabel: localeCode == 'ar' ? 'إعادة التدريب' : 'Restart practice',
        onOpen: noPublishedProblems || locked ? null : openQuestions,
        onHeaderTap: noPublishedProblems && !locked ? () => showMathWorldNotice(context,
          localeCode == 'ar' ? 'هذه الفئة لا تحتوي على مسائل منشورة بعد.' : 'This category has no published problems yet.', kind: MathWorldNoticeKind.info) : null,
        onSkills: onShowSkills, onRestart: onRestart,
      ),
    );
  }

  Future<void> _showPremiumLockedSheet(BuildContext context, String title) async {
    final ar = localeCode == 'ar';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.lock_rounded, size: 40,
                color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: AppSpacing.md),
              Text(ar ? 'هذه الفئة متاحة مع Premium' : 'This topic requires Premium',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: AppSpacing.sm),
              Text(title, textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AppSpacing.lg),
              Text(ar
                ? 'افتح كل فئات مرحلتك وشاهد الحل قبل الإجابة واحصل على إحصائيات وتقارير شخصية.'
                : 'Unlock all topics in your stage, preview solutions, and access personal reports.',
                textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  Navigator.pushNamed(context, AppRoutes.premiumBenefits);
                },
                icon: const Icon(Icons.workspace_premium_rounded),
                label: Text(ar ? 'المميزات وترقية الحساب' : 'Benefits & upgrade'),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryIcon(Color accent) {
    final paths=topicGeometryPaths(category.id);
    if(paths!=null)return TopicGeometryGlyph(paths:paths,color:accent,size:34);
    final value = category.icon?.trim() ?? '';
    if (value.startsWith('https://') && value.toLowerCase().split('?').first.endsWith('.svg')) {
      return ColorFiltered(colorFilter: AppColors.topicArtworkFilter(accent), child: SvgPicture.network(value, width: 34, height: 34,
        placeholderBuilder: (_) => SizedBox.square(
          dimension: 24,
          child: AppInlineLoader(size:20),
        ),
        errorBuilder: (context, error, stackTrace) =>
          Icon(Icons.calculate_outlined, color: accent, size: 26),
      ));
    }
    if (value.startsWith('https://')) {
      return ColorFiltered(colorFilter: AppColors.topicArtworkFilter(accent), child: Image.network(
        value,
        width: 30,
        height: 30,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            Icon(Icons.calculate_outlined, color: accent, size: 26),
      ));
    }
    // The API may return an asset path or URL instead of a glyph.
    // Never display a long raw URL or path over the category card.
    if (value.isNotEmpty &&
        value.runes.length <= 4 &&
        !value.contains('/') &&
        !value.contains('\\')) {
      return Text(value, style: const TextStyle(fontSize: 25));
    }
    return StageMathGlyph(stageOrder: stageOrder, color: accent, size: 32);
  }

}
