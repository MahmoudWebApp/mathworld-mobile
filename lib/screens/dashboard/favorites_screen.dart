import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_routes.dart';
import '../../config/design_tokens.dart';
import '../../core/utils/error_message.dart';
import '../../providers/user_lists_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/repositories_provider.dart';
import '../../providers/problem_details_provider.dart';
import '../../providers/problems_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/learning_tracks_provider.dart';
import '../../widgets/mathworld_feedback.dart';
import '../../widgets/app_states.dart';
import '../../widgets/problem_card.dart';
import '../../widgets/practice_collection_header.dart';
import '../../widgets/mathworld_pagination.dart';

/// Displays localized favorite problems with consistent spacing.
class FavoritesScreen extends ConsumerStatefulWidget {
  final bool embedded;
  final VoidCallback? onOpenStages;

  const FavoritesScreen({
    super.key,
    this.embedded = false,
    this.onOpenStages,
  });

  @override
  ConsumerState<FavoritesScreen> createState()=>_FavoritesScreenState();
}
class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  int _page=1;
  final Set<int> _removing = {};

  Future<void> _removeFavorite(int id) async {
    if (_removing.contains(id)) return;
    final owner = ref.read(studentReadScopeProvider);
    if (owner.id == null || owner.role != 'student') return;
    setState(() => _removing.add(id));
    try {
      await ref.read(problemsRepositoryProvider).setFavorite(problemId: id, isFavorite: false);
      if (!mounted || ref.read(studentReadScopeProvider) != owner) return;
      ref.invalidate(favoritesProvider);
      ref.invalidate(solvedProvider);
      ref.invalidate(problemDetailsProvider(id));
      ref.invalidate(problemsProvider);
      ref.invalidate(dashboardProvider);
      ref.invalidate(trackPracticeProvider);
    } catch (error) {
      if (mounted && ref.read(studentReadScopeProvider) == owner) {
        showMathWorldNotice(context, localizedErrorMessage(error), kind: MathWorldNoticeKind.error);
      }
    } finally {
      if (mounted) setState(() => _removing.remove(id));
    }
  }
  @override
  Widget build(BuildContext context) {
    final embedded=widget.embedded;
    final onOpenStages=widget.onOpenStages;
    final favoritesState = ref.watch(favoritesProvider(_page));

    final body = SafeArea(
        top: false,
        bottom: !embedded,
        child: favoritesState.when(
            skipLoadingOnRefresh:true,skipLoadingOnReload:false,
          loading: () => AppContentSkeleton(count:5,layout:AppSkeletonLayout.problem,title:embedded?'favorites'.tr():null),
          error: (error, __) => AppErrorView(
            message: localizedErrorMessage(error),
            onRetry: () => ref.invalidate(favoritesProvider(_page)),
          ),
          data: (result) {
            final items=result.problems;
            if(items.isEmpty&&_page>1) {
              return Center(child:TextButton(onPressed:()=>setState(()=>_page=1),child:Text(context.locale.languageCode=='ar'?'العودة لأول صفحة':'Back to first page')));
            }
            if (items.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                children: [
                  PracticeCollectionHeader(title:'favorites'.tr(),kicker:'04 / ∞',accent:AppColors.error,icon:Icons.favorite_rounded,count:result.total),
                  const SizedBox(height: AppSpacing.lg),
                  AppEmptyView(
                    icon: Icons.favorite_border,
                    iconColor: AppColors.error,
                    title: 'no_favorites_yet'.tr(),
                    action: FilledButton.icon(
                      onPressed: () {
                        if (onOpenStages != null) {
                          onOpenStages();
                        } else {
                          Navigator.pushNamed(context, AppRoutes.home,
                              arguments: {'initialTab': 1});
                        }
                      },
                      icon: const Icon(Icons.search),
                      label: Text('browse_all'.tr()),
                    ),
                  ),
                ],
              );
            }

            const headerOffset = 1;

            return RefreshIndicator(
              onRefresh: () => ref.refresh(favoritesProvider(_page).future),
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                itemCount: items.length + headerOffset + 1,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    final ar=context.locale.languageCode=='ar';
                    return PracticeCollectionHeader(title:'favorites'.tr(),kicker:'04 / ∞',accent:AppColors.error,icon:Icons.favorite_rounded,count:result.total,countLabel:ar?'إجمالي المفضلة':'Saved problems');
                  }
                  if(index==items.length+headerOffset&&result.totalPages<=1)return const SizedBox.shrink();
                  if(index==items.length+headerOffset)return MathWorldPagination(page:result.page,pageCount:result.totalPages,arabic:context.locale.languageCode=='ar',onChanged:(p)=>setState(()=>_page=p));
                  final problem = items[index - headerOffset];
                  return ProblemCard(
                    problem: problem,
                    favoriteRemovalBusy: _removing.contains(problem.id),
                    onRemoveFavorite: () => _removeFavorite(problem.id),
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        AppRoutes.problemDetails,
                        arguments: problem.id,
                      );
                    },
                  );
                },
              ),
            );
          },
        ),
    );

    if (embedded) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(title: Text('favorites'.tr())),
      body: body,
    );
  }
}
