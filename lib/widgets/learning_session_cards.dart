import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../config/design_tokens.dart';
import 'mobile_section.dart';
import '../utils/layout_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/learning_journey.dart';
import '../providers/auth_provider.dart';
import '../providers/repositories_provider.dart';
import '../providers/stage_category_access_provider.dart';
import '../providers/learning_journey_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/leaderboard_provider.dart';
import '../screens/home/learning_session_screen.dart';
import '../services/learning_session_api.dart';
import '../utils/locale_text.dart';

typedef SessionCardKey=({int userId,int stageId,int? trackId});
final _dailySessionProvider=FutureProvider.autoDispose.family<Map<String,dynamic>?,SessionCardKey>((ref,key){
  return LearningSessionApi(ref.watch(apiClientProvider)).current(SessionScope(kind:'daily',stageId:key.stageId,trackId:key.trackId));
});
final _sessionAchievementsProvider=FutureProvider.autoDispose.family<Map<String,dynamic>,int>((ref,id){
  return LearningSessionApi(ref.watch(apiClientProvider)).achievements();
});
class LearningSessionCards extends ConsumerWidget{
  final LearningJourney journey;
  const LearningSessionCards({super.key,required this.journey});
  @override Widget build(BuildContext context,WidgetRef ref){
    final user=ref.watch(authProvider.select((s)=>s.user));
    if(!journey.learningSessionsEnabled||user?.role!='Student'||user?.currentStageId!=journey.stageId||user==null)return const SizedBox.shrink();
    final lang=context.locale.languageCode;
    final premium=ref.watch(studentPremiumProvider).valueOrNull==true;
    final key=(userId:user.id,stageId:journey.stageId,trackId:journey.trackId);
    final daily=premium?ref.watch(_dailySessionProvider(key)):null;
    final achievements=ref.watch(_sessionAchievementsProvider(user.id));
    Future<void> open(String kind) async {
      int? category;
      if(kind=='practice'){
        final available=journey.categories.where((c)=>c.accessVerified&&!c.isLocked&&c.totalProblems>=5).toList();
        final choice=await showDialog<int>(context:context,builder:(dialog)=>SimpleDialog(
          title:Text(pickLocaleText(lang,'نطاق التدريب','Practice scope','Oefenbereik')),
          children:[
            SimpleDialogOption(onPressed:()=>Navigator.pop(dialog,0),child:Text(pickLocaleText(lang,'كل الفئات المتاحة','All available topics','Alle beschikbare onderwerpen'))),
            for(final item in available)SimpleDialogOption(onPressed:()=>Navigator.pop(dialog,item.categoryId),child:Text(item.getName(lang))),
          ]));
        if(choice==null||!context.mounted)return;
        category=choice==0?null:choice;
      }
      if(!context.mounted)return;
      await Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>LearningSessionScreen(scope:SessionScope(kind:kind,stageId:journey.stageId,trackId:journey.trackId,categoryId:category))));
      if(!context.mounted)return;
      ref.invalidate(_dailySessionProvider(key));ref.invalidate(_sessionAchievementsProvider(user.id));
      ref.invalidate(learningJourneyProvider);ref.invalidate(dashboardProvider);ref.invalidate(leaderboardProvider);
    }
    final complete=daily?.valueOrNull?['IsComplete']==true;
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Card(child:ListTile(leading:const Icon(Icons.school_outlined),title:Text(pickLocaleText(lang,'جلسة تدريب','Practice session','Oefensessie')),subtitle:Text(pickLocaleText(lang,'من 5 إلى 10 مسائل','5 to 10 questions','5 tot 10 opgaven')),onTap:()=>open('practice'),trailing:LayoutUtils.forwardIcon(context))),
      if(premium&&!complete)Card(child:ListTile(leading:const Icon(Icons.emoji_events_outlined,color:AppColors.rewardGold),title:Text(pickLocaleText(lang,'تحدي اليوم','Daily challenge','Dagelijkse uitdaging')),subtitle:Text(daily?.isLoading==true?pickLocaleText(lang,'جارٍ التحقق…','Checking…','Controleren…'):daily?.hasError==true?pickLocaleText(lang,'تعذّر تحميل التحدي','Challenge unavailable','Uitdaging niet beschikbaar'):daily?.valueOrNull!=null?'${daily!.valueOrNull!['Completed']} / 5':pickLocaleText(lang,'5 مسائل','5 questions','5 opgaven')),onTap:()=>open('daily'),trailing:const Icon(Icons.chevron_right))),
      const SizedBox(height:12),
      MobilePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(pickLocaleText(lang,'إنجازات التدريب والتحديات','Practice and challenge achievements','Oefen- en uitdagingsprestaties'),style:Theme.of(context).textTheme.titleMedium),
        achievements.when(loading:()=>const LinearProgressIndicator(),error:(_,__)=>TextButton(onPressed:()=>ref.invalidate(_sessionAchievementsProvider(user.id)),child:Text(pickLocaleText(lang,'إعادة المحاولة','Retry','Opnieuw proberen'))),data:(data)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${pickLocaleText(lang,'جلسات مكتملة','Completed sessions','Voltooide sessies')}: ${sessionInt(data['CompletedPracticeSessions'])} · ${pickLocaleText(lang,'تحديات','Challenges','Uitdagingen')}: ${sessionInt(data['CompletedDailyChallenges'])}'),
          Wrap(spacing:8,runSpacing:8,children:[for(final badge in sessionRows(data['Badges']))Chip(avatar:const Icon(Icons.military_tech,color:Color(0xFFF59E0B)),label:Text(pickLocalizedField(lang,ar:sessionText(badge,'TitleAr'),en:sessionText(badge,'TitleEn'),nl:sessionText(badge,'TitleNl'))))]),
        ])),
      ])),
      const SizedBox(height:16),
    ]);
  }
}
