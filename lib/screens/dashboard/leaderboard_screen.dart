import 'dart:ui' as ui;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../widgets/student_grid_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_routes.dart';
import '../../widgets/student_browse_navigation.dart';
import '../../config/design_tokens.dart';
import '../../core/utils/error_message.dart';
import '../../providers/auth_provider.dart';
import '../../providers/leaderboard_provider.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/app_states.dart';
import '../../utils/layout_utils.dart';
import '../../widgets/mathworld_pagination.dart';
import '../../widgets/mobile_section.dart';
import '../../widgets/student_customization.dart';
import '../../utils/locale_text.dart';

/// Read-only stage leaderboard, with anonymous peers and the learner's own rank.
class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  String _period = 'all';
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final stageId = ref.watch(authProvider).user?.currentStageId;
    final language = context.locale.languageCode;
    final isArabic = language == 'ar';

    final header = StudentGridHeader(title:'leaderboard_title'.tr(),color:const Color(0xFF514018),accent:AppColors.rewardGold,icon:Icons.emoji_events_outlined);
    if (stageId == null) {
      return Scaffold(
        appBar: AppBar(),
        body: SafeArea(top:false,child:Column(children:[
          Padding(padding:const EdgeInsets.fromLTRB(AppSpacing.lg,0,AppSpacing.lg,AppSpacing.md),child:header),
          Expanded(child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('leaderboard_choose_stage'.tr()),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: () => Navigator.pushNamed(context, AppRoutes.learningStage),
                child: Text('learning_stage'.tr()),
              ),
            ],
          ),
        )),
        ])),
      );
    }

    final filter = (stageId: stageId, period: _period, page: _page);
    final result = ref.watch(leaderboardProvider(filter));

    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: const StudentBrowseNavigation(parentIndex:0),
      body: SafeArea(
          top: false,
          child: RefreshIndicator(
            onRefresh: () =>
                ref.refresh(leaderboardProvider(filter).future).then((_) {}),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.studentPage,
              children: [
                header,
                const SizedBox(height:16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _periodChip('all', 'leaderboard_all'),
                    _periodChip('weekly', 'leaderboard_weekly'),
                    _periodChip('monthly', 'leaderboard_monthly'),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                result.when(
                  skipLoadingOnRefresh:false,skipLoadingOnReload:false,
                  loading: () => const AppContentSkeleton(count:5),
                  error: (error, _) => GlassCard(
                    child: Column(
                      children: [
                        Text(localizedErrorMessage(error)),
                        const SizedBox(height: AppSpacing.sm),
                        OutlinedButton(
                          onPressed: () => ref.invalidate(leaderboardProvider(filter)),
                          child: Text('retry'.tr()),
                        ),
                      ],
                    ),
                  ),
                  data: (leaderboard) {
                    // Recover from an out-of-range page automatically. A
                    // changing leaderboard should never show a false empty
                    // result while valid rankings remain on the first page.
                    if (leaderboard.entries.isEmpty &&
                        leaderboard.totalLearners > 0 &&
                        _page > 1) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && _page > 1) {
                          setState(() => _page = 1);
                        }
                      });
                      return const AppLoadingView(mode:AppLoadingMode.filter);
                    }
                    if (leaderboard.entries.isEmpty) {
                      return GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.emoji_events_outlined, size: 36),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              pickLocaleText(language,
                                'ما في نتائج ترتيب لهالفترة ضمن مرحلتك.',
                                'No ranked solves in your stage for this period.',
                                'Geen gerangschikte opgaven in jouw niveau voor deze periode.'),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              leaderboard.stageParticipants != null &&
                                      leaderboard.stageParticipants! > 0
                                  ? pickLocaleText(language,
                                      'يوجد ${leaderboard.stageParticipants} طالب في مرحلتك، لكن ما في حلول مسجلة خلال هالفترة. حلّ مسألة لتظهر بالترتيب.',
                                      '${leaderboard.stageParticipants} learners selected this stage, but nobody has recorded a solve this period. Solve a problem to join the ranking.',
                                      '${leaderboard.stageParticipants} leerlingen kozen dit niveau, maar niemand heeft in deze periode een opgave opgelost. Los een opgave op om mee te doen.')
                                  : pickLocaleText(language,
                                      'حتى يظهر طالب بالمتفوقين، لازم يحل مسألة ويكسب نقاط ضمن المرحلة المحددة.',
                                      'A learner appears after earning points by solving a problem in this stage.',
                                      'Een leerling verschijnt na het verdienen van punten door een opgave in dit niveau op te lossen.'),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            if (_period != 'all')
                              OutlinedButton(
                                onPressed: () => setState(() {
                                  _period = 'all';
                                  _page = 1;
                                }),
                                child: Text('leaderboard_all'.tr()),
                              )
                            else
                              OutlinedButton.icon(
                                onPressed: () => Navigator.pushNamedAndRemoveUntil(
                                  context, AppRoutes.home, (route) => false),
                                icon: LayoutUtils.backIcon(context),
                                label: Text(pickLocaleText(language,
                                    'العودة لمتابعة التعلّم',
                                    'Return to learning',
                                    'Terug naar leren')),
                              ),
                          ],
                        ),
                      );
                    }
                    final maxPage = (leaderboard.totalLearners /
                            (leaderboard.pageSize <= 0 ? 20 : leaderboard.pageSize))
                        .ceil()
                        .clamp(1, 1000000);
                    final top=leaderboard.entries.where((e)=>e.rank>=1&&e.rank<=3).toList();
                    final podium=top.length==3&&top.map((e)=>e.rank).toSet().length==3 && MediaQuery.sizeOf(context).width >= 420 && MediaQuery.textScalerOf(context).scale(14) <= 16;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          leaderboard.stageName(language),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (leaderboard.stageParticipants != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            pickLocaleText(language,
                                'طلاب المرحلة: ${leaderboard.stageParticipants} · الطلاب المتفوقون: ${leaderboard.totalLearners}',
                                'Stage learners: ${leaderboard.stageParticipants} · Ranked solvers: ${leaderboard.totalLearners}',
                                'Leerlingen in niveau: ${leaderboard.stageParticipants} · Gerangschikt: ${leaderboard.totalLearners}'),
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                        if (leaderboard.myRank != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                            child: Text(
                              '${'leaderboard_my_rank'.tr()}: \u2066#${leaderboard.myRank}\u2069',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                        if(podium)...[
                          const SizedBox(height:16),
                          MobilePanel(child:Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
                            for(final rank in [2,1,3])Expanded(child:Builder(builder:(context){
                              final entry=top.firstWhere((e)=>e.rank==rank);
                              final color=rank==1?AppColors.rewardGold:rank==2?const Color(0xFF8491A3):const Color(0xFFB87333);
                              return Semantics(label:'#$rank · ${_peerDisplayName(entry.displayName,language)} · ${entry.points}',child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:Column(mainAxisSize:MainAxisSize.min,children:[
                                Stack(clipBehavior:Clip.none,children:[
                                  StudentAvatar(avatarKey:entry.avatarKey,size:rank==1?62:54),
                                  PositionedDirectional(bottom:-3,end:-3,child:Container(padding:const EdgeInsets.all(4),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surface,shape:BoxShape.circle,border:Border.all(color:color)),child:Icon(rank==1?Icons.emoji_events_rounded:Icons.workspace_premium_rounded,color:color,size:19))),
                                ]),
                                const SizedBox(height:8),Text('#$rank',textDirection:ui.TextDirection.ltr,style:const TextStyle(fontWeight:FontWeight.w800)),
                                Text(_peerDisplayName(entry.displayName,language),textAlign:TextAlign.center,style:Theme.of(context).textTheme.labelMedium),
                                Text('${entry.points}',style:TextStyle(color:Theme.of(context).brightness==Brightness.dark?AppColors.rewardGold:AppColors.rewardGoldInk,fontWeight:FontWeight.w800)),
                                Text('${entry.solvedProblems} ${'leaderboard_solved'.tr()}',textAlign:TextAlign.center,style:Theme.of(context).textTheme.labelSmall),
                                if(entry.isCurrentUser)Icon(Icons.verified_rounded,color:Theme.of(context).colorScheme.primary,size:17),
                                const SizedBox(height:8),Container(height:rank==1?44:28,width:double.infinity,decoration:BoxDecoration(color:color.withValues(alpha:.16),border:Border(top:BorderSide(color:color,width:3)))),
                              ])));
                            })),
                          ])),
                          const SizedBox(height:16),
                        ],
                        ...leaderboard.entries.where((entry)=>!podium||entry.rank>3).map((entry) {
                          final theme = Theme.of(context);
                          final scheme = theme.colorScheme;
                          final dark = theme.brightness == Brightness.dark;
                          // Medal colors depend on the actual global rank,
                          // not on this page's position in the result list.
                          final Color? medalColor = switch (entry.rank) {
                            1 => AppColors.rewardGold, // Gold
                            2 => const Color(0xFF8491A3), // Silver
                            3 => const Color(0xFFB87333), // Bronze
                            _ => null,
                          };
                          final cardBackground = entry.isCurrentUser
                              ? (dark ? const Color(0xFF34234A) : const Color(0xFFF6F0FF))
                              : scheme.surface;
                          final cardBorder = BorderSide(
                            color: entry.isCurrentUser ? AppColors.brandPurple.withValues(alpha:.5) : scheme.outlineVariant,
                          );
                          Widget metric(int value,String label,{Color? color}) => Expanded(
                            child:Column(mainAxisSize:MainAxisSize.min,children:[
                              Text('$value',style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800,color:color)),
                              const SizedBox(height:2),
                              Text(label,textAlign:TextAlign.center,style:theme.textTheme.bodySmall),
                            ]),
                          );
                          return Padding(
                            padding:const EdgeInsets.only(bottom:AppSpacing.sm),
                            child:GlassCard(atlasAccent:medalColor??(entry.isCurrentUser?scheme.primary:scheme.outlineVariant),color:cardBackground,border:cardBorder,padding:const EdgeInsets.all(12),
                              child:Column(children:[
                                Row(children:[
                                  Padding(padding:const EdgeInsetsDirectional.only(end:10,bottom:3),child:Stack(clipBehavior:Clip.none,children:[
                                    StudentAvatar(avatarKey:entry.avatarKey,size:42),
                                    PositionedDirectional(bottom:-4,end:-8,child:Semantics(label:pickLocaleText(language,'المركز ${entry.rank}','Rank ${entry.rank}','Plaats ${entry.rank}'),child:Container(
                                      padding:const EdgeInsets.symmetric(horizontal:6,vertical:2),
                                      decoration:BoxDecoration(color:scheme.surface,borderRadius:BorderRadius.circular(20),border:Border.all(color:medalColor??scheme.outlineVariant)),
                                      child:Row(mainAxisSize:MainAxisSize.min,children:[
                                        if(medalColor!=null)...[Icon(Icons.workspace_premium_rounded,size:14,color:medalColor),const SizedBox(width:2)],
                                        Text('${entry.rank}',style:theme.textTheme.labelSmall?.copyWith(fontWeight:FontWeight.w800,color:scheme.onSurface)),
                                      ]),
                                    ))),
                                  ])),
                                  const SizedBox(width:8),
                                  Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                                    Text(_peerDisplayName(entry.displayName,language),style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)),
                                    if(entry.isCurrentUser)Text(pickLocaleText(language,'ترتيبك','Your ranking','Jouw positie'),style:theme.textTheme.bodySmall?.copyWith(color:dark?const Color(0xFFD8C0FF):AppColors.brandPurple,fontWeight:FontWeight.w700)),
                                  ])),
                                ]),
                                const SizedBox(height:8),
                                Divider(height:1,color:scheme.outlineVariant),
                                const SizedBox(height:10),
                                Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
                                  metric(entry.solvedProblems,pickLocaleText(language,'مسائل محلولة','Solved','Opgelost')),
                                  metric(entry.points,pickLocaleText(language,'النقاط','Points','Punten'),color:dark?AppColors.rewardGold:AppColors.rewardGoldInk),
                                  metric(entry.firstTryCorrect,pickLocaleText(language,'من أول محاولة','First try','Eerste poging')),
                                ]),
                              ]),
                            ),
                          );
                        }),
                        const SizedBox(height: AppSpacing.md),
                        if(maxPage>1)MathWorldPagination(page:_page,pageCount:maxPage,arabic:isArabic,onChanged:(p)=>setState(()=>_page=p)),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'leaderboard_privacy'.tr(),
                          textAlign: isArabic ? TextAlign.right : TextAlign.left,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
      ),
    );
  }

  // Use the verified, privacy-shortened name returned by the authenticated
  // leaderboard API, not a numbered or fabricated local label.
  String _peerDisplayName(String name, String language) {
    final display = name.trim();
    return display.isNotEmpty ? display : pickLocaleText(language, 'طالب', 'Learner', 'Leerling');
  }

  Widget _periodChip(String value, String translationKey) {
    return ChoiceChip(
      label: Text(translationKey.tr()),
      selected: _period == value,
      onSelected: (_) => setState(() {
        _period = value;
        _page = 1;
      }),
    );
  }
}
