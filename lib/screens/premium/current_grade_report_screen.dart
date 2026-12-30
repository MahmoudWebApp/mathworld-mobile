import '../../widgets/journey_world.dart';
import '../../widgets/journey_milestone.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../widgets/student_grid_header.dart';
import '../../widgets/student_math_scene.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:printing/printing.dart';
import 'dart:typed_data';
import 'dart:ui' as ui;
import '../../providers/premium_analytics_provider.dart';
import '../../providers/learning_journey_provider.dart';
import '../../config/app_routes.dart';
import '../../config/design_tokens.dart';
import '../../utils/math_ratio.dart';
import '../../utils/student_presentation.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/error_message.dart';
import '../../providers/auth_provider.dart';
import '../../providers/premium_reports_provider.dart';
import '../../providers/learning_tracks_provider.dart';
import '../../providers/stage_category_access_provider.dart';
import '../../widgets/app_states.dart';
import '../../widgets/mathsuper_file_progress.dart';
import '../../widgets/mobile_section.dart';
import '../../widgets/learning_track_workspace.dart';
import '../../widgets/student_browse_navigation.dart';
import '../stages/stage_categories_screen.dart';
import '../../utils/locale_text.dart';

class CurrentGradeReportScreen extends ConsumerWidget {
  const CurrentGradeReportScreen({super.key,this.embedded=false});
  final bool embedded;
  @override Widget build(BuildContext context,WidgetRef ref){
    final lang=context.locale.languageCode;
    final ar=lang=='ar';
    final entitlement=ref.watch(studentPremiumProvider);
    return Scaffold(appBar:embedded?null:AppBar(),
      bottomNavigationBar:embedded?null:const StudentBrowseNavigation(parentIndex:1),
      body:SafeArea(top:false,child:Column(children:[
        Padding(padding:const EdgeInsets.fromLTRB(AppSpacing.lg,0,AppSpacing.lg,AppSpacing.md),child:StudentGridHeader(title:pickLocaleText(lang,'رحلتي التعليمية','My Learning Journey','Mijn leerpad'),color:const Color(0xFF251747),accent:const Color(0xFFFF80CA),icon:Icons.route_outlined)),
        Expanded(child:entitlement.when(skipLoadingOnRefresh:false,skipLoadingOnReload:false,
        loading:()=>const AppContentSkeleton(count:3,layout:AppSkeletonLayout.report),
        error:(e,_)=>AppErrorView(message:localizedErrorMessage(e),onRetry:()=>ref.invalidate(studentPremiumProvider)),
        data:(premium)=>!premium?const _BasicJourney():ref.watch(currentGradeReportProvider).when(skipLoadingOnRefresh:true,skipLoadingOnReload:false,
          loading:()=>const AppContentSkeleton(count:3,layout:AppSkeletonLayout.report),
          error:(e,_){
            final code=e is AppException?e.serverMessage?.trim():null;
            final message=code=='TrackReportIsolationUnavailable'
              ?pickLocaleText(lang,'تقرير الصف غير متاح حالياً. تقدمك محفوظ ولم يُحذف.','The grade report is currently unavailable. Your progress is preserved.','Het leerjaarrapport is momenteel niet beschikbaar. Je voortgang blijft bewaard.')
              :code=='LearningTrackRequired'
                ?pickLocaleText(lang,'اختر الصف أو المستوى التعليمي لعرض التقرير.','Choose a grade or level to view the report.','Kies een leerjaar of niveau om het rapport te bekijken.')
                :localizedErrorMessage(e);
            return AppErrorView(message:message,onRetry:(){ref.invalidate(trackSelectionProvider);ref.invalidate(currentGradeReportProvider);});
          },
          data:(p){final selection=ref.watch(trackSelectionProvider);return CurrentGradeReportBody(report:p,ar:ar,presentation:journeyPresentation(selection.isLoading||selection.hasError?null:selection.valueOrNull,p['StageId'],p['TrackId']),exportActions:_GradeExportActions(key:ValueKey(p['TrackId']),trackId:trackNumber(p['TrackId']),stageId:trackNumber(p['StageId'])),onRefresh:() async {try{await ref.refresh(currentGradeReportProvider.future).then((_) {});}catch(_){}});},
        ),
      )),
      ])));
  }
}

