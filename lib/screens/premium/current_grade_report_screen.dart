import '../../widgets/journey_world.dart';
import '../../widgets/journey_milestone.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../widgets/student_grid_header.dart';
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
import '../stages/stage_categories_screen.dart';

class CurrentGradeReportScreen extends ConsumerWidget {
  const CurrentGradeReportScreen({super.key,this.embedded=false});
  final bool embedded;
  @override Widget build(BuildContext context,WidgetRef ref){
    final ar=context.locale.languageCode=='ar';
    final entitlement=ref.watch(studentPremiumProvider);
    return Scaffold(appBar:embedded?null:AppBar(),
      body:SafeArea(top:false,child:Column(children:[
        Padding(padding:const EdgeInsets.fromLTRB(AppSpacing.lg,0,AppSpacing.lg,AppSpacing.md),child:StudentGridHeader(title:ar?'رحلتي التعليمية':'My Learning Journey',color:const Color(0xFF251747),accent:const Color(0xFFFF80CA),icon:Icons.route_outlined)),
        Expanded(child:entitlement.when(skipLoadingOnRefresh:false,skipLoadingOnReload:false,
        loading:()=>const AppContentSkeleton(count:3,layout:AppSkeletonLayout.report),
        error:(e,_)=>AppErrorView(message:localizedErrorMessage(e),onRetry:()=>ref.invalidate(studentPremiumProvider)),
        data:(premium)=>!premium?const _BasicJourney():ref.watch(currentGradeReportProvider).when(skipLoadingOnRefresh:true,skipLoadingOnReload:false,
          loading:()=>const AppContentSkeleton(count:3,layout:AppSkeletonLayout.report),
          error:(e,_){
            final code=e is AppException?e.serverMessage?.trim():null;
            final message=code=='TrackReportIsolationUnavailable'
              ?(ar?'تقرير الصف غير متاح حالياً. تقدمك محفوظ ولم يُحذف.':'The grade report is currently unavailable. Your progress is preserved.')
              :code=='LearningTrackRequired'
                ?(ar?'اختر الصف أو المستوى التعليمي لعرض التقرير.':'Choose a grade or level to view the report.')
                :localizedErrorMessage(e);
            return AppErrorView(message:message,onRetry:(){ref.invalidate(trackSelectionProvider);ref.invalidate(currentGradeReportProvider);});
          },
          data:(p)=>CurrentGradeReportBody(report:p,ar:ar,presentation:journeyPresentation(ref.watch(trackSelectionProvider).valueOrNull,p['StageId'],p['TrackId']),exportActions:_GradeExportActions(key:ValueKey(p['TrackId']),trackId:trackNumber(p['TrackId']),stageId:trackNumber(p['StageId'])),onRefresh:() async {try{await ref.refresh(currentGradeReportProvider.future).then((_) {});}catch(_){}}),
        ),
      )),
      ])));
  }
}

