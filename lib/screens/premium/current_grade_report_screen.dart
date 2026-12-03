import '../../widgets/journey_milestone.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../widgets/student_grid_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cross_file/cross_file.dart';
import 'package:share_plus/share_plus.dart';
import 'package:printing/printing.dart';
import 'dart:typed_data';
import 'dart:ui' as ui;
import '../../providers/premium_analytics_provider.dart';
import '../../providers/learning_journey_provider.dart';
import '../../config/app_routes.dart';
import '../../config/design_tokens.dart';
import '../../utils/math_ratio.dart';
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
          data:(p)=>CurrentGradeReportBody(report:p,ar:ar,exportActions:_GradeExportActions(key:ValueKey(p['TrackId']),trackId:trackNumber(p['TrackId']),stageId:trackNumber(p['StageId'])),onRefresh:() async {try{await ref.refresh(currentGradeReportProvider.future).then((_) {});}catch(_){}}),
        ),
      )),
      ])));
  }
}

class _BasicJourney extends ConsumerWidget {
  const _BasicJourney();
  @override Widget build(BuildContext context,WidgetRef ref){
    final ar=context.locale.languageCode=='ar';
    return ref.watch(learningJourneyProvider).when(skipLoadingOnReload:false,skipLoadingOnRefresh:false,
      loading:()=>const AppContentSkeleton(count:3,layout:AppSkeletonLayout.report),
      error:(e,_)=>AppErrorView(message:localizedErrorMessage(e),onRetry:()=>ref.invalidate(learningJourneyProvider)),
      data:(j)=>j==null?Center(child:Text(ar?'اختر مرحلتك لعرض تقدمك.':'Select your stage to see progress.')):CurrentGradeReportBody(
        ar:ar,basic:true,onRefresh:() async {try{await ref.refresh(learningJourneyProvider.future).then((_) {});}catch(_){}},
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
  const CurrentGradeReportBody({super.key,required this.report,required this.ar,required this.onRefresh,this.exportActions,this.basic=false});
  final Map<String,dynamic> report;
  final bool ar,basic;
  final Future<void> Function() onRefresh;
  final Widget? exportActions;
  String percent(Object? v)=>v is num?'${v.toStringAsFixed(1)}%':'—';
  @override Widget build(BuildContext context){
    final theme=Theme.of(context), colors=theme.colorScheme;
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
          const Center(child:SizedBox(width:126,height:126,child:CustomPaint(painter:_JourneyOrbit()))),
          const SizedBox(height:12),
          Text(trackText(track,'Name',ar),style:const TextStyle(color:Color(0xFFE6D9FF),fontWeight:FontWeight.w600)),
          const SizedBox(height:8),
          Text(done?(ar?'أكملت رحلتك!':'Journey complete!'):solved>0?(ar?'كل مسألة تفتح لك أفقاً جديداً':'Every problem opens a new horizon'):(ar?'عالم الرياضيات بانتظارك':'Your math adventure awaits'),style:theme.textTheme.headlineSmall?.copyWith(color:Colors.white,fontWeight:FontWeight.w800)),
          const SizedBox(height:12),
          Text(mathRatio(solved,total),textDirection:ui.TextDirection.ltr,style:theme.textTheme.headlineMedium?.copyWith(color:Colors.white,fontWeight:FontWeight.bold)),
          Text(ar?'مسألة أنجزتها':'Problems solved',style:const TextStyle(color:Color(0xFFE6D9FF))),
          if(progress!=null)...[const SizedBox(height:8),Text(percent(progress*100),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700)),const SizedBox(height:6),LinearProgressIndicator(value:progress,color:const Color(0xFFFF2399),backgroundColor:const Color(0xFF493366),minHeight:6)],
        ])),
        const SizedBox(height:24),
        JourneyMilestone(kind:JourneyMilestoneKind.journey,arabic:ar,scope:'${report['StageId']??''}:${report['TrackId']??''}',complete:done),
        MobileSectionTitle(title:ar?'محطات رحلتك':'Your discovery stations'),
        const SizedBox(height:6),
        Text(ar?'تابع من محطتك المقترحة أو استكشف أي محطة متاحة.':'Continue from your suggested station or explore any available topic.',style:theme.textTheme.bodySmall),
        const SizedBox(height:12),
        if(categories.isEmpty)Text(ar?'ستظهر المحطات عندما تتوفر المواضيع.':'Stations will appear when topics are available.'),
        if(next!=null)MobilePanel(key:const ValueKey('journey-recommendation'),borderColor:colors.primary,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(ar?'خطوتك التالية':'Your next step',style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)),
          Text(trackText(next,'Name',ar)),
          Text(resumed!=null?(ar?'استكمل تدريباً بدأته ولم تنهَه بعد.':'Resume practice you have already started.'):(ar?'ابدأ أول محطة متاحة حسب ترتيب الفئات المنشورة.':'Start the first available station in the published topic order.'),style:theme.textTheme.bodySmall),
          if(openStation(next)!=null)FilledButton(key:const ValueKey('journey-continue'),onPressed:openStation(next),child:Text(ar?'تابع رحلتك':'Continue your journey')),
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
        for(final entry in categories.asMap().entries)
          _JourneyStation(
            category:entry.value,ar:ar,index:entry.key,
            current:nextId>0&&trackNumber(entry.value['CategoryId'])==nextId,
            onOpen:openStation(entry.value),
            hasPrevious:entry.key>0,hasNext:entry.key<categories.length-1,
            previousComplete:entry.key>0&&completed(entry.value)&&completed(categories[entry.key-1]),
            nextComplete:entry.key<categories.length-1&&completed(entry.value)&&completed(categories[entry.key+1]),
          ),
        const SizedBox(height:16),
        Wrap(key:const ValueKey('grade-report-metrics'),spacing:16,runSpacing:12,children:[
          if(!basic)_JourneyMetric(key:const ValueKey('journey-accuracy'),icon:Icons.track_changes,label:ar?'دقة إجاباتك':'Answer accuracy',value:percent(report['AccuracyPercent']),accent:colors.primary),
          _JourneyMetric(key:const ValueKey('journey-points'),icon:Icons.star_rounded,label:ar?'نقاطك المكتسبة':'Points earned',value:'${report['Points']??'—'}',accent:AppColors.pointsGold(context),isReward:true),
        ]),
        const SizedBox(height:12),
        MobilePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(ar?'استكشف المزيد':'Explore more',style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),
          const SizedBox(height:6),
          Text(ar?'تصفح الفئات المتاحة في صفك.':'Browse the available topics in your grade.'),
          const SizedBox(height:12),
          FilledButton(onPressed:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>const Scaffold(body:CurrentStageCategoriesScreen()))),child:Text(ar?'استكشف الفئات':'Explore topics')),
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