class _BasicJourney extends ConsumerWidget {
  const _BasicJourney();
  @override Widget build(BuildContext context,WidgetRef ref){
    final lang=context.locale.languageCode;
    final ar=lang=='ar';
    final selection=ref.watch(trackSelectionProvider);
    final selected=selection.hasError||selection.isLoading?null:selection.valueOrNull;
    return ref.watch(learningJourneyProvider).when(skipLoadingOnReload:false,skipLoadingOnRefresh:false,
      loading:()=>const AppContentSkeleton(count:3,layout:AppSkeletonLayout.report),
      error:(e,_)=>AppErrorView(message:localizedErrorMessage(e),onRetry:()=>ref.invalidate(learningJourneyProvider)),
      data:(j)=>j==null?Center(child:Text(pickLocaleText(lang,'اختر مرحلتك لعرض تقدمك.','Select your stage to see progress.','Kies je niveau om je voortgang te zien.'))):CurrentGradeReportBody(
        ar:ar,basic:true,presentation:journeyPresentation(selected,j.stageId,j.trackId),
        onRefresh:() async {try{await ref.refresh(learningJourneyProvider.future).then((_) {});}catch(_){}},
        report:{
          'Track':{'NameAr':j.nameAr,'NameEn':j.nameEn,'NameNl':j.nameNl},'TrackId':j.trackId,'StageId':j.stageId,
          'Solved':j.solvedProblems,'ProblemsCount':j.totalProblems,'Points':j.totalPoints,
          'Categories':[for(final c in j.categories){
            'CategoryId':c.categoryId,'NameAr':c.nameAr,'NameEn':c.nameEn,'NameNl':c.nameNl,'Solved':c.solvedProblems,'ProblemsCount':c.totalProblems,
            'Attempts':c.attemptedProblems,'IsLocked':c.isLocked,'AccessVerified':c.accessVerified,
          }],
        },
      ),
    );
  }
}

