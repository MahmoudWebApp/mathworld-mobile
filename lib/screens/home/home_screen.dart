import '../../widgets/journey_milestone.dart';
import 'dart:ui' as ui;
import '../../widgets/student_grid_header.dart';
import '../../widgets/challenge_station_path.dart';
import '../../widgets/premium_crown.dart';
import '../../widgets/student_customization.dart';
import '../../providers/student_customization_provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_routes.dart';
import '../../config/design_tokens.dart';
import '../../core/utils/error_message.dart';
import '../../models/learning_journey.dart';
import '../../models/daily_challenge.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/learning_journey_provider.dart';
import '../../providers/daily_challenge_provider.dart';
import '../../providers/student_badges_provider.dart';
import '../../utils/layout_utils.dart';
import '../../widgets/app_states.dart';
import '../../widgets/student_badges_card.dart';
import '../../widgets/rich_math_text.dart';
import '../../widgets/learning_session_cards.dart';
import '../certificates/certificates_screen.dart';
import '../premium/custom_exams_screen.dart';

import '../../widgets/mobile_section.dart';
import '../../widgets/journey_mission_banner.dart';
import '../../widgets/atlas_learning_progress.dart';
import '../../widgets/learning_track_workspace.dart';
import '../../widgets/student_browse_navigation.dart';
import '../../providers/learning_tracks_provider.dart';
import '../../utils/student_presentation.dart';