/// A station owns the two halves of its connector so translated labels and
/// dynamic text size can change height without disconnecting the route.
class _JourneyStation extends StatelessWidget {
  const _JourneyStation({required this.category,required this.ar,required this.index,required this.current,
    required this.hasPrevious,required this.hasNext,required this.previousComplete,required this.nextComplete,this.onOpen});
  final Map<String,dynamic> category;
  final bool ar,current,hasPrevious,hasNext,previousComplete,nextComplete;
  final int index;
  final VoidCallback? onOpen;
  @override Widget build(BuildContext context){
    final theme=Theme.of(context), colors=Theme.of(context).colorScheme;
    final solved=trackNumber(category['Solved']),total=trackNumber(category['ProblemsCount']);
    final started=solved>0||trackNumber(category['Attempts'])>0;
    final done=total>0&&solved>=total;
    final locked=category['IsLocked']==true;
    final unknown=category['AccessVerified']==false;
    final success=theme.brightness==Brightness.dark?const Color(0xFF4ADE80):const Color(0xFF16803C);
    final accent=locked||unknown?colors.onSurfaceVariant:done?success:current||started?colors.primary:colors.onSurfaceVariant;
    final symbols=['π','ƒ','%','△','∑','±','≤','∞'];
    return LayoutBuilder(builder:(context,constraints){
      final wide=constraints.maxWidth>=600;
      final size=wide?76.0:52.0;
      final rtl=Directionality.of(context)==ui.TextDirection.rtl;
      Widget mark=ExcludeSemantics(child:SizedBox.square(dimension:size,child:CustomPaint(
        painter:_JourneyNodePainter(surface:colors.surface,accent:accent,current:current),
        child:Padding(padding:EdgeInsets.all(size*.15),child:Stack(alignment:Alignment.center,children:[
          SizedBox.expand(child:CircularProgressIndicator(value:total>0?(solved/total).clamp(0.0,1.0).toDouble():0,strokeWidth:2.5,color:accent,backgroundColor:accent.withValues(alpha:.14))),
          if(unknown)Text('?',style:TextStyle(color:accent,fontWeight:FontWeight.w800,fontSize:size*.32))
          else if(locked)Icon(Icons.lock_outline,color:accent,size:size*.35)
          else if(done)Icon(Icons.check_rounded,color:accent,size:size*.4)
          else Text(symbols[index%symbols.length],style:TextStyle(color:accent,fontSize:size*.32,fontWeight:FontWeight.bold)),
        ])),
      )));
      if(current&&!MediaQuery.disableAnimationsOf(context)&&TickerMode.of(context)){
        mark=TweenAnimationBuilder<double>(tween:Tween(begin:.88,end:1),duration:const Duration(milliseconds:420),curve:Curves.easeOutCubic,
          child:mark,builder:(_,value,child)=>Transform.scale(scale:value,child:child));
      }
      final details=DecoratedBox(
        decoration:BoxDecoration(
          color:current?Color.alphaBlend(colors.primary.withValues(alpha:.07),colors.surface):colors.surface,
          border:BorderDirectional(start:BorderSide(color:current?colors.primary:colors.outlineVariant,width:2)),
        ),
        child:Padding(padding:const EdgeInsetsDirectional.fromSTEB(12,10,12,10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text((ar?'محطة ':'Station ')+(index+1).toString().padLeft(2,'0'),style:theme.textTheme.labelSmall),
          const SizedBox(height:4),
          Text(trackText(category,'Name',ar),style:theme.textTheme.titleSmall?.copyWith(fontWeight:FontWeight.w800)),
          Text(unknown?(ar?'الصلاحية غير مؤكدة':'Access unverified'):locked?'Premium':current?(ar?'أنت هنا · المحطة المقترحة':'You are here · Suggested station'):done?(ar?'محطة مكتملة':'Station complete'):started?(ar?'رحلتك مستمرة':'Exploration underway'):(ar?'بانتظار اكتشافك':'Ready to explore'),style:theme.textTheme.bodySmall),
          const SizedBox(height:4),
          Text(mathRatio(solved,total),textDirection:ui.TextDirection.ltr,style:theme.textTheme.bodyMedium?.copyWith(fontWeight:FontWeight.bold)),
          if(category['Mastered'] is num&&trackNumber(category['Mastered'])>=0&&trackNumber(category['Mastered'])<=total)
            Text((ar?'مسائل مسجلة كمتقنة: ':'Problems recorded as mastered: ')+trackNumber(category['Mastered']).toString(),style:theme.textTheme.bodySmall),
          if(onOpen!=null)TextButton(onPressed:onOpen,child:Text(current?(ar?'تابع التدريب':'Continue practising'):(ar?'استكشف المحطة':'Explore station'))),
        ])),
      );
      return CustomPaint(
        key:ValueKey('journey-station-$index'),
        painter:_JourneyConnectorPainter(index:index,wide:wide,rtl:rtl,hasPrevious:hasPrevious,hasNext:hasNext,
          previousComplete:previousComplete,nextComplete:nextComplete,normal:colors.primary.withValues(alpha:.45),success:success),
        child:ConstrainedBox(constraints:const BoxConstraints(minHeight:132),child:Padding(
          padding:const EdgeInsets.symmetric(vertical:12),
          child:Row(children:wide?[
            Expanded(child:index.isEven?Center(child:mark):details),
            Expanded(child:index.isEven?details:Center(child:mark)),
          ]:[
            SizedBox(width:76,child:Align(alignment:index.isEven?AlignmentDirectional.centerStart:AlignmentDirectional.centerEnd,child:mark)),
            Expanded(child:details),
          ]),
        )),
      );
    });
  }
}