class _BasicJourney extends ConsumerWidget {
  const _BasicJourney();
  @override Widget build(BuildContext context,WidgetRef ref){
    final ar=context.locale.languageCode=='ar';
    final selection=ref.watch(trackSelectionProvider);
    final selected=selection.hasError||selection.isLoading?null:selection.valueOrNull;
    return ref.watch(learningJourneyProvider).when(skipLoadingOnReload:false,skipLoadingOnRefresh:false,
      loading:()=>const AppContentSkeleton(count:3,layout:AppSkeletonLayout.report),
      error:(e,_)=>AppErrorView(message:localizedErrorMessage(e),onRetry:()=>ref.invalidate(learningJourneyProvider)),
      data:(j)=>j==null?Center(child:Text(ar?'اختر مرحلتك لعرض تقدمك.':'Select your stage to see progress.')):CurrentGradeReportBody(
        ar:ar,basic:true,presentation:journeyPresentation(selected,j.stageId,j.trackId),
        onRefresh:() async {try{await ref.refresh(learningJourneyProvider.future).then((_) {});}catch(_){}},
        report:{
          'Track':{'NameAr':j.nameAr,'NameEn':j.nameEn},'TrackId':j.trackId,'StageId':j.stageId,
          'Solved':j.solvedProblems,'ProblemsCount':j.totalProblems,'Points':j.totalPoints,
          'Categories':[for(final c in j.categories){
            'CategoryId':c.categoryId,'NameAr':c.nameAr,'NameEn':c.nameEn,'Solved':c.solvedProblems,'ProblemsCount':c.totalProblems,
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
    final theme=Theme.of(context), colors=theme.colorScheme;
    final early=presentation==StudentPresentation.early;
    final professional=presentation==StudentPresentation.professional||presentation==StudentPresentation.independent;
    final continueLabel=early?(ar?'تدرّب':'Practise'):professional?(ar?'تابع التدريب':'Continue practising'):(ar?'تابع رحلتك':'Continue your journey');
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
      if(trackId>0)return ()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>TrackPracticeScreen(id:trackId,categoryId:id,name:trackText(c,'Name',ar))));
      // The verified legacy stage journey has no track. Preserve its existing
      // stage/category route rather than inventing a grade or redirecting away.
      final stageId=trackNumber(report['StageId']);
      if(!basic||stageId<=0)return null;
      return ()=>Navigator.pushNamed(context,AppRoutes.problems,arguments:{'categoryId':id,'stageId':stageId,'title':trackText(c,'Name',ar)});
    }
    final shared=report['ProgressScope']=='SharedStagePracticeCycle';
    return RefreshIndicator(onRefresh:onRefresh,child:ListView(
      physics:const AlwaysScrollableScrollPhysics(),padding:AppSpacing.studentPage,children:[
        if(!basic&&exportActions!=null)...[Align(alignment:AlignmentDirectional.centerEnd,child:exportActions!),const SizedBox(height:12)],
        StudentGridSurface(color:const Color(0xFF251747),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Center(child:SizedBox(width:professional?88:126,height:professional?88:126,child:const CustomPaint(painter:_JourneyOrbit()))),
          const SizedBox(height:12),
          Text(trackText(track,'Name',ar),style:const TextStyle(color:Color(0xFFE6D9FF),fontWeight:FontWeight.w600)),
          const SizedBox(height:8),
          Text(done?(ar?'أكملت رحلتك!':'Journey complete!'):early?(ar?'أحسنت، تابع التعلّم!':'Keep learning!'):professional?(ar?'تقدمك الدراسي':'Your learning progress'):solved>0?(ar?'كل مسألة تفتح لك أفقاً جديداً':'Every problem opens a new horizon'):(ar?'عالم الرياضيات بانتظارك':'Your math adventure awaits'),style:theme.textTheme.headlineSmall?.copyWith(color:Colors.white,fontWeight:FontWeight.w800)),
          const SizedBox(height:12),
          Text(mathRatio(solved,total),textDirection:ui.TextDirection.ltr,style:theme.textTheme.headlineMedium?.copyWith(color:Colors.white,fontWeight:FontWeight.bold)),
          Text(ar?'مسألة أنجزتها':'Problems solved',style:const TextStyle(color:Color(0xFFE6D9FF))),
          if(progress!=null)...[const SizedBox(height:8),Text(percent(progress*100),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700)),const SizedBox(height:6),LinearProgressIndicator(value:progress,color:const Color(0xFFFF2399),backgroundColor:const Color(0xFF493366),minHeight:6)],
        ])),
        const SizedBox(height:24),
        JourneyMilestone(kind:JourneyMilestoneKind.journey,arabic:ar,scope:'${report['StageId']??''}:${report['TrackId']??''}',complete:done),
        MobileSectionTitle(title:early||professional?(ar?'الفئات':'Topics'):(ar?'محطات رحلتك':'Your discovery stations')),
        const SizedBox(height:6),
        if(!early&&!professional)Text(ar?'تابع من محطتك المقترحة أو استكشف أي محطة متاحة.':'Continue from your suggested station or explore any available topic.',style:theme.textTheme.bodySmall),
        const SizedBox(height:12),
        if(categories.isEmpty)Text(ar?'ستظهر المحطات عندما تتوفر المواضيع.':'Stations will appear when topics are available.'),
        if(next!=null)MobilePanel(key:const ValueKey('journey-recommendation'),borderColor:colors.primary,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(ar?'خطوتك التالية':'Your next step',style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)),
          Text(trackText(next,'Name',ar)),
          if(!early)Text(resumed!=null?(ar?'استكمل تدريباً بدأته ولم تنهَه بعد.':'Resume practice you have already started.'):(ar?'ابدأ أول محطة متاحة حسب ترتيب الفئات المنشورة.':'Start the first available station in the published topic order.'),style:theme.textTheme.bodySmall),
          if(openStation(next)!=null)FilledButton(key:const ValueKey('journey-continue'),style:journeyAction,onPressed:openStation(next),child:Text(continueLabel)),
        ])),
        if(sequenceNext!=null&&trackNumber(sequenceNext['CategoryId'])!=nextId&&openStation(sequenceNext)!=null)...[
          const SizedBox(height:8),
          MobilePanel(key:const ValueKey('journey-sequence'),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(ar?'حسب ترتيب التعلّم':'Follow the topic order',style:theme.textTheme.titleSmall?.copyWith(fontWeight:FontWeight.w800)),
            Text(trackText(sequenceNext,'Name',ar)),
            Text(ar?'يمكنك العودة إلى أول محطة غير مكتملة.':'You can return to the first unfinished available station.',style:theme.textTheme.bodySmall),
            TextButton(onPressed:openStation(sequenceNext),child:Text(ar?'استكشف المحطة':'Explore station')),
          ])),
        ],
        if(categories.isNotEmpty)Column(children:[
        for(final entry in categories.asMap().entries)
          _JourneyStation(
            category:entry.value,ar:ar,index:entry.key,
            current:nextId>0&&trackNumber(entry.value['CategoryId'])==nextId,
            onOpen:openStation(entry.value),
            hasPrevious:entry.key>0,hasNext:entry.key<categories.length-1,
            previousComplete:entry.key>0&&completed(entry.value)&&completed(categories[entry.key-1]),
            nextComplete:entry.key<categories.length-1&&completed(entry.value)&&completed(categories[entry.key+1]),
          ),
        ]),
        const SizedBox(height:16),
        Wrap(key:const ValueKey('grade-report-metrics'),spacing:16,runSpacing:12,children:[
          if(!basic)_JourneyMetric(key:const ValueKey('journey-accuracy'),icon:Icons.track_changes,label:ar?'دقة إجاباتك':'Answer accuracy',value:percent(report['AccuracyPercent']),accent:colors.primary),
          _JourneyMetric(key:const ValueKey('journey-points'),icon:Icons.star_rounded,label:ar?'نقاطك المكتسبة':'Points earned',value:'${report['Points']??'—'}',accent:AppColors.pointsGold(context),isReward:true),
        ]),
        const SizedBox(height:12),
        if(next==null||openStation(next)==null||done)MobilePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(ar?'استكشف المزيد':'Explore more',style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),
          const SizedBox(height:6),
          Text(ar?'تصفح الفئات المتاحة في صفك.':'Browse the available topics in your grade.'),
          const SizedBox(height:12),
          FilledButton(style:journeyAction,onPressed:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>Scaffold(appBar:AppBar(),body:const CurrentStageCategoriesScreen()))),child:Text(ar?'استكشف الفئات':'Explore topics')),
        ])),
        if(basic)MobilePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Text(ar?'التحليلات المتقدمة وتحميل التقدم من مزايا Premium':'Advanced analytics and progress downloads are Premium features'),TextButton(onPressed:()=>Navigator.pushNamed(context,AppRoutes.premiumBenefits),child:Text(ar?'ترقية الحساب':'Upgrade account'))])),
        ExpansionTile(tilePadding:EdgeInsets.zero,title:Text(ar?'عن أرقام رحلتي':'About your progress',style:theme.textTheme.bodySmall),children:[
          Text(basic?(ar?'تقدمك الأساسي حسب الفئات في مرحلتك.':'Your basic progress across topics in your stage.'):shared?(ar?'الإنجاز يعكس التدريب المشترك للمرحلة ضمن مسائل صفك؛ المحاولات المشتركة لا تُنسب حصراً إلى الصف. الدقة والنقاط من سجل المحاولات.':'Completion reflects shared stage practice filtered to your grade; shared attempts are not exclusively grade-attributed. Accuracy and points reflect recorded attempts.'):(ar?'الإنجاز يعكس دورة التدريب الحالية؛ الدقة والنقاط من سجل المحاولات.':'Completion reflects current practice; accuracy and points reflect recorded attempts.'),style:theme.textTheme.bodySmall),
          Text(ar?'ترتيب المحطات يتبع ترتيب الفئات المنشورة. إكمال مسائل المحطة لا يعني بالضرورة إتقان جميع مهاراتها.':'Stations follow the published topic order. Solving all station problems does not necessarily mean every skill is mastered.',style:theme.textTheme.bodySmall),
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
    Icon(icon,color:accent,size:28),const SizedBox(width:8),
    Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(value,style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800,color:isReward?accent:null,shadows:isReward&&Theme.of(context).brightness==Brightness.light?AppColors.rewardKeyline:null)),
      Text(label,style:Theme.of(context).textTheme.bodySmall),
    ]),
  ]);
}

