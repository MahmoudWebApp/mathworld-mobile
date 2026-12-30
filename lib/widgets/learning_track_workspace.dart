import 'dart:async';
import 'app_states.dart';
import 'locked_category_overlay.dart';
import 'mobile_section.dart';
import 'student_grid_header.dart';
import 'atlas_topic_card.dart';
import 'topic_geometry_glyph.dart';
import '../config/atlas_geometry_tokens.dart';
import '../utils/student_presentation.dart';
import '../utils/category_grid_layout.dart';
import '../utils/locale_text.dart';
import 'problem_card.dart';
import '../models/problem.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../config/design_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'mathworld_feedback.dart';
import 'math_background.dart';
import 'mathworld_pagination.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_routes.dart';
import 'student_browse_navigation.dart';
import '../core/network/api_envelope.dart';
import '../core/utils/error_message.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/learning_journey_provider.dart';
import '../providers/daily_challenge_provider.dart';
import '../providers/premium_analytics_provider.dart';
import '../providers/premium_reports_provider.dart';
import '../providers/learning_tracks_provider.dart';
import '../providers/repositories_provider.dart';
import '../providers/user_lists_provider.dart';
import '../providers/learning_provider.dart';
import '../providers/problems_provider.dart';
import '../providers/problem_details_provider.dart';
import '../providers/student_badges_provider.dart';
import '../providers/leaderboard_provider.dart';

// A display-only decision; server-provided IsLocked still controls access.
@visibleForTesting
bool showTrackFreeLabels(String? subscription,List<Map<String,dynamic>> categories,Map<int,Map<String,dynamic>> stats) =>
    subscription?.toLowerCase() == 'free' &&
    categories.any((c)=>c['IsFree']!=true && stats[trackNumber(c['Id'])]?['IsLocked']==true) &&
    !categories.any((c)=>c['IsFree']!=true && stats[trackNumber(c['Id'])]?['IsLocked']==false);

/// Fail closed for direct journey entry as well as the category explorer.
@visibleForTesting
bool canOpenTrackStation(Map<String,dynamic>? detail,Map<String,dynamic>? progress,int trackId,int categoryId,int? stageId){
  if(detail==null||progress==null||stageId==null||stageId<=0||trackId<=0||categoryId<=0)return false;
  final track=detail['Track'];
  if(track is! Map||trackNumber(track['Id'])!=trackId||trackNumber(track['StageId'])!=stageId||
      trackNumber(progress['TrackId'])!=trackId||trackNumber(progress['StageId'])!=stageId)return false;
  return trackRows(detail['Categories']).any((c)=>trackNumber(c['Id'])==categoryId&&trackNumber(c['ProblemsCount'])>0)&&
    trackRows(progress['Categories']).any((c)=>trackNumber(c['CategoryId'])==categoryId&&c['IsLocked']==false);
}

/// Require confirmed completion of every accessible topic in the selected scope.
@visibleForTesting
bool canRestartTrackPractice(Map<String,dynamic>? detail,Map<String,dynamic>? progress,int trackId,{int? categoryId}){
  if(detail==null||progress==null||progress['TrackPracticeIsolationEnabled']!=true||progress['TrackId']!=trackId)return false;
  final categories=trackRows(detail['Categories']);
  final stats={for(final c in trackRows(progress['Categories']))trackNumber(c['CategoryId']):c};
  bool complete(Map<String,dynamic> c){
    final count=c['ProblemsCount'];
    final s=stats[trackNumber(c['Id'])];
    return count is int&&count>0&&s?['IsLocked']==false&&s?['Solved']==count;
  }
  if(categoryId!=null)return categories.any((c)=>c['Id']==categoryId&&complete(c));
  final total=progress['ProblemsCount'];
  return total is int&&total>0&&progress['Solved']==total&&categories.isNotEmpty&&categories.every(complete);
}