class _JourneyConnectorPainter extends CustomPainter {
  const _JourneyConnectorPainter({required this.index,required this.wide,required this.rtl,required this.hasPrevious,
    required this.hasNext,required this.previousComplete,required this.nextComplete,required this.normal,required this.success});
  final int index;
  final bool wide,rtl,hasPrevious,hasNext,previousComplete,nextComplete;
  final Color normal,success;
  @override void paint(Canvas canvas,Size size){
    final h=size.height;
    double mirror(double x)=>rtl?size.width-x:x;
    final middle=mirror(wide?size.width*.5:38);
    final x=mirror(wide?size.width*(index.isEven ? .25 : .75):(index.isEven?26:50));
    void segment(Path path,bool complete){
      final ink=Paint()..color=(complete?success:normal)..style=PaintingStyle.stroke..strokeWidth=(complete?2.5:2)..strokeCap=StrokeCap.round;
      if(complete){canvas.drawPath(path,ink);return;}
      for(final metric in path.computeMetrics()){
        for(var offset=0.0;offset<metric.length;offset+=11){
          final end=offset+5>metric.length?metric.length:offset+5;
          canvas.drawPath(metric.extractPath(offset,end),ink);
        }
      }
    }
    if(hasPrevious)segment(Path()..moveTo(middle,0)..cubicTo(middle,h*.24,x,h*.26,x,h*.5),previousComplete);
    if(hasNext)segment(Path()..moveTo(x,h*.5)..cubicTo(x,h*.74,middle,h*.76,middle,h),nextComplete);
  }
  @override bool shouldRepaint(covariant _JourneyConnectorPainter old)=>index!=old.index||wide!=old.wide||rtl!=old.rtl||
    hasPrevious!=old.hasPrevious||hasNext!=old.hasNext||previousComplete!=old.previousComplete||nextComplete!=old.nextComplete||normal!=old.normal||success!=old.success;
}

class _JourneyNodePainter extends CustomPainter {
  const _JourneyNodePainter({required this.surface,required this.accent,required this.current});
  final Color surface,accent;
  final bool current;
  @override void paint(Canvas canvas,Size size){
    final w=size.width,h=size.height;
    final hex=Path()..moveTo(w*.5,h*.03)..lineTo(w*.91,h*.26)..lineTo(w*.91,h*.74)
      ..lineTo(w*.5,h*.97)..lineTo(w*.09,h*.74)..lineTo(w*.09,h*.26)..close();
    canvas.drawPath(hex,Paint()..color=Color.alphaBlend(accent.withValues(alpha:current ? .15 : .07),surface));
    canvas.drawPath(hex,Paint()..color=accent..style=PaintingStyle.stroke..strokeWidth=(current?2.5:1.5));
  }
  @override bool shouldRepaint(covariant _JourneyNodePainter old)=>surface!=old.surface||accent!=old.accent||current!=old.current;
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