/// Show navigation immediately; independent failures must not block the home page.
class HomeScreen extends ConsumerStatefulWidget {
  final VoidCallback onOpenStages;
  const HomeScreen({super.key,required this.onOpenStages});
  @override ConsumerState<HomeScreen> createState()=>_HomeScreenState();
}
class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _resuming=false;
  @override Widget build(BuildContext context){
    final ar=context.locale.languageCode=='ar';
    final user=ref.watch(authProvider.select((s)=>(name:s.user?.fullName??'',premium:s.user?.subscriptionType.toLowerCase()=='premium')));
    final customization=ref.watch(studentCustomizationProvider).valueOrNull;
    final displayName=customization?.displayName??user.name;
    final journeyState=ref.watch(learningJourneyProvider);
    final j=journeyState.valueOrNull;
    final selection=j==null?null:ref.watch(trackSelectionProvider);
    final profile=journeyPresentation(selection==null||selection.isLoading||selection.hasError?null:selection.valueOrNull,j?.stageId,j?.trackId);
    final young=profile==StudentPresentation.early||profile==StudentPresentation.discovery;
    final practiceColor=profile==StudentPresentation.early?const Color(0xFF49208A):profile==StudentPresentation.discovery?const Color(0xFF392071):const Color(0xFF251747);
    final practiceIcon=profile==StudentPresentation.early?Icons.extension_outlined:profile==StudentPresentation.discovery?Icons.explore_outlined:profile==StudentPresentation.professional?Icons.school_outlined:Icons.auto_stories_outlined;
    final recommended=j?.recommendedCategory;
    final dashboardState=ref.watch(dashboardProvider);
    final dashboard=dashboardState.valueOrNull;
    // Optional requests must not compete with the initial core reads.
    // If both fail, still allow the independent tools to recover.
    final primaryReady = (j != null || !journeyState.isLoading) &&
        (dashboard != null || !dashboardState.isLoading);
    final examsEnabled=primaryReady&&ref.watch(customExamAvailabilityProvider).valueOrNull==true;
    final primary=Theme.of(context).colorScheme.primary;
    final gold=AppColors.pointsGold(context);
    final stageAccent=j==null?primary:AppColors.stageForIdentity(j.stageId,j.nameEn.isNotEmpty?j.nameEn:j.nameAr);
    String tr(String a,String e)=>ar?a:e;
    Future<void> resumeNextProblem() async {
      if(_resuming)return;
      setState(()=>_resuming=true);
      try{
        final latest=ref.read(learningJourneyProvider);
        final current=latest.isLoading||latest.hasError?null:latest.valueOrNull;
        final scope=ref.read(studentReadScopeProvider);
        final next=current?.recommendedCategory;
        if(current!=null&&scope.id!=null&&scope.role=='student'&&scope.stage==current.stageId&&next!=null){
          final trackId=current.trackId;
          if(trackId!=null&&trackId>0){
            await Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>TrackPracticeScreen(id:trackId,categoryId:next.categoryId,name:next.getName(ar?'ar':'en'))));
          }else{
            await Navigator.pushNamed(context,AppRoutes.problems,arguments:{'categoryId':next.categoryId,'stageId':current.stageId,'title':next.getName(ar?'ar':'en')});
          }
        }else{
          await Navigator.pushNamed(context,AppRoutes.premiumReport);
        }
      }finally{if(mounted)setState(()=>_resuming=false);}
    }

    final sections=<Widget>[
      StudentGridHeader(title:tr('الرئيسية','Dashboard'),color:const Color(0xFF251747),accent:const Color(0xFFBC9AFF),icon:Icons.home_outlined),
      Row(children:[
        StudentAvatar(avatarKey:customization?.avatarKey),
        const SizedBox(width:12),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(mainAxisSize: MainAxisSize.min,children:[Flexible(child:Text(displayName.isEmpty?tr('أهلاً بك','Welcome'):displayName,style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800),maxLines:2,overflow:TextOverflow.ellipsis)),if(user.premium)...[
              const SizedBox(width: 6),
              const PremiumCrown(),
            ]]),
          Text([if(j!=null)j.getName(context.locale.languageCode),user.premium?'Premium':'Free'].join(' · '),style:Theme.of(context).textTheme.bodySmall?.copyWith(color:stageAccent,fontWeight:FontWeight.w700)),
        ])),
      ]),
      StudentGridSurface(color:practiceColor,padding:const EdgeInsets.all(14),
        child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Row(children:[
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(young?tr('لنكتشف الرياضيات!','Let’s explore maths!'):tr('جاهز لتحدٍ جديد؟','Ready for a new challenge?'),style:Theme.of(context).textTheme.titleMedium?.copyWith(color:Colors.white,fontWeight:FontWeight.w800)),
              if(recommended!=null)Text(recommended.getName(ar?'ar':'en'),style:const TextStyle(color:Color(0xFFE6D9FF))),
            ])),
            const SizedBox(width:12),
            Icon(practiceIcon,color:const Color(0xFFFF80CA),size:profile==StudentPresentation.early?44:36),
          ]),
          const SizedBox(height:10),
          FilledButton.icon(key:const ValueKey('home-practice-action'),onPressed:_resuming?null:resumeNextProblem,
            style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:AppColors.brandPurple,minimumSize:const Size(0,48),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8))),
            icon:_resuming?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.play_arrow_rounded),
            label:Text(recommended!=null?tr('تدرّب','Practise'):tr('استكشف رحلتك','Explore your journey'))),
        ])),
      if(j!=null||dashboard!=null)
        AtlasLearningProgress(
          title: tr('تقدمك الدراسي','Your progress'),
          pointsLabel: tr('النقاط','Points'),
          points: '${j?.displayedPoints??dashboard!.totalPoints}',
          solvedLabel: tr('المحلولة','Solved'),
          solved: j==null?'${dashboard!.solvedProblemsCount}':'${j.solvedProblems}/${j.totalProblems}',
          progressLabel: tr('الإنجاز','Progress'),
          progressValue: j==null?null:'${j.completionPercent}%',
          fraction: j==null?null:j.completionPercent/100,
          accent: stageAccent,
        )
      else MobilePanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('تقدمك الدراسي','Your progress'),style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)),
        if(journeyState.isLoading||dashboardState.isLoading)
          Row(children:[const AppInlineLoader(size:18),const SizedBox(width:10),Expanded(child:Text(tr('جارٍ تحميل تقدمك…','Loading your progress…'),style:Theme.of(context).textTheme.bodySmall))])
        else
          TextButton.icon(onPressed:(){ref.invalidate(dashboardProvider);ref.invalidate(learningJourneyProvider);},icon:const Icon(Icons.refresh),label:Text(tr('تعذّر تحميل التقدم · إعادة المحاولة','Progress unavailable · Retry'))),
      ])),
      if(j==null&&journeyState.hasError&&dashboard!=null)
        TextButton(onPressed:()=>ref.invalidate(learningJourneyProvider),child:Text(tr('تحديث تقدم الصف','Refresh grade progress'))),
      Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        MobileSectionTitle(title:tr('أدوات التعلم','Learning tools')),
        const SizedBox(height:8),
        MobilePanel(padding:EdgeInsets.zero,child:Column(children:[
           MobileActionRow(icon:Icons.auto_stories_outlined,color:const Color(0xFFC2410C),title:tr('دفتر الأخطاء','Error notebook'),onTap:()=>Navigator.pushNamed(context,AppRoutes.errorNotebook)),
          const Divider(height:1,indent:12,endIndent:12),
          MobileActionRow(icon:Icons.emoji_events_outlined,color:gold,showGoldBackground:true,title:tr('المتفوقون','Leaderboard'),onTap:()=>Navigator.pushNamed(context,AppRoutes.leaderboard)),
          if(examsEnabled)...[const Divider(height:1,indent:12,endIndent:12),MobileActionRow(icon:Icons.school_outlined,color:AppColors.brandPurple,title:tr('الامتحانات المخصصة','Custom exams'),subtitle:tr('اختبر نفسك واحصل على شهادة','Test yourself and earn a certificate'),onTap:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>const CustomExamsScreen())))],
          if(j?.learningSessionsEnabled==true)...[const Divider(height:1,indent:12,endIndent:12),MobileActionRow(icon:Icons.calculate_outlined,color:const Color(0xFF2563EB),title:tr('التدريب والتحديات','Practice & challenges'),onTap:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>_TrainingScreen(journey:j!))))],
          if(j!=null&&!j.learningSessionsEnabled&&user.premium)...[const Divider(height:1,indent:12,endIndent:12),MobileActionRow(icon:Icons.emoji_events_outlined,color:const Color(0xFFB91C1C),title:tr('تحدي اليوم','Daily challenge'),onTap:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>const _DailyChallengeScreen())))],
        ])),
      ]),
      if(!user.premium)MobilePanel(padding:EdgeInsets.zero,child:MobileActionRow(icon:Icons.workspace_premium_rounded,color:gold,title:tr('مميزات Premium','Premium benefits'),subtitle:tr('افتح جميع الفئات والتقارير والحلول','Unlock topics, reports and solutions'),onTap:()=>Navigator.pushNamed(context,AppRoutes.premiumBenefits))),
      StudentBadgesCard(loadSummary:primaryReady,compactPreview:true),
      if(j?.certificatesEnabled==true||examsEnabled)CertificateHomeSummary(journey:j,examsEnabled:examsEnabled,loadSummary:primaryReady),
      Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        MobileSectionTitle(title:tr('آخر النشاطات','Recent activity'),actionLabel:tr('عرض الكل','View all'),onAction:()=>Navigator.pushNamed(context,AppRoutes.solved)),
        if(dashboardState.isLoading&&dashboard==null)const Padding(padding:EdgeInsets.symmetric(vertical:12),child:Center(child:AppInlineLoader(size:18)))
        else if(dashboard==null)TextButton(onPressed:()=>ref.invalidate(dashboardProvider),child:Text(tr('إعادة تحميل النشاطات','Reload activity')))
        else if(dashboard.recentActivities.isEmpty)Text('no_activity_yet'.tr())
        else MobilePanel(padding:EdgeInsets.zero,child:Column(children:[
          for(final activity in dashboard.recentActivities.take(young?1:2))ListTile(
            leading:const Icon(Icons.check_circle_outline_rounded,color:AppColors.success),
            title:RichMathText(text:activity.title,inline:true,maxLines:2,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.titleSmall),
            subtitle:Text(activity.categoryName,maxLines:1,overflow:TextOverflow.ellipsis),
            trailing:LayoutUtils.forwardIcon(context),
            onTap:()=>Navigator.pushNamed(context,AppRoutes.problemDetails,arguments:activity.problemId),
          ),
        ])),
      ]),
    ];
    return SafeArea(bottom:false,child:RefreshIndicator(
      onRefresh:()async{
        try{await Future.wait([ref.refresh(dashboardProvider.future),ref.refresh(learningJourneyProvider.future)]);}catch(_){}
        if(mounted){
          ref.invalidate(studentBadgesProvider);
          ref.invalidate(customExamAvailabilityProvider);
        }
      },
      child:ListView.separated(physics:const AlwaysScrollableScrollPhysics(),padding:AppSpacing.studentPage,
        itemCount:sections.length,itemBuilder:(_,i)=>sections[i],separatorBuilder:(_,__)=>const SizedBox(height:16)),
    ));
  }
}
class _TrainingScreen extends StatelessWidget {
  final LearningJourney journey;
  const _TrainingScreen({required this.journey});
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(context.locale.languageCode=='ar'?'التدريب والتحديات':'Practice & challenges')),body:SafeArea(child:ListView(padding:const EdgeInsets.all(16),children:[LearningSessionCards(journey:journey)])));
}
class _DailyChallengeScreen extends ConsumerStatefulWidget {
  const _DailyChallengeScreen();
  @override ConsumerState<_DailyChallengeScreen> createState()=>_DailyChallengeScreenState();
}
class _DailyChallengeScreenState extends ConsumerState<_DailyChallengeScreen> {
  bool _opening=false;
  Future<void> _open(DailyChallenge original,int requestedId) async {
    if(_opening||!mounted)return;
    final owner=ref.read(studentReadScopeProvider);
    final state=ref.read(dailyChallengeProvider);
    final initial=state.valueOrNull;
    final visited=<int>{};
    if(owner.id==null||owner.role!='student'||owner.stage!=original.stageId||
        state.isLoading||state.hasError||initial?.nextForSession(original,visited)!=requestedId)return;
    setState(()=>_opening=true);
    try{
      var nextId=requestedId;
      while(mounted&&ref.read(studentReadScopeProvider)==owner&&
          ModalRoute.of(context)?.isCurrent==true&&visited.add(nextId)&&visited.length<=original.problems.length){
        final submitted=await Navigator.pushNamed(context,AppRoutes.problemDetails,arguments:{'problemId':nextId,'dailyChallenge':true});
        if(!mounted||submitted!=true||ref.read(studentReadScopeProvider)!=owner)break;
        final latest=await ref.read(dailyChallengeProvider.future);
        if(!mounted||ref.read(studentReadScopeProvider)!=owner)break;
        final next=latest?.nextForSession(original,visited);
        if(next==null)break;
        nextId=next;
      }
    }catch(_){
      if(mounted&&ref.read(studentReadScopeProvider)==owner)ref.invalidate(dailyChallengeProvider);
    }finally{if(mounted)setState(()=>_opening=false);}
  }
  @override Widget build(BuildContext context){
    final state=ref.watch(dailyChallengeProvider);
    final ar=context.locale.languageCode=='ar';
    return Scaffold(appBar:AppBar(),bottomNavigationBar:const StudentBrowseNavigation(parentIndex:0),body:SafeArea(top:false,child:Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(AppSpacing.lg,0,AppSpacing.lg,AppSpacing.md),child:JourneyMissionBanner(title:ar?'تحدي اليوم':'Daily challenge',challenge:true,compact:true)),
      Expanded(child:state.when(
      loading:()=>const AppContentSkeleton(count:3),
      error:(e,_)=>AppErrorView(message:localizedErrorMessage(e),onRetry:()=>ref.invalidate(dailyChallengeProvider)),
      data:(challenge)=>challenge==null?Center(child:Text(ar?'لا يوجد تحدٍ متاح حالياً':'No challenge currently available')):ListView(padding:AppSpacing.studentPage,children:[
        DailyPracticeCard(challenge:challenge,ar:ar,onOpen:_opening?null:(id)=>_open(challenge,id)),
      ]),
    )),
    ])));
  }
}
class DailyPracticeCard extends StatelessWidget {
  const DailyPracticeCard({
    super.key,
    required this.challenge,
    required this.ar,
    required this.onOpen,
  });

