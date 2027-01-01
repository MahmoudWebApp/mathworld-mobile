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
import '../../widgets/student_browse_navigation.dart';
import '../../utils/locale_text.dart';

/// Show navigation immediately; independent failures must not block the home page.
class HomeScreen extends ConsumerStatefulWidget {
  final VoidCallback onOpenStages;
  const HomeScreen({super.key,required this.onOpenStages});
  @override ConsumerState<HomeScreen> createState()=>_HomeScreenState();
}
class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _resuming=false;
  @override Widget build(BuildContext context){
    final lang=context.locale.languageCode;
    final user=ref.watch(authProvider.select((s)=>(name:s.user?.fullName??'',premium:s.user?.subscriptionType.toLowerCase()=='premium')));
    final customization=ref.watch(studentCustomizationProvider).valueOrNull;
    final displayName=customization?.displayName??user.name;
    final journeyState=ref.watch(learningJourneyProvider);
    final j=journeyState.valueOrNull;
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
    String tr(String a,String e,String n)=>pickLocaleText(lang,a,e,n);
    Future<void> resumeNextProblem() async {
      if(_resuming)return;
      setState(()=>_resuming=true);
      try{await Navigator.pushNamed(context,AppRoutes.premiumReport);}
      finally{if(mounted)setState(()=>_resuming=false);}
    }

    final sections=<Widget>[
      StudentGridHeader(title:tr('الرئيسية','Dashboard','Dashboard'),color:const Color(0xFF251747),accent:const Color(0xFFBC9AFF),icon:Icons.home_outlined),
      Row(children:[
        StudentAvatar(avatarKey:customization?.avatarKey),
        const SizedBox(width:12),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(mainAxisSize: MainAxisSize.min,children:[Flexible(child:Text(displayName.isEmpty?tr('أهلاً بك','Welcome','Welkom'):displayName,style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800),maxLines:2,overflow:TextOverflow.ellipsis)),if(user.premium)...[
              const SizedBox(width: 6),
              const PremiumCrown(),
            ]]),
          Text([if(j!=null)j.getName(lang),user.premium?'Premium':'Free'].join(' · '),style:Theme.of(context).textTheme.bodySmall?.copyWith(color:stageAccent,fontWeight:FontWeight.w700)),
        ])),
      ]),
      if(j!=null||dashboard!=null)
        AtlasLearningProgress(
          title: tr('تقدمك الدراسي','Your progress','Je voortgang'),
          pointsLabel: tr('النقاط','Points','Punten'),
          points: '${j?.displayedPoints??dashboard!.totalPoints}',
          solvedLabel: j==null?tr('المحلولة','Solved','Opgelost'):tr('حلول التدريب الحالي','Current practice','Huidige oefencyclus'),
          solved: j==null?'${dashboard!.solvedProblemsCount}':'${j.solvedProblems}/${j.totalProblems}',
          progressLabel: tr('الإنجاز','Progress','Voortgang'),
          progressValue: j==null?null:'${j.completionPercent}%',
          fraction: j==null?null:j.completionPercent/100,
          accent: stageAccent,
        )
      else MobilePanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('تقدمك الدراسي','Your progress','Je voortgang'),style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)),
        if(journeyState.isLoading||dashboardState.isLoading)
          Row(children:[const AppInlineLoader(size:18),const SizedBox(width:10),Expanded(child:Text(tr('جارٍ تحميل تقدمك…','Loading your progress…','Je voortgang laden…'),style:Theme.of(context).textTheme.bodySmall))])
        else
          TextButton.icon(onPressed:(){ref.invalidate(dashboardProvider);ref.invalidate(learningJourneyProvider);},icon:const Icon(Icons.refresh),label:Text(tr('تعذّر تحميل التقدم · إعادة المحاولة','Progress unavailable · Retry','Voortgang niet beschikbaar · Opnieuw proberen'))),
      ])),
      if(j==null&&journeyState.hasError&&dashboard!=null)
        TextButton(onPressed:()=>ref.invalidate(learningJourneyProvider),child:Text(tr('تحديث تقدم الصف','Refresh grade progress','Voortgang vernieuwen'))),
      MobilePanel(borderColor:primary,
        child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[
          Container(width:48,height:48,decoration:BoxDecoration(
            color:AppColors.brandPurple,borderRadius:BorderRadius.circular(14)),
            child:const Icon(Icons.menu_book_outlined,color:Colors.white,size:26)),
          const SizedBox(width:12),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(tr('تابع رحلتك','Continue your journey','Ga verder met je leertraject'),style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)),
            const SizedBox(height:4),
            Text(user.premium?tr('تابع من المسألة المتاحة التالية','Resume with your next available problem','Ga verder met de volgende beschikbare opgave'):tr('استكشف الفئات المتاحة لك','Explore your available topics','Verken je beschikbare onderwerpen'),
              style:Theme.of(context).textTheme.bodySmall),
          ])),
        ]),
        const SizedBox(height:12),
        FilledButton.icon(onPressed:_resuming?null:resumeNextProblem,style:FilledButton.styleFrom(backgroundColor:AppColors.brandPurple,foregroundColor:Colors.white,minimumSize:const Size(0,48),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),icon:_resuming?const SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Icon(Icons.menu_book_outlined,size:20),label:Text(tr('تابع رحلتك','Continue your journey','Ga verder met je leertraject'),style:const TextStyle(fontWeight:FontWeight.w800))),
      ])),
      Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        MobileSectionTitle(title:tr('أدوات التعلم','Learning tools','Leerhulpmiddelen')),
        const SizedBox(height:8),
        MobilePanel(padding:EdgeInsets.zero,child:Column(children:[
          MobileActionRow(icon:Icons.route_outlined,color:const Color(0xFF0F766E),title:tr('رحلتي التعليمية','My Learning Journey','Mijn leertraject'),subtitle:tr('تقدمك في الصف الحالي','Your current grade progress','Je voortgang in dit leerjaar'),onTap:()=>Navigator.pushNamed(context,AppRoutes.premiumReport)),
          const Divider(height:1,indent:12,endIndent:12),
          MobileActionRow(icon:Icons.auto_stories_outlined,color:const Color(0xFFC2410C),title:tr('دفتر الأخطاء','Error notebook','Foutennotitieboek'),onTap:()=>Navigator.pushNamed(context,AppRoutes.errorNotebook)),
          const Divider(height:1,indent:12,endIndent:12),
          MobileActionRow(icon:Icons.emoji_events_outlined,color:gold,showGoldBackground:true,title:tr('المتفوقون','Leaderboard','Ranglijst'),onTap:()=>Navigator.pushNamed(context,AppRoutes.leaderboard)),
          if(examsEnabled)...[const Divider(height:1,indent:12,endIndent:12),MobileActionRow(icon:Icons.school_outlined,color:AppColors.brandPurple,title:tr('الامتحانات المخصصة','Custom exams','Aangepaste toetsen'),subtitle:tr('اختبر نفسك واحصل على شهادة','Test yourself and earn a certificate','Test jezelf en verdien een certificaat'),onTap:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>const CustomExamsScreen())))],
          if(j?.learningSessionsEnabled==true)...[const Divider(height:1,indent:12,endIndent:12),MobileActionRow(icon:Icons.calculate_outlined,color:const Color(0xFF2563EB),title:tr('التدريب والتحديات','Practice & challenges','Oefenen en uitdagingen'),onTap:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>_TrainingScreen(journey:j!))))],
          if(j!=null&&!j.learningSessionsEnabled&&user.premium)...[const Divider(height:1,indent:12,endIndent:12),MobileActionRow(icon:Icons.emoji_events_outlined,color:const Color(0xFFB91C1C),title:tr('تحدي اليوم','Daily challenge','Dagelijkse uitdaging'),onTap:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>const DailyChallengeScreen())))],
        ])),
      ]),
      if(!user.premium)MobilePanel(padding:EdgeInsets.zero,child:MobileActionRow(icon:Icons.workspace_premium_rounded,color:gold,title:tr('مميزات Premium','Premium benefits','Premium-voordelen'),subtitle:tr('افتح جميع الفئات والتقارير والحلول','Unlock topics, reports and solutions','Ontgrendel onderwerpen, rapporten en oplossingen'),onTap:()=>Navigator.pushNamed(context,AppRoutes.premiumBenefits))),
      StudentBadgesCard(loadSummary:primaryReady),
      if(j?.certificatesEnabled==true||examsEnabled)CertificateHomeSummary(journey:j,examsEnabled:examsEnabled,loadSummary:primaryReady),
      Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        MobileSectionTitle(title:tr('آخر النشاطات','Recent activity','Recente activiteit'),actionLabel:tr('عرض الكل','View all','Alles bekijken'),onAction:()=>Navigator.pushNamed(context,AppRoutes.solved)),
        if(dashboardState.isLoading&&dashboard==null)const Padding(padding:EdgeInsets.symmetric(vertical:12),child:Center(child:AppInlineLoader(size:18)))
        else if(dashboard==null)TextButton(onPressed:()=>ref.invalidate(dashboardProvider),child:Text(tr('إعادة تحميل النشاطات','Reload activity','Activiteit opnieuw laden')))
        else if(dashboard.recentActivities.isEmpty)Text('no_activity_yet'.tr())
        else MobilePanel(padding:EdgeInsets.zero,child:Column(children:[
          for(final activity in dashboard.recentActivities.take(3))ListTile(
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
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(pickLocaleText(context.locale.languageCode,'التدريب والتحديات','Practice & challenges','Oefenen en uitdagingen'))),body:SafeArea(child:ListView(padding:const EdgeInsets.all(16),children:[LearningSessionCards(journey:journey)])));
}
class DailyChallengeScreen extends ConsumerStatefulWidget {
  const DailyChallengeScreen({super.key});
  @override ConsumerState<DailyChallengeScreen> createState()=>_DailyChallengeScreenState();
}
class _DailyChallengeScreenState extends ConsumerState<DailyChallengeScreen> {
  bool _opening=false;
  Future<void> _open(DailyChallenge original,int requestedId) async {
    if(_opening||!mounted)return;
    if (original.dateUtc != DateTime.now().toUtc().toIso8601String().substring(0, 10)) {
      ref.invalidate(dailyChallengeProvider);
      return;
    }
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
        if(!mounted||ref.read(studentReadScopeProvider)!=owner)break;
        if (submitted != true) {
          // Returning without continuing must preserve answers confirmed by the server.
          ref.invalidate(dailyChallengeProvider);
          break;
        }
        final latest=await ref.refresh(dailyChallengeProvider.future);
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
    final lang=context.locale.languageCode;
    final ar=lang=='ar';
    return Scaffold(appBar:AppBar(),bottomNavigationBar:const StudentBrowseNavigation(parentIndex:0),body:SafeArea(top:false,child:Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(AppSpacing.lg,0,AppSpacing.lg,AppSpacing.md),child:JourneyMissionBanner(title:pickLocaleText(lang,'تحدي اليوم','Daily challenge','Dagelijkse uitdaging'),subtitle:pickLocaleText(lang,'مغامرة جديدة كل يوم','A new adventure every day','Elke dag een nieuw avontuur'),challenge:true)),
      Expanded(child:state.when(
      skipLoadingOnRefresh:false,
      loading:()=>Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
        const CircularProgressIndicator(),
        const SizedBox(height:12),
        Text(pickLocaleText(lang,'جارٍ تحميل تحدي اليوم…','Loading today’s challenge…','Uitdaging van vandaag laden…')),
      ])),
      error:(e,_)=>AppErrorView(message:localizedErrorMessage(e),onRetry:()=>ref.invalidate(dailyChallengeProvider)),
      data:(challenge)=>challenge==null?Center(child:Text(pickLocaleText(lang,'لا يوجد تحدٍ الآن','No challenge yet','Nog geen uitdaging'))):ListView(padding:AppSpacing.studentPage,children:[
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
    final lang = ar ? 'ar' : (Localizations.maybeLocaleOf(context)?.languageCode == 'nl' ? 'nl' : 'en');
    final color = Theme.of(context).brightness == Brightness.dark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
    final stations = challenge.stations;
    return MobilePanel(borderColor:color.withValues(alpha:.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if(challenge.problems.isNotEmpty)Row(children: [
            Expanded(child: Text(
              pickLocaleText(lang, 'تقدمك اليوم', 'Today’s progress', 'Jouw voortgang vandaag'),
              style: Theme.of(context).textTheme.titleMedium,
            )),
            DecoratedBox(decoration:BoxDecoration(color:color.withValues(alpha:.09),borderRadius:BorderRadius.circular(20)),child:Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:6),child:Text('${challenge.completed} / ${challenge.total}',textDirection:ui.TextDirection.ltr,
              style: TextStyle(color: color, fontWeight: FontWeight.bold)))),
          ]),
          if(challenge.problems.isNotEmpty)...[
            const SizedBox(height:8),
            Text(challenge.completed==challenge.total?pickLocaleText(lang,'أحسنت!','Well done!','Goed gedaan!'):challenge.completed==0?pickLocaleText(lang,'جاهز للمغامرة؟','Ready for an adventure?','Klaar voor een avontuur?'):pickLocaleText(lang,'خطوة أقرب إلى الهدف!','One step closer!','Een stap dichterbij!'),style:Theme.of(context).textTheme.bodySmall),
            const SizedBox(height:10),
            ClipRRect(borderRadius:BorderRadius.circular(10),child:LinearProgressIndicator(value:challenge.total>0?(challenge.completed/challenge.total).clamp(0.0,1.0).toDouble():0,minHeight:6,color:color,backgroundColor:color.withValues(alpha:.12),semanticsLabel:pickLocaleText(lang,'تقدمك اليوم','Today’s progress','Jouw voortgang vandaag'))),
          ],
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
            ChallengeStationPath(arabic:ar,
              onCurrent: onOpen == null || challenge.completed >= stations.length
                  ? null : () => onOpen!(stations[challenge.completed].id),
              states:[
                for (var i = 0; i < stations.length; i++)
                  stations[i].isAnswered
                      ? (stations[i].isSolved ? ChallengeStationState.correct : ChallengeStationState.review)
                      : i == challenge.completed ? ChallengeStationState.current : ChallengeStationState.upcoming,
              ]),
          ],
          const SizedBox(height: AppSpacing.md),
          if(challenge.problems.isNotEmpty)JourneyMilestone(kind:JourneyMilestoneKind.challenge,arabic:ar,scope:'${challenge.dateUtc}:${challenge.stageId}:${challenge.problems.map((p)=>p.id).join(',')}',complete:challenge.total>0&&challenge.completed==challenge.total&&challenge.problems.length==challenge.total&&challenge.problems.every((p)=>p.isAnswered)),
          if (challenge.problems.isEmpty)
            Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(pickLocaleText(lang,'لا توجد مسائل جديدة لتحدي اليوم.','No new challenge questions are available today.','Er zijn vandaag geen nieuwe uitdagingsvragen beschikbaar.')),
              const SizedBox(height:AppSpacing.sm),
              SizedBox(width:double.infinity,child:FilledButton(
                style:FilledButton.styleFrom(minimumSize:const Size(0,48),shape:const RoundedRectangleBorder()),
                onPressed:()=>Navigator.pushNamed(context,AppRoutes.premiumReport),
                child:Text(pickLocaleText(lang,'تابع رحلتك','Continue your journey','Ga verder met je leerpad')),
              )),
            ])
          else if (challenge.problems.every((problem) => problem.isAnswered))
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.emoji_events_outlined,
                  size: 34, color: AppColors.rewardGold),
                const SizedBox(height: AppSpacing.sm),
                Text(pickLocaleText(lang, 'أكملت تحدي اليوم!', 'Daily challenge complete!', 'Dagelijkse uitdaging voltooid!'),
                  style: Theme.of(context).textTheme.titleMedium),
                Text(pickLocaleText(lang,
                  '${challenge.correct} صحيحة · ${challenge.completed - challenge.correct} تحتاج مراجعة',
                  '${challenge.correct} correct · ${challenge.completed - challenge.correct} to review',
                  '${challenge.correct} goed · ${challenge.completed - challenge.correct} om te herhalen')),
                if(challenge.completed>challenge.correct)TextButton(onPressed:()=>Navigator.pushNamed(context,AppRoutes.errorNotebook),child:Text(pickLocaleText(lang,'راجع دفتر الأخطاء','Review error notebook','Bekijk foutenschrift'))),
                FilledButton(onPressed:()=>Navigator.pushNamed(context,AppRoutes.premiumReport),child:Text(pickLocaleText(lang,'تابع رحلتك','Continue your journey','Ga verder met je leerpad'))),
              ],
            )
          else
            Builder(builder: (context) {
              final waiting = challenge.problems.where((p) => !p.isAnswered).first;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                   FilledButton.icon(
                    key: const ValueKey('daily-challenge-primary'),
                    onPressed: onOpen==null?null:() => onOpen!(waiting.id),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFB91C1C),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0,48),
                      shape: RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)),
                      padding:const EdgeInsets.symmetric(horizontal:24,vertical:10),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(challenge.completed > 0
                      ? pickLocaleText(lang, 'تابع التحدي', 'Continue challenge', 'Ga verder met uitdaging')
                      : pickLocaleText(lang, 'ابدأ التحدي', 'Start challenge', 'Start uitdaging')),
                  ),
                ],
              );
            }),
        ],
      ),
    );
  }
}

