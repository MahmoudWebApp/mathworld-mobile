import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cross_file/cross_file.dart';
import 'package:share_plus/share_plus.dart';
import '../../providers/premium_analytics_provider.dart';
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
import '../../widgets/mathworld_pagination.dart';
import '../../widgets/mobile_section.dart';
import '../../widgets/rich_math_text.dart';
import '../../widgets/atlas_home_panel.dart';
import '../../widgets/math_background.dart';

class CurrentGradeReportScreen extends ConsumerWidget {
  const CurrentGradeReportScreen({super.key});
  @override Widget build(BuildContext context,WidgetRef ref){
    final ar=context.locale.languageCode=='ar';
    final entitlement=ref.watch(studentPremiumProvider);
    return Scaffold(appBar:AppBar(title:Text(ar?'تقرير الصف الحالي':'Current grade report')),
      body:MathBackground(child:SafeArea(child:entitlement.when(skipLoadingOnRefresh:false,skipLoadingOnReload:false,
        loading:()=>const AppContentSkeleton(count:3,layout:AppSkeletonLayout.report),
        error:(e,_)=>AppErrorView(message:localizedErrorMessage(e),onRetry:()=>ref.invalidate(studentPremiumProvider)),
        data:(premium)=>!premium?Center(child:Padding(padding:const EdgeInsets.all(16),child:AppEmptyView(
          icon:Icons.workspace_premium_outlined,title:ar?'التقارير لحساب Premium':'Reports are for Premium accounts',
          action:FilledButton(onPressed:()=>Navigator.pushNamed(context,AppRoutes.premiumBenefits),child:Text(ar?'ترقية الحساب':'Upgrade account')),
        ))):ref.watch(currentGradeReportProvider).when(skipLoadingOnRefresh:true,skipLoadingOnReload:false,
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
      ))));
  }
}

class CurrentGradeReportBody extends StatefulWidget {
  const CurrentGradeReportBody({super.key,required this.report,required this.ar,required this.onRefresh,this.exportActions});
  final Map<String,dynamic> report;
  final bool ar;
  final Future<void> Function() onRefresh;
  final Widget? exportActions;
  @override State<CurrentGradeReportBody> createState()=>_CurrentGradeReportBodyState();
}
class _CurrentGradeReportBodyState extends State<CurrentGradeReportBody>{
  int _categoryPage=1,_attemptPage=1;
  Map<String,dynamic> get report=>widget.report;
  bool get ar=>widget.ar;
  Future<void> Function() get onRefresh=>widget.onRefresh;
  String percent(Object? v)=>v is num?'${v.toStringAsFixed(1)}%':'—';
  @override Widget build(BuildContext context){
    final p=report,theme=Theme.of(context);
    final shared=p['ProgressScope']=='SharedStagePracticeCycle';
    final track=p['Track'] is Map?Map<String,dynamic>.from(p['Track'] as Map):<String,dynamic>{};
    final allCategories=trackRows(p['Categories']),allRecent=trackRows(p['RecentAttempts']);
    final categoryPages=(allCategories.length+4)~/5,attemptPages=(allRecent.length+4)~/5;
    final cp=_categoryPage.clamp(1,categoryPages<1?1:categoryPages).toInt(),ap=_attemptPage.clamp(1,attemptPages<1?1:attemptPages).toInt();
    final categories=allCategories.skip((cp-1)*5).take(5).toList(),recent=allRecent.skip((ap-1)*5).take(5).toList();
    final gold=AppColors.pointsGold(context);
    final accent=AppColors.stageForOrder(trackNumber(p['StageId']??track['StageId']));
    final colors=theme.colorScheme;
    final completion=p['CompletionPercent'];
    final fraction=completion is num?(completion/100).clamp(0.0,1.0).toDouble():null;
    Widget tile(String label,Object? value,IconData icon,Color color,{required bool compact}){
      final number=Text(value?.toString()??'—',textAlign:compact?TextAlign.end:TextAlign.start,
        style:theme.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800,color:colors.onSurface));
      final caption=Text(label,style:theme.textTheme.bodySmall);
      return Container(
        constraints:BoxConstraints(minHeight:compact?56:0),
        padding:const EdgeInsets.all(12),
        decoration:BoxDecoration(color:colors.surface,border:Border(top:BorderSide(color:color,width:3),bottom:BorderSide(color:colors.outlineVariant))),
        child:compact?Row(children:[
          Icon(icon,color:color,size:20),const SizedBox(width:10),
          Expanded(flex:3,child:caption),const SizedBox(width:8),Flexible(flex:2,child:number),
        ]):Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Icon(icon,color:color,size:20),const SizedBox(height:8),number,
          const SizedBox(height:4),caption,
        ]),
      );
    }
    Widget metrics(List<Widget Function(bool)> children)=>LayoutBuilder(builder:(context,box){
      final width=box.maxWidth;
      final normalText=MediaQuery.textScalerOf(context).scale(14)<=18;
      final columns=!normalText||width<300?1:width>=640?4:2;
      final extent=(width-(columns-1)*10)/columns;
      return Wrap(key:const ValueKey('grade-report-metrics'),spacing:10,runSpacing:columns==1?4:10,
        children:[for(final build in children) SizedBox(width:extent,child:build(columns==1))]);
    });
    Widget metric(String label,Object? value,{Color? tint})=>Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[Expanded(child:Text(label)),const SizedBox(width:12),Text(value?.toString()??'—',style:TextStyle(fontWeight:FontWeight.bold,color:tint))]));
    Widget section(String title)=>Padding(padding:const EdgeInsets.only(top:24,bottom:12),child:MobileSectionTitle(title:title));
    return RefreshIndicator(onRefresh:onRefresh,child:ListView.builder(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(16),itemCount:categories.length+recent.length+6,itemBuilder:(context,i){
      if(i==0)return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        AtlasHomePanel(accent:accent,index:'08 / ∞',child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:accent.withValues(alpha:.12),borderRadius:BorderRadius.circular(12)),child:Icon(Icons.school_outlined,color:accent)),const SizedBox(width:12),Expanded(child:Text(trackText(track,'Name',ar),style:theme.textTheme.titleLarge?.copyWith(color:accent,fontWeight:FontWeight.w800)))]),
          const SizedBox(height:20),
          Text(ar?'نسبة الإنجاز':'Completion',style:theme.textTheme.titleSmall),
          const SizedBox(height:6),
          Text(percent(completion),style:theme.textTheme.headlineMedium?.copyWith(color:accent,fontWeight:FontWeight.w800)),
          if(fraction!=null)...[const SizedBox(height:8),LearningProgressBar(value:fraction,height:9)],
          const SizedBox(height:8),
          Text('${mathRatio(p['Solved'], p['ProblemsCount'])} ${ar?'مسألة محلولة':'problems solved'}',style:theme.textTheme.bodyMedium),
        ])),
        const SizedBox(height:12),
        metrics([
          (compact)=>tile(ar?'المسائل المحلولة':'Solved',p['Solved'],Icons.check_circle_outline,AppColors.success,compact:compact),
          (compact)=>tile(ar?'دقة المحاولات المسجلة':'Recorded accuracy',percent(p['AccuracyPercent']),Icons.track_changes,accent,compact:compact),
          (compact)=>tile(ar?'النقاط المكتسبة':'Earned points',p['Points'],Icons.star_rounded,gold,compact:compact),
          (compact)=>tile(ar?'المحاولات المسجلة':'Recorded attempts',p['Attempts'],Icons.history,colors.primary,compact:compact),
        ]),
        if(widget.exportActions!=null)...[const SizedBox(height:12),widget.exportActions!],
        const SizedBox(height:12),
        MobilePanel(padding:EdgeInsets.zero,child:ExpansionTile(
          initiallyExpanded:false,
          leading:Icon(Icons.info_outline,color:accent),
          title:Text(ar?'كيف تُحسب النتائج؟':'How are results calculated?',style:theme.textTheme.titleSmall),
          childrenPadding:const EdgeInsets.fromLTRB(16,0,16,16),
          children:[Text(shared
            ?(ar?'الإنجاز والإتقان من التدريب المشترك للمرحلة، مفلتران على مسائل الصف الحالي. الدقة والنقاط والمحاولات تشمل التدريب المشترك والجلسات المسجلة لهذا الصف، ولا تُنسب حصراً إلى الصف.':'Completion and mastery use shared stage practice filtered to current-grade problems. Accuracy, points and attempts include shared practice and recorded grade sessions, not exclusively grade-attributed history.')
            :(ar?'الإنجاز والإتقان للدورة الحالية؛ الدقة والنقاط وسجل المحاولات للتاريخ المسجل في هذا الصف.':'Completion and mastery reflect the current cycle; accuracy, points and attempts reflect recorded history in this grade.'),style:theme.textTheme.bodySmall)],
        )),
      ]);
      if(i==1)return section(ar?'الأداء حسب الفئة':'Performance by category');
      if(i<categories.length+2){
        final c=categories[i-2],mastery=c['MasteryPercent'];
        final attempts=trackNumber(c['Attempts']);
        final status=attempts==0?(ar?'لم تبدأ بعد':'Not started'):mastery is num&&mastery>=80?(ar?'نقطة قوة':'Strength'):(ar?'واصل التدريب':'Keep practicing');
        return Padding(padding:const EdgeInsets.only(bottom:12),child:AtlasHomePanel(accent:accent,index:'',showConstruction:false,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:Text(trackText(c,'Name',ar),style:theme.textTheme.titleMedium?.copyWith(color:accent,fontWeight:FontWeight.w800))),const SizedBox(width:8),Icon(attempts==0?Icons.radio_button_unchecked:mastery is num&&mastery>=80?Icons.verified_outlined:Icons.auto_stories_outlined,color:attempts==0?colors.outline:mastery is num&&mastery>=80?AppColors.success:accent)]),
          const SizedBox(height:4),Text(status,style:theme.textTheme.bodySmall),
          if(mastery is num)...[const SizedBox(height:10),LearningProgressBar(value:(mastery/100).clamp(0.0,1.0).toDouble(),height:6),const SizedBox(height:4)],
          metric(ar?'المسائل المحلولة':'Solved',mathRatio(c['Solved'], c['ProblemsCount'])),
          metric(ar?'المحاولات':'Attempts',c['Attempts']),metric(ar?'الإتقان':'Mastery',percent(mastery)),metric(ar?'الدقة':'Accuracy',percent(c['AccuracyPercent'])),
        ])));
      }
      if(i==categories.length+2)return categoryPages>1?MathWorldPagination(page:cp,pageCount:categoryPages,arabic:ar,onChanged:(p)=>setState(()=>_categoryPage=p)):const SizedBox.shrink();
      if(i==categories.length+3)return section(ar?'المحاولات الأخيرة':'Recent attempts');
      final index=i-categories.length-4;
      if(index==recent.length+1)return attemptPages>1?MathWorldPagination(page:ap,pageCount:attemptPages,arabic:ar,onChanged:(p)=>setState(()=>_attemptPage=p)):const SizedBox.shrink();
      if(index==recent.length)return Padding(padding:const EdgeInsets.only(top:12),child:Text(recent.isEmpty?(ar?'لا توجد محاولات مسجلة لهذا الصف.':'No recorded attempts for this grade.'):(ar?'آخر 10 محاولات مسجلة كحد أقصى.':'Up to 10 most recent recorded attempts.')));
      final a=recent[index],correct=a['IsCorrect']==true;
      final date=DateTime.tryParse(a['SubmittedAtUtc']?.toString()??'')?.toLocal();
      return Padding(padding:const EdgeInsets.only(bottom:8),child:MobilePanel(padding:EdgeInsets.zero,child:ListTile(leading:Icon(correct?Icons.check_circle_outline:Icons.cancel_outlined,color:correct?AppColors.success:theme.colorScheme.error),title:RichMathText(text:trackText(a,'Title',ar),isArabic:ar,inline:true,maxLines:2,overflow:TextOverflow.ellipsis),subtitle:Text(date==null?'—':DateFormat.yMMMd(Localizations.localeOf(context).languageCode).add_jm().format(date)),trailing:Text('+${a['PointsEarned']??0}',style:TextStyle(color:gold,fontWeight:FontWeight.bold)))));
    }));
  }
}

class _GradeExportActions extends ConsumerStatefulWidget {
  final int trackId,stageId;
  const _GradeExportActions({super.key,required this.trackId,required this.stageId});
  @override
  ConsumerState<_GradeExportActions> createState()=>_GradeExportActionsState();
}
class _GradeExportActionsState extends ConsumerState<_GradeExportActions>{
  bool _busy=false;
  Future<void> _export(bool pdf) async {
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
    return MobilePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      MobileSectionTitle(title:ar?'تحميل تحليلات الصف الحالي':'Download current grade analytics'),
      const SizedBox(height:8),
      Wrap(spacing:8,runSpacing:8,children:[
        FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:const Color(0xFFB91C1C),foregroundColor:Colors.white,minimumSize:const Size(0,44),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),onPressed:_busy?null:()=>_export(true),icon:const Icon(Icons.picture_as_pdf_outlined),label:const Text('PDF')),
        FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:const Color(0xFF217346),foregroundColor:Colors.white,minimumSize:const Size(0,44),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),onPressed:_busy?null:()=>_export(false),icon:const Icon(Icons.table_chart_outlined),label:const Text('Excel')),
      ]),
    ]));
  }
}