/// Each station is an actual route target with a data-driven progress dial.
/// The rail follows logical start in both directions and adapts to text height.
class _JourneyStation extends StatefulWidget {
  const _JourneyStation({required this.category,required this.ar,required this.index,required this.current,
    required this.hasPrevious,required this.hasNext,required this.previousComplete,required this.nextComplete,this.onOpen});
  final Map<String,dynamic> category;
  final bool ar,current,hasPrevious,hasNext,previousComplete,nextComplete;
  final int index;
  final VoidCallback? onOpen;
  @override State<_JourneyStation> createState()=>_JourneyStationState();
}
class _JourneyStationState extends State<_JourneyStation>{
  bool _pressed=false;
  @override Widget build(BuildContext context){
    final theme=Theme.of(context), colors=theme.colorScheme;
    final category=widget.category, ar=widget.ar, current=widget.current, onOpen=widget.onOpen;
    final solved=trackNumber(category['Solved']),total=trackNumber(category['ProblemsCount']);
    final started=solved>0||trackNumber(category['Attempts'])>0;
    final done=total>0&&solved>=total;
    final locked=category['IsLocked']==true;
    final unknown=category['AccessVerified']==false;
    final dark=theme.brightness==Brightness.dark;
    final color=locked||unknown?colors.onSurfaceVariant:done?(dark?const Color(0xFF4ADE80):const Color(0xFF16803C)):current?(dark?const Color(0xFFFF9BD0):const Color(0xFFB82079)):colors.primary;
    return LayoutBuilder(builder:(context,constraints){
      final wide=constraints.maxWidth>=600;
      final slot=wide?132.0:88.0;
      final rtl=Directionality.of(context)==ui.TextDirection.rtl;
      final content=Row(children:[
        SizedBox(width:slot,child:Center(child:SizedBox(width:wide?104:78,child:JourneyWorld(
          key:ValueKey('world-art-${trackNumber(category['CategoryId'])}'),categoryId:trackNumber(category['CategoryId']),current:current,complete:done,locked:locked,
          progress:total>0?(solved/total).clamp(0.0,1.0).toDouble():null,pressed:_pressed,
        )))),
        Expanded(child:Container(
          padding:const EdgeInsetsDirectional.fromSTEB(10,12,6,12),
          decoration:BoxDecoration(
            color:current?color.withValues(alpha:.06):null,
            border:BorderDirectional(start:current?BorderSide(color:color,width:2):BorderSide.none,bottom:widget.hasNext?BorderSide(color:colors.outlineVariant):BorderSide.none),
          ),
          child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
            Text((ar?'محطة ':'Station ')+(widget.index+1).toString().padLeft(2,'0'),style:theme.textTheme.labelSmall?.copyWith(color:color,fontWeight:FontWeight.w700)),
            const SizedBox(height:3),
            Text(trackText(category,'Name',ar),style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)),
            Text(unknown?(ar?'الصلاحية غير مؤكدة':'Access unverified'):locked?'Premium':current?(ar?'أنت هنا · المحطة المقترحة':'You are here · Suggested station'):done?(ar?'محطة مكتملة':'Station complete'):started?(ar?'رحلتك مستمرة':'Exploration underway'):(ar?'بانتظار اكتشافك':'Ready to explore'),style:theme.textTheme.bodySmall?.copyWith(color:colors.onSurfaceVariant)),
            const SizedBox(height:4),
            Text(mathRatio(solved,total),textDirection:ui.TextDirection.ltr,style:theme.textTheme.bodyMedium?.copyWith(fontWeight:FontWeight.bold)),
            if(category['Mastered'] is num&&trackNumber(category['Mastered'])>=0&&trackNumber(category['Mastered'])<=total)
              Text((ar?'مسائل مسجلة كمتقنة: ':'Problems recorded as mastered: ')+trackNumber(category['Mastered']).toString(),style:theme.textTheme.bodySmall?.copyWith(color:colors.onSurfaceVariant)),
            if(onOpen!=null)Padding(padding:const EdgeInsets.only(top:6),child:Text(current?(ar?'تابع التدريب':'Continue practising'):(ar?'استكشف المحطة':'Explore station'),style:TextStyle(color:colors.primary,fontWeight:FontWeight.w700,decoration:TextDecoration.underline,decorationColor:colors.primary))),
          ]),
        )),
      ]);
      final entry=onOpen==null?content:Semantics(button:true,child:Material(type:MaterialType.transparency,child:InkWell(
        key:ValueKey('world-entry-${trackNumber(category['CategoryId'])}'),onTap:onOpen,
        onHighlightChanged:(value){if(mounted&&_pressed!=value)setState(()=>_pressed=value);},
        focusColor:color.withValues(alpha:.10),hoverColor:color.withValues(alpha:.06),splashColor:color.withValues(alpha:.12),child:content,
      )));
      return CustomPaint(key:ValueKey('journey-station-${widget.index}'),
        painter:_JourneyConnectorPainter(slot:slot,rtl:rtl,hasPrevious:widget.hasPrevious,hasNext:widget.hasNext,previousComplete:widget.previousComplete,nextComplete:widget.nextComplete,normal:colors.outlineVariant,success:dark?const Color(0xFF4ADE80):const Color(0xFF16803C)),
        child:ConstrainedBox(constraints:const BoxConstraints(minHeight:100),child:entry),
      );
    });
  }
}
class _JourneyConnectorPainter extends CustomPainter{
  const _JourneyConnectorPainter({required this.slot,required this.rtl,required this.hasPrevious,required this.hasNext,required this.previousComplete,required this.nextComplete,required this.normal,required this.success});
  final double slot;
  final bool rtl,hasPrevious,hasNext,previousComplete,nextComplete;
  final Color normal,success;
  @override void paint(Canvas canvas,Size size){
    final x=rtl?size.width-slot/2:slot/2;
    void segment(double start,double end,bool complete){
      final ink=Paint()..color=(complete?success:normal)..strokeWidth=2..strokeCap=StrokeCap.round;
      if(complete){canvas.drawLine(Offset(x,start),Offset(x,end),ink);return;}
      for(double y=start;y<end;y+=8){canvas.drawLine(Offset(x,y),Offset(x,(y+4).clamp(start,end).toDouble()),ink);}
    }
    if(hasPrevious)segment(0,size.height/2,previousComplete);
    if(hasNext)segment(size.height/2,size.height,nextComplete);
  }
  @override bool shouldRepaint(covariant _JourneyConnectorPainter old)=>slot!=old.slot||rtl!=old.rtl||hasPrevious!=old.hasPrevious||hasNext!=old.hasNext||previousComplete!=old.previousComplete||nextComplete!=old.nextComplete||normal!=old.normal||success!=old.success;
}

