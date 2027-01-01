import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_routes.dart';
import '../../widgets/student_browse_navigation.dart';
import '../../config/design_tokens.dart';
import '../../core/utils/error_message.dart';
import '../../providers/user_lists_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/learning_tracks_provider.dart';
import '../../providers/repositories_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/learning_journey_provider.dart';
import '../../providers/learning_provider.dart';
import '../../providers/problems_provider.dart';
import '../../providers/daily_challenge_provider.dart';
import '../../providers/student_badges_provider.dart';
import '../../providers/leaderboard_provider.dart';
import '../../providers/premium_analytics_provider.dart';
import '../../providers/premium_reports_provider.dart';
import '../../core/network/api_envelope.dart';
import '../../widgets/mathworld_feedback.dart';
import '../../widgets/app_states.dart';
import '../../widgets/problem_card.dart';
import '../../widgets/practice_collection_header.dart';
import '../../widgets/mathworld_pagination.dart';
import '../../utils/locale_text.dart';

/// Displays localized solved problems with consistent spacing.
class SolvedScreen extends ConsumerStatefulWidget {
  const SolvedScreen({super.key});

  @override
  ConsumerState<SolvedScreen> createState()=>_SolvedScreenState();
}
class _SolvedScreenState extends ConsumerState<SolvedScreen> {
  int _page=1;
  bool _resetting=false;
  Future<void> _restart({int? problemId}) async {
    if(_resetting)return;
    final actor=ref.read(authProvider).user?.id;
    final selected=ref.read(trackSelectionProvider);
    final scope=selected.valueOrNull;
    final stageId=trackNumber(scope?['StageId']);
    final trackId=scope?['TrackId'];
    if(actor==null||selected.isLoading||selected.hasError||stageId<=0||
        (scope?['Enabled']==true&&trackNumber(trackId)<=0))return;
    final lang=context.locale.languageCode;
    setState(()=>_resetting=true);
    try {
      final accepted=await showMathWorldConfirmation(context,
        title:pickLocaleText(lang,'تأكيد إعادة التدريب','Confirm practice restart','Opnieuw oefenen bevestigen'),
        message:(problemId==null?pickLocaleText(lang,'إعادة تدريب جميع المسائل المحلولة في صفك الحالي؟','Restart all solved questions in your current grade?','Alle opgeloste opgaven in dit leerjaar opnieuw starten?'):pickLocaleText(lang,'إعادة تدريب هذه المسألة؟','Restart this question?','Deze opgave opnieuw starten?'))+
          '\n'+pickLocaleText(lang,'تعود المسائل إلى غير محلولة. النقاط الدائمة والمفضلة والشهادات محفوظة.','Questions become unsolved. Lifetime points, favorites and certificates are preserved.','Opgaven worden weer onopgelost. Totale punten, favorieten en certificaten blijven behouden.'),
        cancel:pickLocaleText(lang,'إلغاء','Cancel','Annuleren'),confirm:pickLocaleText(lang,'تأكيد','Confirm','Bevestigen'));
      if(accepted!=true||!mounted||ref.read(authProvider).user?.id!=actor)return;
      final latest=await ref.refresh(trackSelectionProvider.future);
      if(!mounted||ref.read(authProvider).user?.id!=actor)return;
      if(latest['StageId']!=stageId||latest['TrackId']!=trackId)throw StateError('Practice scope changed');
      final response=await ref.read(apiClientProvider).post('/users/practice/reset-solved',
        data:{'StageId':stageId,'TrackId':trackId,if(problemId!=null)'ProblemId':problemId});
      final result=ApiEnvelope.map(response.data);
      if(result['PracticeCycleReset']!=true||result['SolvedOnly']!=true||result['StageId']!=stageId||
          result['TrackId']!=trackId||result['ProblemId']!=problemId||
          ['ResetProblems','ResetSolved','PreservedFavorites'].any((key)=>result[key] is! int||(result[key] as int)<0))throw StateError('Practice reset scope not confirmed');
      if(!mounted||ref.read(authProvider).user?.id!=actor)return;
      ref.invalidate(solvedProvider);ref.invalidate(favoritesProvider);
      ref.invalidate(trackProgressProvider);ref.invalidate(trackPracticeProvider);
      ref.invalidate(learningJourneyProvider);ref.invalidate(dashboardProvider);
      ref.invalidate(errorNotebookProvider);ref.invalidate(problemsProvider);
      ref.invalidate(dailyChallengeProvider);ref.invalidate(studentBadgesProvider);
      ref.invalidate(currentGradeReportProvider);
      ref.invalidate(premiumAnalyticsProvider);ref.invalidate(filteredPremiumAnalyticsProvider);ref.invalidate(leaderboardProvider);
      setState(()=>_page=1);
      showMathWorldNotice(context,pickLocaleText(lang,'تمت إعادة التدريب.','Practice restarted.','Oefenen opnieuw gestart.'),kind:MathWorldNoticeKind.success);
    }catch(error){
      if(mounted&&ref.read(authProvider).user?.id==actor)showMathWorldNotice(context,localizedErrorMessage(error),kind:MathWorldNoticeKind.error);
    }finally{if(mounted)setState(()=>_resetting=false);}
  }
  @override
  Widget build(BuildContext context) {
    final solvedState = ref.watch(solvedProvider(_page));
    final selected=ref.watch(trackSelectionProvider);
    final scope=selected.valueOrNull;
    final ready=!selected.isLoading&&!selected.hasError&&trackNumber(scope?['StageId'])>0&&
        (scope?['Enabled']!=true||trackNumber(scope?['TrackId'])>0);
    final lang=context.locale.languageCode;
    final ar=lang=='ar';

    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: _resetting?null:const StudentBrowseNavigation(parentIndex:0),
      body: SafeArea(
          top: false,
          child: Column(children: [
            Padding(padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md), child: PracticeCollectionHeader(title:'solved_problems'.tr(),kicker:'05 / ∞',accent:AppColors.success,icon:Icons.check_circle_outline_rounded)),
            Expanded(child: solvedState.when(
            skipLoadingOnRefresh:true,skipLoadingOnReload:false,
            loading: () => const AppContentSkeleton(count:5,layout:AppSkeletonLayout.problem),
            error: (error, __) => AppErrorView(
              message: localizedErrorMessage(error),
              onRetry: () => ref.invalidate(solvedProvider(_page)),
            ),
            data: (result) {
            final items=result.problems;
            if(items.isEmpty&&_page>1) {
              return Center(child:TextButton(onPressed:()=>setState(()=>_page=1),child:Text(pickLocaleText(lang,'العودة لأول صفحة','Back to first page','Terug naar eerste pagina'))));
            }
              if (items.isEmpty) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: AppSpacing.studentPage,
                  children: [
                    Text('${pickLocaleText(lang,'إجمالي المحلولة','Solved questions','Opgeloste opgaven')}: ${result.total}'),
                    AppEmptyView(
                      icon: Icons.check_circle_outline,
                      title: 'no_solved_yet'.tr(),
                      action: FilledButton.icon(
                        onPressed: () {
                          Navigator.pushNamed(context, AppRoutes.home,
                            arguments: {'initialTab': 1});
                        },
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text('start_solving'.tr()),
                      ),
                    ),
                  ],
                );
              }

              return RefreshIndicator(
                onRefresh: () => ref.refresh(solvedProvider(_page).future),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: AppSpacing.studentPage,
                  itemCount: items.length + 2,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Text('${pickLocaleText(lang,'إجمالي المحلولة','Solved questions','Opgeloste opgaven')}: ${result.total}',style:Theme.of(context).textTheme.titleSmall), const SizedBox(height:6), OutlinedButton.icon(onPressed:ready&&!_resetting&&!solvedState.isLoading?()=>_restart():null,icon:const Icon(Icons.restart_alt),label:Text(pickLocaleText(lang,'إعادة تدريب جميع المحلولة','Restart all solved','Alle opgeloste opnieuw starten')))]);
                    }
                    if(index==items.length+1&&result.totalPages<=1)return const SizedBox.shrink();
                    if(index==items.length+1)return MathWorldPagination(page:result.page,pageCount:result.totalPages,arabic:ar,onChanged:(p)=>setState(()=>_page=p));
                    final problem = items[index - 1];
                    return ProblemCard(
                      compactCollection: true,
                      problem: problem,
                      onReset:ready&&!_resetting&&!solvedState.isLoading?()=>_restart(problemId:problem.id):null,
                      showReset:true,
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
          )),
          ]),
      ),
    );
  }
}