  final DailyChallenge challenge;
  final bool ar;
  final ValueChanged<int>? onOpen;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).brightness == Brightness.dark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
    return MobilePanel(borderColor:color.withValues(alpha:.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if(challenge.problems.isNotEmpty)Row(children: [
            Icon(Icons.today_outlined, color: color),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(
              ar ? 'تقدمك اليوم' : 'Today’s progress',
              style: Theme.of(context).textTheme.titleMedium,
            )),
            Text('${challenge.completed} / ${challenge.total}',textDirection:ui.TextDirection.ltr,
              style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          ]),
          if (challenge.dateUtc.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              DateTime.tryParse(challenge.dateUtc) == null
                  ? challenge.dateUtc
                  : MaterialLocalizations.of(context).formatMediumDate(
                      DateTime.parse(challenge.dateUtc)),
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
          if (challenge.problems.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            ChallengeStationPath(arabic:ar,states:[
              for(var i=0;i<challenge.problems.length;i++)
                challenge.problems[i].isAnswered
                  ?(challenge.problems[i].isSolved?ChallengeStationState.correct:ChallengeStationState.review)
                  :i==challenge.problems.indexWhere((p)=>!p.isAnswered)?ChallengeStationState.current:ChallengeStationState.upcoming,
            ]),
          ],
          const SizedBox(height: AppSpacing.md),
          if(challenge.problems.isNotEmpty)JourneyMilestone(kind:JourneyMilestoneKind.challenge,arabic:ar,scope:'${challenge.dateUtc}:${challenge.stageId}:${challenge.problems.map((p)=>p.id).join(',')}',complete:challenge.total>0&&challenge.completed==challenge.total&&challenge.problems.length==challenge.total&&challenge.problems.every((p)=>p.isAnswered)),
          if (challenge.problems.isEmpty)
            Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(ar?'لا توجد مسائل جديدة لتحدي اليوم.':'No new challenge questions are available today.'),
              const SizedBox(height:AppSpacing.sm),
              SizedBox(width:double.infinity,child:FilledButton(
                style:FilledButton.styleFrom(minimumSize:const Size(0,48),shape:const RoundedRectangleBorder()),
                onPressed:()=>Navigator.pushNamed(context,AppRoutes.premiumReport),
                child:Text(ar?'تابع رحلتك':'Continue your journey'),
              )),
            ])
          else if (challenge.problems.every((problem) => problem.isAnswered))
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.emoji_events_outlined,
                  size: 34, color: AppColors.rewardGold),
                const SizedBox(height: AppSpacing.sm),
                Text(ar ? 'أكملت تحدي اليوم!' : 'Daily challenge complete!',
                  style: Theme.of(context).textTheme.titleMedium),
                Text(ar
                  ? '${challenge.correct} إجابة صحيحة · تابع التعلّم بطريقتك'
                  : '${challenge.correct} correct · Keep learning at your pace'),
                if(challenge.completed>challenge.correct)TextButton(onPressed:()=>Navigator.pushNamed(context,AppRoutes.errorNotebook),child:Text(ar?'راجع دفتر الأخطاء':'Review error notebook')),
                FilledButton(onPressed:()=>Navigator.pushNamed(context,AppRoutes.premiumReport),child:Text(ar?'تابع رحلتك':'Continue your journey')),
              ],
            )
          else
            Builder(builder: (context) {
              final waiting = challenge.problems.where((p) => !p.isAnswered).first;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                   FilledButton.icon(
                    key: const ValueKey('daily-challenge-primary'),
                    onPressed: onOpen==null?null:() => onOpen!(waiting.id),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFB91C1C),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0,48),
                      shape: const RoundedRectangleBorder(),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(challenge.completed > 0
                      ? (ar ? 'تابع التحدي' : 'Continue challenge')
                      : (ar ? 'ابدأ التحدي' : 'Start challenge')),
                  ),
                ],
              );
            }),
        ],
      ),
    );
  }
}