class LearningTrackWorkspace extends ConsumerStatefulWidget {
  final int stageId;
  final TrackCatalog catalog;
  final bool selectionOnly;
  const LearningTrackWorkspace({super.key,required this.stageId,required this.catalog,this.selectionOnly=false});
  @override
  ConsumerState<LearningTrackWorkspace> createState()=>_LearningTrackWorkspaceState();
}
class _LearningTrackWorkspaceState extends ConsumerState<LearningTrackWorkspace> {
  bool _busy=false;
  String? _error;
  Future<void> _choose(int id) async {
    if(_busy)return;
    final session=ref.read(authProvider);
    final actor=session.user?.id;
    if(!session.isAuthenticated||actor==null||session.user?.role.toLowerCase()!='student')return;
    bool sameAccount(){
      final current=ref.read(authProvider);
      return current.isAuthenticated&&current.user?.id==actor;
    }
    setState((){_busy=true;_error=null;});
    try{
      await savePublishedTrackSelection(ref.read(apiClientProvider),
        catalog:widget.catalog,stageId:widget.stageId,trackId:id);
      if(!mounted||!sameAccount())return;
      await ref.read(authProvider.notifier).refreshProfile();
      if(!mounted||!sameAccount())return;
      if(ref.read(authProvider).user?.currentStageId!=widget.stageId){
        // The server may have accepted the selection; do not navigate using
        // stale profile scope. A subsequent refresh/retry can reconcile it.
        throw StateError('Selected stage has not been confirmed in the profile');
      }
      ref.invalidate(trackSelectionProvider);
      ref.invalidate(trackPracticeProvider);
      ref.invalidate(trackProgressProvider);
      ref.invalidate(solvedProvider);
      ref.invalidate(favoritesProvider);
      ref.invalidate(errorNotebookProvider);
      ref.invalidate(problemDetailsProvider);
      ref.invalidate(problemsProvider);
      ref.invalidate(leaderboardProvider);
      ref.invalidate(studentBadgesProvider);
      ref.invalidate(dashboardProvider);
      ref.invalidate(learningJourneyProvider);
      ref.invalidate(dailyChallengeProvider);
      ref.invalidate(currentGradeReportProvider);
      ref.invalidate(premiumAnalyticsProvider);
      ref.invalidate(filteredPremiumAnalyticsProvider);
      ref.invalidate(premiumProgressReportProvider);
      Navigator.pushNamedAndRemoveUntil(context,AppRoutes.home,(_)=>false);
    }catch(error){
      if(mounted)setState(()=>_error=localizedErrorMessage(error));
    }finally{
      if(mounted)setState(()=>_busy=false);
    }
  }
  @override
  Widget build(BuildContext context){
    final lang=Localizations.localeOf(context).languageCode;
    final ar=lang=='ar';
    final selection=ref.watch(trackSelectionProvider);
    final selectionHeader=StudentGridHeader(title:pickLocaleText(lang,'اختر الصف أو المستوى','Choose grade or level','Kies leerjaar of niveau'),color:const Color(0xFF302060),accent:const Color(0xFFC4B5FD),icon:Icons.school_outlined);
    Widget selectionPending(Widget body)=>Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(16,0,16,12),child:widget.selectionOnly?selectionHeader:StudentGridHeader(title:pickLocaleText(lang,'الفئات','Topics','Onderwerpen'),color:const Color(0xFF302060),accent:const Color(0xFFC4B5FD),icon:Icons.school_outlined)),
      Expanded(child:body),
    ]);
    if(selection.isLoading&&!selection.hasValue)return selectionPending(const AppContentSkeleton(cards:true));
    if(selection.hasError&&!selection.hasValue)return selectionPending(AppErrorView(message:localizedErrorMessage(selection.error!),onRetry:()=>ref.invalidate(trackSelectionProvider)));
    final current=selection.valueOrNull;
    final id=trackNumber(current?['TrackId']);
    final selected=trackNumber(current?['StageId'])==widget.stageId && widget.catalog.items.any((t)=>trackNumber(t['Id'])==id);
    if(selected&&!widget.selectionOnly)return _TrackContent(key:ValueKey(id),id:id,title:trackText(widget.catalog.items.firstWhere((t)=>trackNumber(t['Id'])==id),'Name',ar,languageCode:lang));
    return PopScope(canPop:!_busy,child:ListView(padding:const EdgeInsets.all(16),children:[
      selectionHeader,
      const SizedBox(height:12),
      for(final track in widget.catalog.items) Card(color: Theme.of(context).brightness == Brightness.dark ? AppColors.darkSurface : AppColors.lightSurface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: AppColors.stageForOrder(widget.stageId).withValues(alpha: .4))), child:ListTile(
        title:Text(trackText(track,'Name',ar,languageCode:lang)),
        subtitle:Text('${trackNumber(track['ProblemsCount'])} ${pickLocaleText(lang,'مسألة','problems','opgaven')}${track['FreeProblemsCount']!=null&&trackNumber(track['FreeProblemsCount'])==0?'\n${pickLocaleText(lang,'التدريب لمشتركي Premium','Premium practice only','Alleen voor Premium-leden')}':''}'),
        trailing:selected&&trackNumber(track['Id'])==id?const Icon(Icons.check_circle_outline):null,
        enabled:!_busy,onTap:()=>_choose(trackNumber(track['Id'])),
      )),
      if(_busy)const LinearProgressIndicator(),
      if(_error!=null)Text(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
      if(widget.selectionOnly)TextButton(onPressed:_busy?null:()=>Navigator.pop(context),child:Text(pickLocaleText(lang,'إلغاء','Cancel','Annuleren'))),
    ]));
  }
}