class _JourneyOrbit extends CustomPainter {
  const _JourneyOrbit();
  @override void paint(Canvas canvas,Size size){
    final center=size.center(Offset.zero),r=size.width/2;
    final line=Paint()..color=const Color(0xFF9D82DF)..style=PaintingStyle.stroke..strokeWidth=1.2;
    canvas.drawCircle(center,r*.82,line);
    canvas.save();canvas.translate(center.dx,center.dy);canvas.rotate(-.5);
    canvas.drawOval(Rect.fromCenter(center:Offset.zero,width:r*1.95,height:r*.75),line);canvas.restore();
    final hex=Path()..moveTo(center.dx,center.dy-r*.58)..lineTo(center.dx+r*.52,center.dy-r*.3)..lineTo(center.dx+r*.52,center.dy+r*.3)..lineTo(center.dx,center.dy+r*.58)..lineTo(center.dx-r*.52,center.dy+r*.3)..lineTo(center.dx-r*.52,center.dy-r*.3)..close();
    canvas.drawPath(hex,Paint()..shader=const LinearGradient(colors:[Color(0xFF5C24FF),Color(0xFFFF2399)]).createShader(Rect.fromCircle(center:center,radius:r)));
    final white=Paint()..color=Colors.white..style=PaintingStyle.stroke..strokeWidth=1.2;
    canvas.drawPath(hex,white);
    canvas.drawPath(Path()..moveTo(center.dx-r*.52,center.dy-r*.3)..lineTo(center.dx,center.dy)..lineTo(center.dx+r*.52,center.dy-r*.3)..moveTo(center.dx,center.dy)..lineTo(center.dx,center.dy+r*.58),white);
    canvas.drawCircle(Offset(center.dx+r*.8,center.dy-r*.48),4,Paint()..color=const Color(0xFFFF2399));
  }
  @override bool shouldRepaint(covariant _JourneyOrbit oldDelegate)=>false;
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
    final ar=context.locale.languageCode=='ar';
    setState(()=>_busy=true);
    try {
      final language=ar?'ar':'en';
      if(!mounted||ref.read(authProvider).user?.id!=owner||widget.trackId!=trackId||ref.read(studentPremiumProvider).valueOrNull!=true)return;
      final selected=ref.read(trackSelectionProvider).valueOrNull;
      if(trackNumber(selected?['TrackId'])!=trackId)throw StateError('Report scope changed');
      final service=ref.read(premiumAnalyticsServiceProvider);
      final bytes=await prepareMathSuperFile(context,
        message:ar?'جارٍ تجهيز الملف…':'Preparing file…',
        prepare:()=>service.exportCurrentGrade(language:language,stageId:stageId,trackId:trackId,pdf:pdf),
      );
      if(!mounted||ref.read(authProvider).user?.id!=owner||widget.trackId!=trackId||trackNumber(ref.read(trackSelectionProvider).valueOrNull?['TrackId'])!=trackId||ref.read(studentPremiumProvider).valueOrNull!=true)return;
      if(printReport){await Printing.layoutPdf(onLayout:(_)=>Uint8List.fromList(bytes));return;}
      final name='MathSuper-grade-$trackId-$language.${pdf?'pdf':'xlsx'}';
      final box=context.findRenderObject();
      await SharePlus.instance.share(ShareParams(
        files:[XFile.fromData(bytes,name:name,mimeType:pdf?'application/pdf':'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')],
        fileNameOverrides:[name],subject:'MathSuper',
        sharePositionOrigin:box is RenderBox?box.localToGlobal(Offset.zero)&box.size:null,
      ));
    }catch(error){
      if(mounted&&ref.read(authProvider).user?.id==owner)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(ar?'تعذّر تجهيز التقرير، حاول مرة أخرى.':'Could not prepare the report. Please retry.')));
    }finally{if(mounted)setState(()=>_busy=false);}
  }
  @override
  Widget build(BuildContext context){
    final ar=context.locale.languageCode=='ar';
    if(widget.trackId<=0)return const SizedBox.shrink();
    return OutlinedButton.icon(onPressed:_busy?null:() async {
      final action=await showDialog<String>(context:context,builder:(dialogContext)=>SimpleDialog(
        title:Column(children:[
          Icon(Icons.explore_outlined,color:Theme.of(dialogContext).colorScheme.primary,size:40),
          const SizedBox(height:8),
          Text(ar?'رحلتك تستحق التوثيق':'Your journey is worth keeping',textAlign:TextAlign.center),
        ]),
        children:[
          for(final item in [('pdf',Icons.picture_as_pdf_outlined,'PDF'),('excel',Icons.table_chart_outlined,'Excel'),('print',Icons.print_outlined,ar?'طباعة':'Print')])
            SimpleDialogOption(onPressed:()=>Navigator.pop(dialogContext,item.$1),child:Row(children:[Icon(item.$2),const SizedBox(width:12),Text(item.$3)])),
        ],
      ));
      if(!mounted||action==null)return;
      await _export(action!='excel',printReport:action=='print');
    },icon:const Icon(Icons.file_download_outlined),label:Text(ar?'تحميل تقدمي':'Download my progress'));
  }
}