class CurrentGradeReportBody extends StatelessWidget {
  const CurrentGradeReportBody({super.key,required this.report,required this.ar,required this.onRefresh,this.exportActions,this.basic=false,this.presentation=StudentPresentation.standard});
  final Map<String,dynamic> report;
  final bool ar,basic;
  final StudentPresentation presentation;
  final Future<void> Function() onRefresh;
  final Widget? exportActions;
  String percent(Object? v)=>v is num?'${v.toStringAsFixed(1)}%':'—';
  @override Widget build(BuildContext context){
    final lang = ar ? 'ar' : (Localizations.maybeLocaleOf(context)?.languageCode == 'nl' ? 'nl' : 'en');
    final theme=Theme.of(context), colors=theme.colorScheme;
    final early=presentation==StudentPresentation.early;
    final professional=presentation==StudentPresentation.professional||presentation==StudentPresentation.independent;
    final continueLabel=pickLocaleText(lang,'استمر','Continue','Ga verder');
    // Match the square MathSuper CTA in the Web journey without changing routes.
    final journeyAction=FilledButton.styleFrom(
      minimumSize:const Size(0,48),
      shape:const RoundedRectangleBorder(),
      // Keep the inherited label font (including Arabic glyphs).
    );
    final track=report['Track'] is Map?Map<String,dynamic>.from(report['Track'] as Map):<String,dynamic>{};
    final categories=trackRows(report['Categories']);
    final solved=trackNumber(report['Solved']),total=trackNumber(report['ProblemsCount']);
    final progress=total>0?(solved/total).clamp(0.0,1.0).toDouble():null;
    final done=total>0&&solved>=total;
    bool available(Map<String,dynamic> c)=>trackNumber(c['CategoryId'])>0&&(basic?c['AccessVerified']==true&&c['IsLocked']==false:c['IsLocked']!=true)&&trackNumber(c['ProblemsCount'])>0&&trackNumber(c['Solved'])<trackNumber(c['ProblemsCount']);
    bool completed(Map<String,dynamic> c)=>trackNumber(c['ProblemsCount'])>0&&trackNumber(c['Solved'])>=trackNumber(c['ProblemsCount']);
    final candidates=categories.where(available).toList();
    final started=candidates.where((c)=>trackNumber(c['Attempts'])>0||trackNumber(c['Solved'])>0).toList();
    // Preserve the published category order returned by the API.
    final sequenceNext=candidates.isNotEmpty?candidates.first:null;
    final resumed=started.isNotEmpty?started.first:null;
    final next=resumed??sequenceNext;
    final nextId=trackNumber(next?['CategoryId']);
    final trackId=trackNumber(report['TrackId']);
    VoidCallback? openStation(Map<String,dynamic> c){
      final id=trackNumber(c['CategoryId']);
      if(id<=0||trackNumber(c['ProblemsCount'])<=0||c['IsLocked']==true||(basic&&(c['AccessVerified']!=true||c['IsLocked']!=false)))return null;
      if(trackId>0)return ()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>TrackPracticeScreen(id:trackId,categoryId:id,name:trackText(c,'Name',ar,languageCode:lang))));
      // The verified legacy stage journey has no track. Preserve its existing
      // stage/category route rather than inventing a grade or redirecting away.
      final stageId=trackNumber(report['StageId']);
      if(!basic||stageId<=0)return null;
      return ()=>Navigator.pushNamed(context,AppRoutes.problems,arguments:{'categoryId':id,'stageId':stageId,'title':trackText(c,'Name',ar,languageCode:lang)});
    }
    final shared=report['ProgressScope']=='SharedStagePracticeCycle';
    return RefreshIndicator(onRefresh:onRefresh,child:ListView(
      physics:const AlwaysScrollableScrollPhysics(),padding:AppSpacing.studentPage,children:[
        Container(key:const ValueKey('journey-summary'),
          padding:const EdgeInsets.all(14),
          decoration:BoxDecoration(color:colors.surface,border:Border.all(color:colors.outlineVariant),borderRadius:BorderRadius.circular(12)),
          child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Row(children:[
              Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(trackText(track,'Name',ar,languageCode:lang),style:theme.textTheme.titleSmall?.copyWith(fontWeight:FontWeight.w700)),
                const SizedBox(height:8),
                Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
                  Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                    Text(mathRatio(solved,total),textDirection:ui.TextDirection.ltr,style:theme.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800)),
                    Text(pickLocaleText(lang,'مسألة منجزة','Problems solved','Opgeloste opgaven'),style:theme.textTheme.bodySmall?.copyWith(color:colors.onSurfaceVariant)),
                  ])),
                  if(progress!=null)...[const SizedBox(width:6),Text(percent(progress*100),style:theme.textTheme.labelLarge?.copyWith(color:colors.primary,fontWeight:FontWeight.w800))],
                ]),
                if(progress!=null)...[const SizedBox(height:8),ClipRRect(borderRadius:BorderRadius.circular(10),child:LinearProgressIndicator(value:progress,color:const Color(0xFFFF2399),backgroundColor:colors.outlineVariant,minHeight:5))],
              ])),
              const SizedBox(width:10),
              Container(width:64,height:64,padding:const EdgeInsets.all(4),decoration:BoxDecoration(shape:BoxShape.circle,color:colors.primary.withValues(alpha:.08)),child:FittedBox(child:StudentMathScene(kind:StudentMathSceneKind.journey,accent:const Color(0xFFFF80CA),progress:progress))),
            ]),
            const SizedBox(height:10),
            Divider(color:colors.outlineVariant,height:1),
            const SizedBox(height:9),
            Wrap(key:const ValueKey('grade-report-metrics'),spacing:16,runSpacing:10,children:[
              if(!basic)_JourneyMetric(key:const ValueKey('journey-accuracy'),icon:Icons.track_changes,label:pickLocaleText(lang,'دقة إجاباتك','Answer accuracy','Nauwkeurigheid'),value:percent(report['AccuracyPercent']),accent:colors.primary),
              _JourneyMetric(key:const ValueKey('journey-points'),icon:Icons.star_rounded,label:pickLocaleText(lang,'نقاطك','Your points','Jouw punten'),value:'${report['Points']??'—'}',accent:AppColors.pointsGold(context),isReward:true),
            ]),
            if(!basic&&exportActions!=null)...[
              const SizedBox(height:8),
              Divider(color:colors.outlineVariant,height:1),
              Align(alignment:AlignmentDirectional.centerEnd,child:exportActions!),
            ],
          ]),
        ),
        const SizedBox(height:12),
        JourneyMilestone(kind:JourneyMilestoneKind.journey,arabic:ar,scope:'${report['StageId']??''}:${report['TrackId']??''}',complete:done),
        MobileSectionTitle(title:early||professional?pickLocaleText(lang,'الفئات','Topics','Onderwerpen'):pickLocaleText(lang,'محطات رحلتك','Your stations','Jouw stations')),
        const SizedBox(height:6),
        if(categories.isEmpty)Text(pickLocaleText(lang,'لا توجد محطات بعد.','No stations yet.','Nog geen stations.')),
        if(categories.isNotEmpty)Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:720),child:DecoratedBox(decoration:BoxDecoration(
          gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[colors.primary.withValues(alpha:.075),colors.surface.withValues(alpha:0),const Color(0xFFFF2399).withValues(alpha:.055)]),
        ),child:CustomPaint(painter:_JourneyMapGrid(colors.primary.withValues(alpha:.13)),child:Column(children:[
          _JourneyEndpoint(key:const ValueKey('journey-map-start'),label:pickLocaleText(lang,'البداية','Start','Start'),start:true,complete:false),
        for(final entry in categories.asMap().entries)
          _JourneyStation(
            category:entry.value,ar:ar,index:entry.key,presentation:presentation,continueLabel:continueLabel,
            current:nextId>0&&trackNumber(entry.value['CategoryId'])==nextId,
            onOpen:openStation(entry.value),
            hasPrevious:true,hasNext:true,
            previousComplete:completed(entry.value)&&(entry.key==0||completed(categories[entry.key-1])),
            nextComplete:completed(entry.value)&&(entry.key==categories.length-1?done:completed(categories[entry.key+1])),
          ),
          _JourneyEndpoint(key:const ValueKey('journey-map-finish'),label:pickLocaleText(lang,'إنجاز الرحلة','Journey goal','Leerdoel bereikt'),start:false,complete:done),
        ]))))),
        const SizedBox(height:16),
        const SizedBox(height:12),
        if(next==null||openStation(next)==null||done)MobilePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(pickLocaleText(lang,'استكشف المزيد','Explore more','Ontdek meer'),style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),
          const SizedBox(height:6),
          Text(pickLocaleText(lang,'اختر فئة وتدرّب.','Choose a topic to practise.','Kies een onderwerp om te oefenen.')),
          const SizedBox(height:12),
          FilledButton(style:journeyAction,onPressed:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>Scaffold(appBar:AppBar(),body:const CurrentStageCategoriesScreen()))),child:Text(pickLocaleText(lang,'استكشف الفئات','Explore topics','Onderwerpen ontdekken'))),
        ])),
        if(basic)MobilePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Text(pickLocaleText(lang,'التحليلات المتقدمة وتحميل التقدم من مزايا Premium','Advanced analytics and progress downloads are Premium features','Uitgebreide analyses en downloads zijn Premium-functies')),TextButton(onPressed:()=>Navigator.pushNamed(context,AppRoutes.premiumBenefits),child:Text(pickLocaleText(lang,'ترقية الحساب','Upgrade account','Account upgraden')))])),
        ExpansionTile(tilePadding:EdgeInsets.zero,title:Text(pickLocaleText(lang,'عن أرقام رحلتي','About your progress','Over je voortgang'),style:theme.textTheme.bodySmall),children:[
          Text(basic?pickLocaleText(lang,'تقدمك الأساسي حسب الفئات في مرحلتك.','Your basic progress across topics in your stage.','Je basisvoortgang per onderwerp in dit niveau.'):shared?pickLocaleText(lang,'الإنجاز يعكس التدريب المشترك للمرحلة ضمن مسائل صفك؛ المحاولات المشتركة لا تُنسب حصراً إلى الصف. الدقة والنقاط من سجل المحاولات.','Completion reflects shared stage practice filtered to your grade; shared attempts are not exclusively grade-attributed. Accuracy and points reflect recorded attempts.','Voltooiing weerspiegelt gedeelde niveau-oefening gefilterd op jouw leerjaar; gedeelde pogingen horen niet uitsluitend bij één leerjaar. Nauwkeurigheid en punten komen uit je pogingsgeschiedenis.'):pickLocaleText(lang,'الإنجاز يعكس دورة التدريب الحالية؛ الدقة والنقاط من سجل المحاولات.','Completion reflects current practice; accuracy and points reflect recorded attempts.','Voltooiing weerspiegelt je huidige oefenronde; nauwkeurigheid en punten komen uit je pogingsgeschiedenis.'),style:theme.textTheme.bodySmall),
          Text(pickLocaleText(lang,'ترتيب المحطات يتبع ترتيب الفئات المنشورة. إكمال مسائل المحطة لا يعني بالضرورة إتقان جميع مهاراتها.','Stations follow the published topic order. Solving all station problems does not necessarily mean every skill is mastered.','Stations volgen de gepubliceerde volgorde van onderwerpen. Alle opgaven oplossen betekent niet automatisch dat elke vaardigheid beheerst is.'),style:theme.textTheme.bodySmall),
        ]),
      ],
    ));
  }
}