class _TrackContent extends ConsumerStatefulWidget{
  final int id;final String title;
  const _TrackContent({super.key,required this.id,required this.title});
  @override
  ConsumerState<_TrackContent> createState()=>_TrackContentState();
}
class _TrackContentState extends ConsumerState<_TrackContent>{
  int get id=>widget.id;
  bool _resetting=false;
  Future<void> _reset(int stageId,String name,{int? categoryId}) async{
    if(_resetting)return;
    final actor=ref.read(authProvider).user?.id;
    if(actor==null)return;
    final lang=context.locale.languageCode;
    setState(()=>_resetting=true);
    try{
      final accepted=await showMathWorldConfirmation(context,
        title:pickLocaleText(lang,'تأكيد إعادة التدريب','Confirm practice restart','Opnieuw oefenen bevestigen'),
        message:'$name\n\n'+pickLocaleText(lang,'يعود تقدم التدريب ودفتر الأخطاء في هذا النطاق فقط إلى البداية. النقاط الدائمة والمفضلة والشهادات وتقدم الصفوف الأخرى محفوظة.','Only practice progress and review errors in this scope reset. Lifetime points, favorites, certificates and other tracks remain.','Alleen oefenvoortgang en herhaalfouten binnen dit onderdeel worden gereset. Totale punten, favorieten, certificaten en andere leerlijnen blijven behouden.'),
        cancel:pickLocaleText(lang,'إلغاء','Cancel','Annuleren'),confirm:pickLocaleText(lang,'تأكيد','Confirm','Bevestigen'));
      if(accepted!=true||!mounted||ref.read(authProvider).user?.id!=actor)return;
      final selected=ref.read(trackSelectionProvider);
      final selection=selected.valueOrNull;
      if(selected.isLoading||selected.hasError||selection?['StageId']!=stageId||selection?['TrackId']!=id)throw StateError('Practice scope changed');
      final latestDetail=ref.read(trackDetailsProvider(id));
      final latestProgress=ref.read(trackProgressProvider(id));
      if(latestDetail.isLoading||latestDetail.hasError||latestProgress.isLoading||latestProgress.hasError||
          !canRestartTrackPractice(latestDetail.valueOrNull,latestProgress.valueOrNull,id,categoryId:categoryId)){
        throw StateError('Practice scope no longer complete');
      }
      final response=await ref.read(apiClientProvider).post('/users/practice/reset',data:{'StageId':stageId,'TrackId':id,if(categoryId!=null)'CategoryId':categoryId});
      final result=ApiEnvelope.map(response.data);
      if(result['PracticeCycleReset']!=true||result['StageId']!=stageId||result['TrackId']!=id||result['CategoryId']!=categoryId||
        ['ResetProblems','ResetSolved','PreservedFavorites'].any((key)=>result[key] is! int||(result[key] as int)<0)){
        throw StateError('Practice reset scope not confirmed');
      }
      if(!mounted||ref.read(authProvider).user?.id!=actor)return;
      ref.invalidate(trackProgressProvider(id));ref.invalidate(trackPracticeProvider);
      ref.invalidate(learningJourneyProvider);ref.invalidate(dashboardProvider);
      ref.invalidate(solvedProvider);ref.invalidate(errorNotebookProvider);ref.invalidate(favoritesProvider);
      ref.invalidate(problemsProvider);ref.invalidate(dailyChallengeProvider);ref.invalidate(studentBadgesProvider);
      ref.invalidate(currentGradeReportProvider);
      ref.invalidate(premiumAnalyticsProvider);ref.invalidate(filteredPremiumAnalyticsProvider);ref.invalidate(leaderboardProvider);
      showMathWorldNotice(context,pickLocaleText(lang,'بدأ تدريب جديد ضمن النطاق المحدد.','A new practice cycle has started in the selected scope.','Er is een nieuwe oefenronde gestart binnen het gekozen onderdeel.'),kind:MathWorldNoticeKind.success);
    }catch(error){
      if(mounted&&ref.read(authProvider).user?.id==actor)showMathWorldNotice(context,localizedErrorMessage(error),kind:MathWorldNoticeKind.error);
    }finally{if(mounted)setState(()=>_resetting=false);}
  }
  @override
  Widget build(BuildContext context){
    final lang=context.locale.languageCode;
    final ar=lang=='ar';
    final detail=ref.watch(trackDetailsProvider(id));final progress=ref.watch(trackProgressProvider(id));
    void reload(){ref.invalidate(trackDetailsProvider(id));ref.invalidate(trackProgressProvider(id));}
    final header=StudentGridHeader(title:pickLocaleText(lang,'الفئات','Topics','Onderwerpen'),subtitle:widget.title,color:const Color(0xFF302060),accent:const Color(0xFFC4B5FD),icon:Icons.school_outlined);
    Widget pending(Widget body)=>Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(16,0,16,8),child:header),
      Expanded(child:body),
    ]);
    if(detail.hasError&&!detail.hasValue)return pending(AppErrorView(message:localizedErrorMessage(detail.error!),onRetry:reload));
    final d=detail.valueOrNull;
    if(d==null)return pending(const AppContentSkeleton(cards:true));
    final p=progress.valueOrNull;
    final rawTrack=d['Track'];
    if(rawTrack is! Map)return pending(AppErrorView(onRetry:reload,message:pickLocaleText(lang,'تعذّر قراءة بيانات الصف أو المستوى','Could not read grade or level data','Kan gegevens van leerjaar of niveau niet lezen')));
    final track=Map<String,dynamic>.from(rawTrack);
    final presentation=studentPresentation(track);
    final stats={for(final c in trackRows(p?['Categories']))trackNumber(c['CategoryId']):c};
    final percent=double.tryParse(p?['CompletionPercent']?.toString()??'')??0;
    final accent=AppColors.stageForOrder(trackNumber(track['StageId']));
    final categories=trackRows(d['Categories']);
    // Reuse existing account and live category access data; no extra API request.
    final subscription = ref.watch(authProvider.select((s)=>s.user?.subscriptionType.toLowerCase()));
    final showFreeLabels = showTrackFreeLabels(subscription,categories,stats);
    // Keep catalog order within each group; live entitlement is authoritative.
    bool? lockedFor(Map<String,dynamic> c) {
      final value=stats[trackNumber(c['Id'])]?['IsLocked'];
      return value is bool ? value : null;
    }
    final ordered=[
      ...categories.where((c)=>lockedFor(c)==false),
      ...categories.where((c)=>lockedFor(c)==null),
      ...categories.where((c)=>lockedFor(c)==true),
    ];
    void skills(Map<String,dynamic> c){
      final rows=trackRows(d['Skills']).where((s)=>s['CategoryId']==c['Id']).toList();
      showModalBottomSheet<void>(context:context,showDragHandle:true,isScrollControlled:true,builder:(ctx)=>SafeArea(child:FractionallySizedBox(heightFactor:.62,child:Column(children:[
        Padding(padding:const EdgeInsets.all(16),child:Text(trackText(c,'Name',ar,languageCode:lang),style:Theme.of(ctx).textTheme.titleLarge)),
        Expanded(child:rows.isEmpty?Center(child:Text(pickLocaleText(lang,'لا توجد مهارات منشورة','No published skills','Geen gepubliceerde vaardigheden'))):ListView.separated(itemCount:rows.length,separatorBuilder:(_,__)=>const Divider(height:1),itemBuilder:(_,i)=>ListTile(title:Text(trackText(rows[i],'Name',ar,languageCode:lang)),subtitle:Text(trackText(rows[i],'Description',ar,languageCode:lang))))),
      ]))));
    }
    Future<void> open(Map<String,dynamic> c)async{
      final locked=stats[trackNumber(c['Id'])]?['IsLocked'];
      if(locked==true){Navigator.pushNamed(context,AppRoutes.premiumBenefits);return;}
      if(locked!=false){if(!progress.isLoading)ref.invalidate(trackProgressProvider(id));return;}
      await Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>TrackPracticeScreen(id:id,categoryId:trackNumber(c['Id']),name:trackText(c,'Name',ar,languageCode:lang))));
      // The practice screen invalidates progress only after a submitted answer.
    }
    return RefreshIndicator(onRefresh:()async{reload();try{await Future.wait([ref.read(trackDetailsProvider(id).future),ref.read(trackProgressProvider(id).future)]);}catch(_){}},child:CustomScrollView(
      physics:const AlwaysScrollableScrollPhysics(),slivers:[
        SliverPadding(padding:AppSpacing.studentPage,sliver:SliverToBoxAdapter(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          header,
          const SizedBox(height:8),
          if(p==null)
            if(progress.hasError)TextButton.icon(onPressed:()=>ref.invalidate(trackProgressProvider(id)),icon:const Icon(Icons.refresh),label:Text(pickLocaleText(lang,'تعذّر تحميل التقدم والصلاحيات','Progress and access unavailable','Voortgang en toegang niet beschikbaar')))
            else const AppLoadingView(mode:AppLoadingMode.section)
          else MobilePanel(borderColor:accent,child:Column(children:[
            Row(children:[Expanded(child:Text(pickLocaleText(lang,'التقدم','Progress','Voortgang'))),Text('${trackNumber(p['Solved'])}/${trackNumber(p['ProblemsCount'])} · ${percent.toStringAsFixed(1)}%',style:TextStyle(color:accent,fontWeight:FontWeight.w700))]),
            const SizedBox(height:8),LearningProgressBar(value:percent/100,height:6),
          ])),
          if(!detail.isLoading&&!detail.hasError&&!progress.isLoading&&!progress.hasError&&canRestartTrackPractice(d,p,id))
            Align(alignment:AlignmentDirectional.centerEnd,child:TextButton.icon(onPressed:_resetting?null:()=>_reset(trackNumber(p?['StageId']),trackText(track,'Name',ar,languageCode:lang)),icon:const Icon(Icons.restart_alt),label:Text(pickLocaleText(lang,'إعادة تدريب الصف','Restart grade practice','Leerjaar opnieuw oefenen')))),
          const SizedBox(height:4),
        ]))),
        if(ordered.isEmpty)SliverToBoxAdapter(child:AppEmptyView(icon:Icons.category_outlined,title:pickLocaleText(lang,'لا توجد فئات منشورة','No published categories','Geen gepubliceerde onderwerpen'),action:TextButton(onPressed:reload,child:Text(pickLocaleText(lang,'تحديث','Refresh','Vernieuwen')))))
        else SliverPadding(padding:const EdgeInsets.symmetric(horizontal:16),sliver:SliverLayoutBuilder(builder:(context,constraints){
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final width = constraints.crossAxisExtent;
          final columns = StageCategoryGridLayout.columns(width + 32, textScale: scale);
          Widget topic(int i) {
            final c = ordered[i], s = stats[trackNumber(ordered[i]['Id'])];
            final locked = s?['IsLocked'];
            final count = trackNumber(c['ProblemsCount']);
            final solved = trackNumber(s?['Solved']);
            return LockedCategoryCard(
              locked: locked == true, accent: accent, arabic: ar,
              name: trackText(c,'Name',ar,languageCode:lang), onUpgrade: () => open(c),
              child: AtlasTopicCard(
                artwork: _TrackTopicIcon(categoryId:trackNumber(c['Id']),value:c['Icon']?.toString()??'',accent:accent),
                accent: accent, title: trackText(c,'Name',ar,languageCode:lang), count: '$count ${pickLocaleText(lang,'مسألة','problems','opgaven')}',
                locked: locked == true,
                status: showFreeLabels && locked == false && c['IsFree'] == true ? pickLocaleText(lang,'مجاني','Free','Gratis') : null,
                progressLabel: s == null ? null : '$solved/$count',
                progress: s == null ? null : count > 0 ? solved/count : 0.0,
                presentation:presentation,
                openLabel: switch(presentation){
                  StudentPresentation.early=>pickLocaleText(lang,'تدرّب','Practise','Oefenen'),
                  StudentPresentation.discovery=>pickLocaleText(lang,'استكشف الفئة','Explore topic','Ontdek onderwerp'),
                  StudentPresentation.independent=>pickLocaleText(lang,'ابدأ التدريب','Start practice','Start oefenen'),
                  _=>pickLocaleText(lang,'عرض المسائل','View questions','Bekijk opgaven'),
                },
                skillsLabel: pickLocaleText(lang,'عرض المهارات','View skills','Bekijk vaardigheden'),
                restartLabel: pickLocaleText(lang,'إعادة تدريب الفئة','Restart topic','Onderwerp opnieuw starten'),
                onOpen: locked == false ? () => open(c) : null,
                onSkills: () => skills(c),
                onRestart: !detail.isLoading&&!detail.hasError&&!progress.isLoading&&!progress.hasError&&canRestartTrackPractice(d,p,id,categoryId:trackNumber(c['Id']))&&!_resetting
                  ? () => _reset(trackNumber(p?['StageId']),trackText(c,'Name',ar,languageCode:lang),categoryId:trackNumber(c['Id'])) : null,
              ),
            );
          }
          return SliverList(delegate: SliverChildBuilderDelegate((context, row) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (var col = 0; col < columns; col++) ...[
                  if (col > 0) const SizedBox(width: 12),
                  Expanded(child: row * columns + col < ordered.length
                    ? topic(row * columns + col) : const SizedBox.shrink()),
                ],
              ]),
            );
          }, childCount: (ordered.length + columns - 1) ~/ columns));
        })),
      ],
    ));
  }
}
class _TrackTopicIcon extends StatelessWidget {
  const _TrackTopicIcon({required this.categoryId,required this.value,required this.accent});
  final int categoryId;
  final String value;
  final Color accent;
  @override
  Widget build(BuildContext context){
    final paths=topicGeometryPaths(categoryId);
    final radius=AtlasGeometryTokens.actionRadius.resolve(Directionality.of(context));
    if(paths!=null) return Container(width:44,height:44,alignment:Alignment.center,decoration:BoxDecoration(color:accent.withValues(alpha:.1),borderRadius:radius,border:Border.all(color:accent.withValues(alpha:.25))),child:TopicGeometryGlyph(paths:paths,color:accent,size:34));
    final url=value.startsWith('/category-icons/')?'https://math-world-frontend.vercel.app$value':value;
    final uri=Uri.tryParse(url);
    final fallback=Icon(Icons.calculate_outlined,color:accent,size:27);
    Widget icon=fallback;
    if(uri!=null&&uri.scheme=='https'&&uri.host.isNotEmpty){
      icon=uri.path.toLowerCase().endsWith('.svg')
        ?SvgPicture.network(url,width:36,height:36,placeholderBuilder:(_)=>fallback,errorBuilder:(_,__,___)=>fallback)
        :Image.network(url,width:36,height:36,fit:BoxFit.contain,errorBuilder:(_,__,___)=>fallback);
    }
    return Container(width:44,height:44,decoration:BoxDecoration(color:accent.withValues(alpha:.1),borderRadius:radius,border:Border.all(color:accent.withValues(alpha:.25))),alignment:Alignment.center,child:ColorFiltered(colorFilter:AppColors.topicArtworkFilter(accent),child:icon));
  }
}
class TrackPracticeScreen extends ConsumerStatefulWidget{
  final int id,categoryId;final String name;
  const TrackPracticeScreen({required this.id,required this.categoryId,required this.name});
  @override ConsumerState<TrackPracticeScreen> createState()=>_TrackPracticeState();
}
class _TrackPracticeState extends ConsumerState<TrackPracticeScreen>{
  int _page=1;
  bool _hideSolved=false;
  final _search=TextEditingController();
  Timer? _debounce;
  String _query='';
  bool _searchPending=false;
  void _searchChanged(String value){
    _debounce?.cancel();
    final term=value.trim();
    setState(()=>_searchPending=term!=_query);
    _debounce=Timer(Duration(milliseconds:term.isEmpty?0:350),(){
      if(mounted)setState((){_query=term;_page=1;_searchPending=false;});
    });
  }
  @override void dispose(){_debounce?.cancel();_search.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final lang=context.locale.languageCode;
    final ar=lang=='ar';
    final account=ref.watch(authProvider.select((s)=>(id:s.user?.id,stage:s.user?.currentStageId,role:s.user?.role.toLowerCase())));
    final detail=ref.watch(trackDetailsProvider(widget.id));
    final progress=ref.watch(trackProgressProvider(widget.id));
    final selection=ref.watch(trackSelectionProvider);
    final header=Padding(padding:const EdgeInsets.fromLTRB(16,0,16,8),child:StudentGridHeader(compact:true,title:widget.name,color:const Color(0xFF302060),accent:const Color(0xFFC4B5FD),icon:Icons.calculate_outlined));
    Widget gate(Widget child)=>Scaffold(appBar:AppBar(),bottomNavigationBar:const StudentBrowseNavigation(parentIndex:2),body:MathBackground(showSymbols:false,child:SafeArea(top:false,child:Column(children:[header,Expanded(child:child)]))));
    if(detail.hasError||progress.hasError||selection.hasError)return gate(AppErrorView(
      message:pickLocaleText(lang,'تعذّر التحقق من المحطة','Could not verify station','Kan station niet verifiëren'),
      onRetry:(){ref.invalidate(trackDetailsProvider(widget.id));ref.invalidate(trackProgressProvider(widget.id));ref.invalidate(trackSelectionProvider);},
    ));
    if(detail.isLoading||progress.isLoading||selection.isLoading)return gate(const AppContentSkeleton(count:3));
    final published=detail.valueOrNull;
    final selected=selection.valueOrNull;
    if(account.id==null||account.role!='student'||trackNumber(selected?['TrackId'])!=widget.id||
      trackNumber(selected?['StageId'])!=account.stage||
      !canOpenTrackStation(published,progress.valueOrNull,widget.id,widget.categoryId,account.stage)){
      return gate(AppEmptyView(icon:Icons.lock_outline,title:pickLocaleText(lang,'هذه المحطة غير متاحة لحسابك.','This station is unavailable for your account.','Dit station is niet beschikbaar voor je account.')));
    }
    final key=(trackId:widget.id,categoryId:widget.categoryId,page:_page,hideSolved:_hideSolved,query:_query);
    final state=ref.watch(trackPracticeProvider(key));
    final data=state.valueOrNull;
    final rows=trackRows(data?['Items']);
    final visible=rows;
    return Scaffold(appBar:AppBar(),bottomNavigationBar:const StudentBrowseNavigation(parentIndex:2),body:MathBackground(showSymbols:false,child:SafeArea(top:false,child:Column(children:[
      header,
      Padding(padding:const EdgeInsets.fromLTRB(16,12,16,0),child:TextField(
        controller:_search,maxLength:120,onChanged:_searchChanged,
        textInputAction:TextInputAction.search,
        decoration:InputDecoration(counterText:'',hintText:pickLocaleText(lang,'ابحث في مسائل الفئة…','Search topic problems…','Zoek opgaven in dit onderwerp…'),prefixIcon:const Icon(Icons.search_rounded),suffixIcon:_search.text.isEmpty?null:IconButton(tooltip:pickLocaleText(lang,'مسح البحث','Clear search','Zoekopdracht wissen'),icon:const Icon(Icons.close_rounded),onPressed:(){_search.clear();_searchChanged('');})),
      )),
      Padding(padding:const EdgeInsets.fromLTRB(16,8,16,8),child:Align(alignment:AlignmentDirectional.centerStart,child:FilterChip(label:Text(pickLocaleText(lang,'إخفاء المحلولة','Hide solved','Opgeloste verbergen')),selected:_hideSolved,onSelected:(value)=>setState((){_hideSolved=value;_page=1;})))),
      Expanded(child:_searchPending?const AppContentSkeleton(count:5):state.hasError&&!state.hasValue?AppErrorView(message:localizedErrorMessage(state.error!),onRetry:()=>ref.invalidate(trackPracticeProvider(key))):data==null?const AppContentSkeleton(count:5):RefreshIndicator(onRefresh:()async{ref.invalidate(trackPracticeProvider(key));try{await ref.read(trackPracticeProvider(key).future);}catch(_){}},child:ListView.separated(
        physics:const AlwaysScrollableScrollPhysics(),padding:AppSpacing.studentPage,
        itemCount:visible.isEmpty?1:visible.length+1,separatorBuilder:(_,__)=>const SizedBox(height:12),
        itemBuilder:(context,i){
          if(visible.isEmpty)return AppEmptyView(icon:Icons.calculate_outlined,title:pickLocaleText(lang,'لا توجد مسائل مطابقة','No matching problems','Geen overeenkomende opgaven'));
          if(i==visible.length)return MathWorldPagination(page:_page,pageCount:trackNumber(data['PageSize'])<=0?1:(trackNumber(data['Total'])+trackNumber(data['PageSize'])-1)~/trackNumber(data['PageSize']),arabic:ar,onChanged:(p)=>setState(()=>_page=p));
          final problem=visible[i];
          return ProblemCard(
            showCategory: false,
            problem:ProblemPreview.fromJson(problem,languageCode:context.locale.languageCode),
            onTap:()async{
              var currentId=trackNumber(problem['Id']);
              var completed=false;
              var retry=false;
              final owner=ref.read(studentReadScopeProvider);
              final visited=<int>{};
              while(mounted&&owner.id!=null&&owner.role=='student'&&ref.read(studentReadScopeProvider)==owner&&ModalRoute.of(this.context)?.isCurrent==true&&currentId>0&&visited.add(currentId)){
                final result=await Navigator.pushNamed(this.context,AppRoutes.problemDetails,arguments:{
                  'problemId':currentId,
                  'trackId':widget.id,
                  'categoryId':widget.categoryId,
                  'presentationSelection':selected,
                  'retry':retry,
                });
                completed=completed||result==true||result is NextTrackCandidate;
                if(!mounted||ref.read(studentReadScopeProvider)!=owner||result is! NextTrackCandidate)break;
                currentId=result.id;
                retry=result.retry;
              }
              if(mounted&&completed&&ref.read(studentReadScopeProvider)==owner){ref.invalidate(trackPracticeProvider);ref.invalidate(trackProgressProvider(widget.id));ref.invalidate(dashboardProvider);ref.invalidate(learningJourneyProvider);}
            },
          );
        },
      ))),
    ]))));
  }
}