class _JourneyMetric extends StatelessWidget {
  const _JourneyMetric({super.key,required this.icon,required this.label,required this.value,required this.accent,this.isReward=false});
  final IconData icon;
  final String label,value;
  final Color accent;
  final bool isReward;
  @override Widget build(BuildContext context)=>Row(mainAxisSize:MainAxisSize.min,children:[
    Icon(icon,color:accent,size:20),const SizedBox(width:6),
    Flexible(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(value,style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800,color:isReward?accent:null,shadows:isReward&&Theme.of(context).brightness==Brightness.light?AppColors.rewardKeyline:null)),
      Text(label,style:Theme.of(context).textTheme.bodySmall),
    ])),
  ]);
}

/// Each station is an actual route target with a data-driven progress dial.
/// The rail follows logical start in both directions and adapts to text height.
class _JourneyStation extends StatefulWidget {
  const _JourneyStation({required this.category,required this.ar,required this.index,required this.current,
    required this.hasPrevious,required this.hasNext,required this.previousComplete,required this.nextComplete,required this.presentation,required this.continueLabel,this.onOpen});
  final Map<String,dynamic> category;
  final bool ar,current,hasPrevious,hasNext,previousComplete,nextComplete;
  final int index;
  final StudentPresentation presentation;
  final String continueLabel;
  final VoidCallback? onOpen;
  @override State<_JourneyStation> createState()=>_JourneyStationState();
}
class _JourneyStationState extends State<_JourneyStation>{
  bool _pressed=false;
  @override Widget build(BuildContext context){
    final theme=Theme.of(context), colors=theme.colorScheme;
    final category=widget.category, ar=widget.ar, current=widget.current, onOpen=widget.onOpen;
    final solved=trackNumber(category['Solved']),total=trackNumber(category['ProblemsCount']);
     final done=total>0&&solved>=total;
    final locked=category['IsLocked']==true;
    final unknown=category['AccessVerified']==false;
    final dark=theme.brightness==Brightness.dark;
    final color=locked||unknown?colors.onSurfaceVariant:done?(dark?const Color(0xFF4ADE80):const Color(0xFF16803C)):current?(dark?const Color(0xFFFF9BD0):const Color(0xFFB82079)):colors.primary;
    return LayoutBuilder(builder:(context,constraints){
      final width=constraints.maxWidth;
      final clusterWidth=(width*.64).clamp(0.0,260.0).toDouble();
      final alternate=widget.index.isOdd;
      final rtl=Directionality.of(context)==ui.TextDirection.rtl;
      final x=(rtl!=alternate) ? .64 : .36;
      final offset=width*x-clusterWidth/2;
      final worldSize=widget.presentation==StudentPresentation.early?104.0:90.0;
      final platformColor=Color.alphaBlend(color.withValues(alpha:current ? .20 : done ? .18 : .09),colors.surface);
      final art=DecoratedBox(
        decoration:BoxDecoration(
          color:platformColor,
          borderRadius:BorderRadius.circular(widget.presentation==StudentPresentation.professional?28:80),
          border:Border.all(color:color.withValues(alpha:current||done ? .9 : .45),width:2),
          boxShadow:[
            BoxShadow(color:Color.alphaBlend(color.withValues(alpha:.65),colors.surface),offset:const Offset(0,6)),
            if(current)BoxShadow(color:color.withValues(alpha:.16),spreadRadius:6,blurRadius:0),
          ],
        ),
        child:Padding(padding:const EdgeInsets.all(8),child:SizedBox.square(dimension:worldSize,child:JourneyWorld(
          key:ValueKey('world-art-${trackNumber(category['CategoryId'])}'),categoryId:trackNumber(category['CategoryId']),current:current,complete:done,locked:locked,
          progress:total>0?(solved/total).clamp(0.0,1.0).toDouble():null,pressed:_pressed,
        ))),
      );
      final dockedArt=current&&onOpen!=null?Stack(alignment:Alignment.bottomCenter,clipBehavior:Clip.none,children:[
        Padding(padding:const EdgeInsets.only(bottom:24),child:art),
        Positioned(bottom:0,child:Container(
          key:const ValueKey('journey-docked-action'),
          constraints:const BoxConstraints(minHeight:30),
          padding:const EdgeInsets.symmetric(horizontal:10,vertical:4),
          decoration:BoxDecoration(
            color:Color.alphaBlend(color.withValues(alpha:.10),colors.surface),
            border:Border.all(color:color),borderRadius:BorderRadius.circular(6),
            boxShadow:[BoxShadow(color:Color.alphaBlend(color.withValues(alpha:.35),colors.surface),offset:const Offset(0,3))],
          ),
          child:Row(mainAxisSize:MainAxisSize.min,children:[
            Icon(Icons.play_arrow_rounded,color:color,size:16),
            const SizedBox(width:4),
            Text(widget.continueLabel,textAlign:TextAlign.center,style:theme.textTheme.labelMedium?.copyWith(color:colors.onSurface,fontWeight:FontWeight.w700)),
          ]),
        )),
      ]):art;
      final details=Container(
        key:current?const ValueKey('journey-recommendation'):null,
        padding:const EdgeInsets.symmetric(horizontal:4),
        child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
          if(current||locked||unknown||done)Builder(builder:(ctx){
            final lang = ar ? 'ar' : (Localizations.maybeLocaleOf(ctx)?.languageCode == 'nl' ? 'nl' : 'en');
            return Text(unknown?pickLocaleText(lang,'الصلاحية غير مؤكدة','Access unverified','Toegang niet bevestigd'):locked?'Premium':current?pickLocaleText(lang,'أنت هنا','You are here','Je bent hier'):pickLocaleText(lang,'أحسنت، اكتملت!','Completed!','Voltooid!'),textAlign:TextAlign.center,style:theme.textTheme.labelSmall?.copyWith(color:color,fontWeight:FontWeight.w700));
          }),
          Builder(builder:(ctx){
            final lang = ar ? 'ar' : (Localizations.maybeLocaleOf(ctx)?.languageCode == 'nl' ? 'nl' : 'en');
            return Text(trackText(category,'Name',ar,languageCode:lang),textAlign:TextAlign.center,style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800));
          }),
          const SizedBox(height:4),
          Text(mathRatio(solved,total),textDirection:ui.TextDirection.ltr,textAlign:TextAlign.center,style:theme.textTheme.bodyMedium?.copyWith(fontWeight:FontWeight.bold)),
          if(category['Mastered'] is num&&trackNumber(category['Mastered'])>=0&&trackNumber(category['Mastered'])<=total&&trackNumber(category['Mastered'])!=solved)
            Builder(builder:(ctx){
              final lang = ar ? 'ar' : (Localizations.maybeLocaleOf(ctx)?.languageCode == 'nl' ? 'nl' : 'en');
              return Text('${pickLocaleText(lang,'إتقان: ','Mastered: ','Beheerst: ')}${trackNumber(category['Mastered'])}',textAlign:TextAlign.center,style:theme.textTheme.bodySmall?.copyWith(color:colors.onSurfaceVariant));
            }),

        ]),
      );
      final content=Padding(
        padding:EdgeInsets.only(left:offset.clamp(0.0,width).toDouble(),right:(width-offset-clusterWidth).clamp(0.0,width).toDouble(),top:20,bottom:32),
        child:SizedBox(width:clusterWidth,child:Column(mainAxisSize:MainAxisSize.min,children:[dockedArt,const SizedBox(height:12),details])),
      );
      final entry=onOpen==null?content:KeyedSubtree(key:ValueKey('world-entry-${trackNumber(category['CategoryId'])}'),child:Semantics(button:true,child:Material(type:MaterialType.transparency,child:InkWell(
        key:current?const ValueKey('journey-continue'):null,onTap:onOpen,
        onHighlightChanged:(value){if(mounted&&_pressed!=value)setState(()=>_pressed=value);},
        focusColor:color.withValues(alpha:.10),hoverColor:color.withValues(alpha:.06),splashColor:color.withValues(alpha:.12),child:content,
      ))));
      return CustomPaint(key:ValueKey('journey-station-${widget.index}'),
        painter:_JourneyConnectorPainter(slot:width*.72,rtl:rtl,alternate:alternate,hasPrevious:widget.hasPrevious,hasNext:widget.hasNext,previousComplete:widget.previousComplete,nextComplete:widget.nextComplete,normal:Color.alphaBlend(colors.primary.withValues(alpha:.34),colors.outlineVariant),surface:Color.alphaBlend(colors.primary.withValues(alpha:.10),colors.surface),success:dark?const Color(0xFF35B978):const Color(0xFF259E66)),
        child:ConstrainedBox(constraints:BoxConstraints(minHeight:0),child:entry),
      );
    });
  }
}
class _JourneyEndpoint extends StatelessWidget {
  const _JourneyEndpoint({super.key,required this.label,required this.start,required this.complete});
  final String label;
  final bool start,complete;
  @override Widget build(BuildContext context){
    final theme=Theme.of(context),colors=theme.colorScheme;
    final accent=complete?const Color(0xFF259E66):colors.primary;
    final node=Container(width:44,height:44,decoration:BoxDecoration(shape:BoxShape.circle,color:colors.surface,border:Border.all(color:accent.withValues(alpha:.65),width:2)),child:Icon(start?Icons.flag_outlined:complete?Icons.check_rounded:Icons.flag_rounded,color:accent,size:22));
    final text=Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Text(label,style:theme.textTheme.labelMedium?.copyWith(fontWeight:FontWeight.w700)));
    return Column(mainAxisSize:MainAxisSize.min,children:start?[text,node]:[node,text]);
  }
}
class _JourneyMapGrid extends CustomPainter{
  const _JourneyMapGrid(this.color);
  final Color color;
  @override void paint(Canvas canvas,Size size){
    final ink=Paint()..color=color;
    for(double x=10;x<size.width;x+=20){
      for(double y=10;y<size.height;y+=20){canvas.drawCircle(Offset(x,y),.8,ink);}
    }
  }
  @override bool shouldRepaint(covariant _JourneyMapGrid old)=>old.color!=color;
}
class _JourneyConnectorPainter extends CustomPainter{
  const _JourneyConnectorPainter({required this.slot,required this.rtl,required this.alternate,required this.hasPrevious,required this.hasNext,required this.previousComplete,required this.nextComplete,required this.normal,required this.surface,required this.success});
  final double slot;
  final bool rtl,alternate,hasPrevious,hasNext,previousComplete,nextComplete;
  final Color normal,surface,success;
  @override void paint(Canvas canvas,Size size){
    final x=(rtl!=alternate)?size.width-slot/2:slot/2;
    final center=size.width/2,h=size.height;
    void segment(Path path,bool complete){
      final ink=Paint()..style=PaintingStyle.stroke..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round..color=(complete?success:normal)..strokeWidth=(complete?4:3);
      if(complete){canvas.drawPath(path,ink);return;}
      for(final metric in path.computeMetrics()){
        for(double d=0;d<metric.length;d+=11){
          canvas.drawPath(metric.extractPath(d,(d+2).clamp(0.0,metric.length).toDouble()),ink);
        }
      }
    }
    if(hasPrevious)segment(Path()..moveTo(center,0)..cubicTo(center,h*.15,x,h*.20,x,h*.32),previousComplete);
    if(hasNext)segment(Path()..moveTo(x,h*.68)..cubicTo(x,h*.80,center,h*.85,center,h),nextComplete);
  }
  @override bool shouldRepaint(covariant _JourneyConnectorPainter old)=>slot!=old.slot||rtl!=old.rtl||alternate!=old.alternate||hasPrevious!=old.hasPrevious||hasNext!=old.hasNext||previousComplete!=old.previousComplete||nextComplete!=old.nextComplete||normal!=old.normal||surface!=old.surface||success!=old.success;
}

class _GradeExportActions extends ConsumerStatefulWidget {
  final int trackId,stageId;
  const _GradeExportActions({super.key,required this.trackId,required this.stageId});
  @override
  ConsumerState<_GradeExportActions> createState()=>_GradeExportActionsState();
}
class _GradeExportActionsState extends ConsumerState<_GradeExportActions>{
  bool _busy=false;
  Future<void> _export(bool pdf,{bool printReport=false}) async {
    if(_busy||widget.trackId<=0||ref.read(studentPremiumProvider).valueOrNull!=true)return;
    final owner=ref.read(authProvider).user?.id;
    if(owner==null)return;
    final trackId=widget.trackId;
    final stageId=widget.stageId;
    final lang=context.locale.languageCode;
    final exportLang=lang=='nl'?'nl':(lang=='ar'?'ar':'en');
    setState(()=>_busy=true);
    try {
      if(!mounted||ref.read(authProvider).user?.id!=owner||widget.trackId!=trackId||ref.read(studentPremiumProvider).valueOrNull!=true)return;
      final selected=ref.read(trackSelectionProvider).valueOrNull;
      if(trackNumber(selected?['TrackId'])!=trackId)throw StateError('Report scope changed');
      final service=ref.read(premiumAnalyticsServiceProvider);
      final bytes=await prepareMathSuperFile(context,
        message:pickLocaleText(lang,'جارٍ تجهيز الملف…','Preparing file…','Bestand voorbereiden…'),
        prepare:()=>service.exportCurrentGrade(language:exportLang,stageId:stageId,trackId:trackId,pdf:pdf),
      );
      if(!mounted||ref.read(authProvider).user?.id!=owner||widget.trackId!=trackId||trackNumber(ref.read(trackSelectionProvider).valueOrNull?['TrackId'])!=trackId||ref.read(studentPremiumProvider).valueOrNull!=true)return;
      if(printReport){await Printing.layoutPdf(onLayout:(_)=>Uint8List.fromList(bytes));return;}
      final name='MathSuper-grade-$trackId-$exportLang.${pdf?'pdf':'xlsx'}';
      final box=context.findRenderObject();
      await SharePlus.instance.share(ShareParams(
        files:[XFile.fromData(bytes,name:name,mimeType:pdf?'application/pdf':'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')],
        fileNameOverrides:[name],subject:'MathSuper',
        sharePositionOrigin:box is RenderBox?box.localToGlobal(Offset.zero)&box.size:null,
      ));
    }catch(error){
      if(mounted&&ref.read(authProvider).user?.id==owner)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(pickLocaleText(lang,'تعذّر تجهيز التقرير، حاول مرة أخرى.','Could not prepare the report. Please retry.','Kan het rapport niet voorbereiden. Probeer opnieuw.'))));
    }finally{if(mounted)setState(()=>_busy=false);}
  }
  @override
  Widget build(BuildContext context){
    final lang=context.locale.languageCode;
    if(widget.trackId<=0)return const SizedBox.shrink();
    return OutlinedButton.icon(onPressed:_busy?null:() async {
      final action=await showDialog<String>(context:context,builder:(dialogContext)=>SimpleDialog(
        title:Column(children:[
          Icon(Icons.explore_outlined,color:Theme.of(dialogContext).colorScheme.primary,size:40),
          const SizedBox(height:8),
          Text(pickLocaleText(lang,'تحميل تقدمي','Download my progress','Mijn voortgang downloaden'),textAlign:TextAlign.center),
        ]),
        children:[
          for(final item in [('pdf',Icons.picture_as_pdf_outlined,'PDF'),('excel',Icons.table_chart_outlined,'Excel'),('print',Icons.print_outlined,pickLocaleText(lang,'طباعة','Print','Afdrukken'))])
            SimpleDialogOption(onPressed:()=>Navigator.pop(dialogContext,item.$1),child:Row(children:[Icon(item.$2),const SizedBox(width:12),Text(item.$3)])),
        ],
      ));
      if(!mounted||action==null)return;
      await _export(action!='excel',printReport:action=='print');
    },icon:const Icon(Icons.file_download_outlined),label:Text(pickLocaleText(lang,'تحميل تقدمي','Download my progress','Mijn voortgang downloaden')));
  }
}
