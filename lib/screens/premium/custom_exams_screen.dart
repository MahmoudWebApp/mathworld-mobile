import '../../widgets/journey_milestone.dart';
import '../../widgets/certificate_pdf_preview.dart';
import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_routes.dart';
import '../../config/design_tokens.dart';
import '../../utils/math_ratio.dart';
import '../../core/network/api_envelope.dart';
import '../../providers/auth_provider.dart';
import '../../providers/learning_journey_provider.dart';
import '../../providers/repositories_provider.dart';
import '../../providers/stage_category_access_provider.dart';
import '../../widgets/app_states.dart';
import '../../widgets/mathsuper_file_progress.dart';
import '../../widgets/mathworld_pagination.dart';
import '../../config/constants.dart';
import '../../widgets/rich_math_text.dart';
import '../../models/problem_visual.dart';
import '../../widgets/original_problem_visual.dart';
import '../../widgets/mobile_section.dart';
import '../../widgets/journey_mission_banner.dart';
import '../../widgets/student_math_scene.dart';
import '../../widgets/challenge_station_path.dart';
import '../../widgets/student_grid_header.dart';
import '../../widgets/exam_certificate_actions.dart';
import '../../widgets/mathworld_feedback.dart';
import '../../widgets/student_browse_navigation.dart';
import '../../utils/locale_text.dart';

final customExamAvailabilityProvider=FutureProvider.autoDispose<bool>((ref) async{
  final account=ref.watch(studentReadScopeProvider);
  if(account.id==null||account.role!='student')return false;
  var disposed=false;
  Timer? expiry;
  ref.onDispose((){disposed=true;expiry?.cancel();});
  final r=await ref.watch(apiClientProvider).get('/users/custom-exams/availability',handleUnauthorized:false);
  final enabled=ApiEnvelope.map(r.data)['Enabled']==true;
  // Retain a confirmed availability response briefly for tab/route revisits.
  // Account, stage, plan and manual refresh changes invalidate this lease.
  if(!disposed){
    final lease=ref.keepAlive();
    expiry=Timer(const Duration(seconds:60),lease.close);
  }
  return enabled;
});
final customExamHistoryProvider=FutureProvider.autoDispose.family<Map<String,dynamic>,({int owner,int page,bool certificatesOnly})>((ref,key) async{
  if(ref.watch(studentReadScopeProvider).id!=key.owner)return {};
  // Track switches may occur inside the same stage; invalidate the cached page too.
  ref.watch(learningJourneyProvider.select((value)=>value.valueOrNull?.trackId));
  final lease=ref.keepAlive();
  final expiry=Timer(const Duration(seconds:60),lease.close);
  ref.onDispose(expiry.cancel);
  try {
    final response=await ref.watch(apiClientProvider).get('/users/custom-exams',queryParameters:{'page':key.page,'pageSize':AppConstants.pageSize,'certificatesOnly':key.certificatesOnly});
    final data=ApiEnvelope.map(response.data);
    if(data['Total'] is! num||data['PageSize']!=AppConstants.pageSize||data['HasUnfinished'] is! bool||rows(data['Items']).length>AppConstants.pageSize)throw const FormatException('Invalid exam page');
    return data;
  } catch (_) {lease.close();rethrow;}
});
List<Map<String,dynamic>> rows(Object? raw)=>raw is List?raw.whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList():[];
Map<String,dynamic>? asMap(Object? raw)=>raw is Map?Map<String,dynamic>.from(raw):null;
String requestId(){
  final random=Random.secure(),b=List<int>.generate(16,(_)=>random.nextInt(256));
  b[6]=(b[6]&15)|64;b[8]=(b[8]&63)|128;
  final s=b.map((n)=>n.toRadixString(16).padLeft(2,'0')).join();
  return '${s.substring(0,8)}-${s.substring(8,12)}-${s.substring(12,16)}-${s.substring(16,20)}-${s.substring(20)}';
}
class CustomExamsScreen extends ConsumerWidget{
  final bool certificatesOnly;
  const CustomExamsScreen({super.key,this.certificatesOnly=false});
  @override Widget build(BuildContext context,WidgetRef ref){
    final uid=ref.watch(authProvider.select((s)=>s.user?.id));
    final scope=ref.watch(studentReadScopeProvider);
    final track=ref.watch(learningJourneyProvider.select((value)=>value.valueOrNull?.trackId));
    return uid==null?const Scaffold():_ExamWorkspace(key:ValueKey((uid,scope.stage,track,certificatesOnly)),owner:uid,certificatesOnly:certificatesOnly);
  }
}
class _ExamWorkspace extends ConsumerStatefulWidget{
  const _ExamWorkspace({super.key,required this.owner,required this.certificatesOnly});
  final int owner;
  final bool certificatesOnly;
  @override ConsumerState<_ExamWorkspace> createState()=>_ExamWorkspaceState();
}
class _ExamWorkspaceState extends ConsumerState<_ExamWorkspace>{
  static const root='/users/custom-exams';
  Map<String,dynamic>? setup,exam;
  List<Map<String,dynamic>> history=[];
  int historyPage=1,historyTotal=0,reviewPage=1;
  bool hasUnfinished=false;
  bool busy=false,loaded=false,showHistory=false;
  String? error,request;
  int category=0,count=10,difficulty=0;
  int? chosen;
  bool get active=>mounted&&ref.read(authProvider).user?.id==widget.owner;
  String get lang=>context.locale.languageCode;
  bool get ar=>lang=='ar';
  String get visualLang=>lang=='nl'?'nl':(ar?'ar':'en');
  String tr(String a,String e,String n)=>pickLocaleText(lang,a,e,n);
  String name(Map<String,dynamic> row,String key)=>pickLocalizedField(
    lang,
    ar:row['${key}Ar']?.toString(),
    en:row['${key}En']?.toString(),
    nl:row['${key}Nl']?.toString(),
  );
  @override void initState(){super.initState();WidgetsBinding.instance.addPostFrameCallback((_){if(active)load();});}
  Future<void> run(Future<void> Function() task)async{
    if(!active||busy)return;
    setState((){busy=true;error=null;});
    try{await task();}catch(_){if(active)setState(()=>error=tr('تعذّر إكمال الطلب. حاول مجدداً.','Request failed. Please retry.','Verzoek mislukt. Probeer opnieuw.'));}
    finally{if(active)setState(()=>busy=false);}
  }
  Future<Map<String,dynamic>> get(String path)async=>ApiEnvelope.map((await ref.read(apiClientProvider).get(path)).data);
  Future<Map<String,dynamic>> post(String path,[Map<String,dynamic>? data])async=>ApiEnvelope.map((await ref.read(apiClientProvider).post(path,data:data)).data);
  Future<void> reload({bool refresh=true,int? page})async{
    final target=page??(refresh?1:historyPage);
    final provider=customExamHistoryProvider((owner:widget.owner,page:target,certificatesOnly:widget.certificatesOnly));
    if(refresh)ref.invalidate(customExamHistoryProvider);
    final data=await ref.read(provider.future);
    if(active)setState((){history=rows(data['Items']);historyTotal=(data['Total'] as num).toInt();historyPage=target;hasUnfinished=data['HasUnfinished']==true;});
  }
  Future<void> load()=>run(()async{
    // History is safe for all signed-in students and independent of entitlement.
    // Start both reads together; retain existing history while setup refreshes.
    if(widget.certificatesOnly){
      await reload(refresh:loaded);
      if(active)setState((){loaded=true;showHistory=true;});
      return;
    }
    final results=await Future.wait<Object?>([ref.read(studentPremiumProvider.future),reload(refresh:loaded).then<Object?>((_)=>null)]);
    if(!active)return;
    final s=results.first==true?await get('$root/setup'):null;
    if(active)setState((){setup=s;loaded=true;});
  });
  void show(Map<String,dynamic> value){if(active)setState((){exam=value;chosen=null;reviewPage=1;});}
  Future<void> start()=>run(()async{
    request??=requestId();
    show(await post('$root/start',{'RequestId':request,'CategoryId':category==0?null:category,'Count':count,'DifficultyLevel':difficulty==0?null:difficulty}));
    if(active){request=null;await reload();}
  });
  Future<void> completeIfReady(Map<String,dynamic> value) async {
    show(value);
    if(!active||value['FinishedAtUtc']!=null||value['AbandonedAtUtc']!=null||value['Answered']!=value['Total']||(value['Total'] as num? ?? 0)<=0)return;
    show(await post('$root/${value['Id']}/finish'));
    if(active)await reload();
  }
  Future<void> open(String id)=>run(()async{
    Map<String,dynamic> value;
    try{value=await get('$root/$id');}on DioException catch(e){
      if(e.response?.statusCode!=409)rethrow;
      if(active)setState(()=>error=tr('هذا الامتحان من مسار آخر. ارجع إلى صفّه أو ألغِه لتبدأ امتحاناً جديداً.','This exam belongs to another learning scope. Return to its grade or abandon it to start a new exam.','Dit examen hoort bij een ander leerjaar. Ga terug naar dat leerjaar of annuleer het om opnieuw te beginnen.'));
      return;
    }
    await completeIfReady(value);
  });
  Future<void> answer()=>run(()async{
    final e=exam,o=chosen;if(e==null||o==null)return;
    await completeIfReady(await post('$root/${e['Id']}/answer',{'Position':e['Answered'],'OptionId':o}));
  });
  Future<void> retryCompletion()=>run(()async{final value=exam;if(value!=null)await completeIfReady(value);});
  Future<void> abandon(String id)async{
    if(!active||busy)return;
    final yes=await showMathWorldConfirmation(context,
      title:tr('إلغاء الامتحان','Abandon exam','Examen afbreken'),
      message:tr('لن تستطيع استئناف هذا الامتحان.','This exam cannot be resumed.','Je kunt dit examen niet hervatten.'),
      cancel:tr('إغلاق','Close','Sluiten'),confirm:tr('إلغاء الامتحان','Abandon exam','Examen afbreken'),destructive:true);
    if(yes!=true||!active)return;
    await run(()async{await post('$root/$id/abandon');if(active){setState((){exam=null;chosen=null;request=null;});await reload();}});
  }
  Future<void> removeExam(String id,bool issued)async{
    if(!active||busy)return;
    final yes=await showMathWorldConfirmation(context,
      title:tr('حذف الامتحان','Delete exam','Examen verwijderen'),
      message:issued?tr('سيُزال الامتحان وشهادته من حسابك، ولن يبقى رابط التحقق صالحاً. لن تتأثر بقية إنجازاتك.','The exam and its certificate will be removed from your account and verification will become invalid. Other achievements are unchanged.','Het examen en het certificaat worden uit je account verwijderd en de verificatielink wordt ongeldig. Andere prestaties blijven ongewijzigd.'):tr('سيُزال الامتحان من سجلك دون التأثير على بقية إنجازاتك.','This exam will be removed from your history without affecting other achievements.','Dit examen wordt uit je geschiedenis verwijderd zonder gevolgen voor andere prestaties.'),
      cancel:tr('إغلاق','Close','Sluiten'),confirm:tr('حذف','Delete','Verwijderen'),destructive:true);
    if(yes!=true||!active)return;
    await run(()async{
      await ref.read(apiClientProvider).delete('$root/$id');
      if(active){
        setState((){exam=null;chosen=null;request=null;showHistory=true;history=history.where((h)=>h['Id'].toString()!=id).toList();});
        await reload();
      }
    });
  }
  Future<void> certificate(String id)=>run(()async{
    final exportLang=visualLang;
    final bytes=await prepareMathSuperFile(context,
      message:tr('جارٍ تجهيز الملف…','Preparing file…','Bestand voorbereiden…'),
      prepare:()=>ref.read(apiClientProvider).getBinary('$root/$id/certificate',queryParameters:{'lang':exportLang}),
    );
    if(bytes.length<5||String.fromCharCodes(bytes.take(5))!='%PDF-')throw const FormatException('Invalid PDF');
    if(!active)return;
    final pdf=Uint8List.fromList(bytes);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>CertificatePdfPreview(bytes:pdf,fileName:'MathSuper-exam-$exportLang.pdf',title:tr('معاينة شهادة الامتحان','Exam certificate preview','Examencertificaat bekijken'),arabic:exportLang=='ar',languageCode:exportLang,canUse:()=>active)));
  });
  @override Widget build(BuildContext context){
    final premium=ref.watch(studentPremiumProvider).valueOrNull==true;
    final e=exam,s=setup,q=asMap(e?['CurrentQuestion']);
    final total=e?['Total'],answered=e?['Answered'];
    final progress=premium&&e?['AbandonedAtUtc']==null&&total is num&&total>0&&answered is num?(answered/total).clamp(0.0,1.0).toDouble():null;
    final cats=rows(s?['Categories']);
    final scoped=cats.where((c)=>category==0||c['Id']==category).toList();
    int available(int level)=>scoped.fold<int>(0,(n,c)=>n+(level==0?((c['Count'] as num?)?.toInt()??0):rows(c['DifficultyCounts']).where((d)=>d['Level']==level).fold<int>(0,(sum,d)=>sum+((d['Count'] as num?)?.toInt()??0))));
    final max=available(difficulty);
    final unfinished=hasUnfinished;
    final unfinishedRows=history.where((h)=>h['FinishedAtUtc']==null&&h['AbandonedAtUtc']==null&&h['Id']!=null).toList();
    final historyPages=(historyTotal+AppConstants.pageSize-1)~/AppConstants.pageSize;
    final review=rows(e?['Review']);
    final reviewPages=(review.length+AppConstants.pageSize-1)~/AppConstants.pageSize;
    return Scaffold(appBar:AppBar(actions:[IconButton(onPressed:busy?null:load,icon:const Icon(Icons.refresh))]),
      bottomNavigationBar:e!=null&&e['FinishedAtUtc']==null&&e['AbandonedAtUtc']==null?null:const StudentBrowseNavigation(parentIndex:0),
      body:SafeArea(top:false,child:ListView(padding:AppSpacing.studentPage,children:[
        if(widget.certificatesOnly)
          StudentGridHeader(title:tr('شهادات الامتحانات','Exam certificates','Examencertificaten'),subtitle:tr('شهاداتي الصادرة','My issued certificates','Mijn uitgegeven certificaten'),color:const Color(0xFF514018),accent:AppColors.rewardGold,icon:Icons.workspace_premium_outlined)
        else
          JourneyMissionBanner(title:tr('الامتحانات المخصصة','Custom exams','Aangepaste examens'),subtitle:e?['FinishedAtUtc']!=null?tr('راجع رحلتك وتعلّم من إجاباتك.','Review your journey and learn from your answers.','Bekijk je resultaten en leer van je antwoorden.'):e!=null?tr('ركز على مسألة واحدة في كل خطوة.','Focus on one question at each step.','Focus op één opgave per stap.'):tr('اختر ما تريد اختباره وانطلق نحو إنجاز جديد.','Choose what to explore and begin a new achievement.','Kies wat je wilt oefenen en start een nieuwe uitdaging.'),challenge:false),
        const SizedBox(height:12),
        if(error!=null)Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
        if(busy&&loaded)const Center(child:Padding(padding:EdgeInsets.all(8),child:AppInlineLoader())),
        if(e==null&&!widget.certificatesOnly)...[
          Wrap(spacing:8,runSpacing:8,children:[
            ChoiceChip(label:Text(tr('إنشاء امتحان','New exam','Nieuw examen')),selected:!showHistory,
              onSelected:busy?null:(_)=>setState(()=>showHistory=false)),
            ChoiceChip(label:Text(tr('امتحاناتي','My exams','Mijn examens')),selected:showHistory,
              onSelected:busy?null:(_)=>setState(()=>showHistory=true)),
          ]),
          const SizedBox(height:16),
        ],
        if(!loaded&&error==null)...[
          SizedBox(height:400,child:AppContentSkeleton(count:5,layout:widget.certificatesOnly||showHistory?AppSkeletonLayout.exam:AppSkeletonLayout.generic)),
        ]else ...[
        if(!premium&&!showHistory&&e==null)Card(child:ListTile(leading:const Icon(Icons.workspace_premium_outlined),title:Text(tr('الامتحانات الجديدة لحساب Premium','New exams require Premium','Nieuwe examens vereisen Premium')),onTap:()=>Navigator.pushNamed(context,AppRoutes.premiumBenefits))),
        if(!widget.certificatesOnly&&premium&&e!=null&&e['AbandonedAtUtc']==null)...[
          ExamJourneyPath(phase:e['FinishedAtUtc']!=null?2:1,arabic:ar,progress:e['FinishedAtUtc']==null&&e['Total'] is num&&(e['Total'] as num)>0&&e['Answered'] is num?(e['Answered'] as num)/(e['Total'] as num):null),
          const SizedBox(height:12),
        ],
        if(!widget.certificatesOnly)JourneyMilestone(kind:JourneyMilestoneKind.exam,arabic:ar,scope:e?['Id']?.toString()??'',complete:e?['FinishedAtUtc']!=null&&e?['AbandonedAtUtc']==null,passed:e?['Passed']==true),
        if(e!=null&&e['AbandonedAtUtc']==null)...[
          MobilePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[Expanded(child:Text(name(e,'Title'),style:Theme.of(context).textTheme.titleLarge?.copyWith(color:AppColors.stageForOrder((e['StageId'] as num?)?.toInt()??(asMap(s?['Track'])?['StageId'] as num?)?.toInt()??0),fontWeight:FontWeight.w800))),if(!widget.certificatesOnly&&premium)...[const SizedBox(width:8),SizedBox.square(dimension:56,child:ColoredBox(color:const Color(0xFF392064),child:FittedBox(child:StudentMathScene(kind:StudentMathSceneKind.exam,accent:const Color(0xFFD8B4FE),progress:progress))))]]),
            const SizedBox(height:12),
            if(e['FinishedAtUtc']==null)...[Text("${tr('الأسئلة المجاب عنها','Answered questions','Beantwoorde opgaven')} · ${mathRatio(e['Answered'], e['Total'])}"),const SizedBox(height:8),LearningProgressBar(value:(e['Total'] is num && (e['Total'] as num)>0 && e['Answered'] is num)?((e['Answered'] as num)/(e['Total'] as num)).clamp(0.0,1.0).toDouble():0,height:8)],
          ])),
          const SizedBox(height:20),
          if(e['FinishedAtUtc']!=null)...[
            MobilePanel(borderColor:e['Passed']==true?AppColors.success:Theme.of(context).colorScheme.primary,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(e['Passed']==true?tr('أحسنت! نجحت.','Well done!','Goed gedaan! Geslaagd.'):tr('أحسنت المحاولة! راجع إجاباتك.','Good effort! Review your answers.','Goed geprobeerd! Bekijk je antwoorden.'),style:Theme.of(context).textTheme.titleMedium),
              Text("${mathRatio(e['Score'], e['Total'])} — ${e['Passed']==true?tr('ناجح','Passed','Geslaagd'):tr('لم تجتز','Not passed','Niet geslaagd')}",style:Theme.of(context).textTheme.headlineSmall),
              if(!widget.certificatesOnly)TextButton(onPressed:()=>Navigator.pushNamed(context,AppRoutes.premiumReport),child:Text(tr('تابع رحلتك','Continue your journey','Ga verder met je leerpad'))),
            ])),
            ExamCertificateActions(
              showCertificate:e['CertificateIssued']==true,
              certificateLabel:tr('معاينة الشهادة','Preview certificate','Certificaat bekijken'),deleteLabel:tr('حذف الامتحان','Delete exam','Examen verwijderen'),
              onCertificate:busy?null:()=>certificate(e['Id'].toString()),
              onDelete:busy?null:()=>removeExam(e['Id'].toString(),e['CertificateIssued']==true),
            ),
            Text(tr('مراجعة الإجابات','Review answers','Antwoorden bekijken')),
            for(final r in review.skip((reviewPage-1)*AppConstants.pageSize).take(AppConstants.pageSize))Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
              RichMathText(text:name(asMap(r['Question'])??{},'QuestionText')),
              if(asMap(r['Question'])?['Id'] is int) OriginalProblemVisual(visual:ProblemVisual.parse(asMap(r['Question'])?['QuestionVisual'],scope:'question',languageCode:visualLang,problemId:asMap(r['Question'])!['Id'] as int),problemId:asMap(r['Question'])!['Id'] as int,scope:'question',isArabic:ar),
              for(final o in rows(asMap(r['Question'])?['Options']))ListTile(title:RichMathText(text:o['LatexCode'].toString(),assumeMath:true),
                leading:Icon(o['Id']==r['CorrectOptionId']?Icons.check_circle:o['Id']==r['SelectedOptionId']?Icons.cancel:Icons.circle_outlined,color:o['Id']==r['CorrectOptionId']?AppColors.success:o['Id']==r['SelectedOptionId']?Theme.of(context).colorScheme.error:null),
                trailing:o['Id']==r['SelectedOptionId']?Text(tr('إجابتك','Your answer','Jouw antwoord')):null),
            ]))),
            if(reviewPages>1)MathWorldPagination(page:reviewPage,pageCount:reviewPages,arabic:ar,onChanged:(p)=>setState(()=>reviewPage=p)),
            TextButton(onPressed:()=>setState(()=>exam=null),child:Text(tr('العودة','Back','Terug'))),
          ]else...[

            if(q!=null)...[
              MobilePanel(child:RichMathText(text:name(q,'QuestionText'))),
              if(q['Id'] is int) OriginalProblemVisual(visual:ProblemVisual.parse(q['QuestionVisual'],scope:'question',languageCode:visualLang,problemId:q['Id'] as int),problemId:q['Id'] as int,scope:'question',isArabic:ar),
              const SizedBox(height:16),
              for(final o in rows(q['Options']))Padding(
                padding:const EdgeInsets.only(bottom:8),
                child:Material(
                  color:chosen==o['Id']
                    ? Color.alphaBlend(Theme.of(context).colorScheme.primary.withValues(alpha:.10),Theme.of(context).colorScheme.surface)
                    : Theme.of(context).colorScheme.surface,
                  shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(AppRadius.md),
                    side:BorderSide(color:chosen==o['Id']?Theme.of(context).colorScheme.primary:Theme.of(context).colorScheme.outlineVariant,width:chosen==o['Id']?2:1)),
                  clipBehavior:Clip.antiAlias,
                  child:ListTile(selected:chosen==o['Id'],leading:Icon(chosen==o['Id']?Icons.radio_button_checked:Icons.radio_button_unchecked),
                    title:RichMathText(text:o['LatexCode'].toString(),assumeMath:true),
                    onTap:busy?null:()=>setState(()=>chosen=(o['Id'] as num).toInt())),
                ),
              ),
              const SizedBox(height:16),
              FilledButton(onPressed:busy||chosen==null||!premium?null:answer,child:Text(tr('إرسال الإجابة','Submit answer','Antwoord versturen'))),
            ],
            if(e['Answered']==e['Total'])...[
              if(busy)Text(tr('جاري تصحيح الامتحان…','Grading exam…','Examen nakijken…'))
              else if(error!=null)OutlinedButton(onPressed:retryCompletion,child:Text(tr('إعادة محاولة الاتصال','Retry connection','Opnieuw verbinden'))),
            ],
            const SizedBox(height:12),
            TextButton(onPressed:busy?null:()=>abandon(e['Id'].toString()),child:Text(tr('إلغاء الامتحان','Abandon exam','Examen afbreken'))),
          ],
        ]else if(!showHistory&&premium&&unfinished)...[
          MobilePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Icon(Icons.play_circle_outline_rounded,size:42,color:Theme.of(context).colorScheme.primary),
            const SizedBox(height:8),
            Text(tr('نكمل؟','Ready to continue?','Verdergaan?'),textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleMedium),
            const SizedBox(height:10),
            FilledButton(key:const ValueKey('exam-resume-primary'),onPressed:busy?null:unfinishedRows.length==1?()=>open(unfinishedRows.single['Id'].toString()):()=>setState(()=>showHistory=true),child:Text(tr('استئناف الامتحان السابق','Resume previous exam','Vorig examen hervatten'))),
            TextButton(key:const ValueKey('exam-resume-recovery'),onPressed:busy?null:unfinishedRows.length==1?()=>abandon(unfinishedRows.single['Id'].toString()):()=>setState(()=>showHistory=true),child:Text(unfinishedRows.length==1?tr('إلغاء الامتحان السابق','Abandon previous exam','Vorig examen afbreken'):tr('إدارة الامتحان السابق','Manage previous exam','Vorig examen beheren'))),
          ])),
        ]else if(!showHistory&&premium&&s!=null)...[
          MobilePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Row(children:[Expanded(child:Text(name(asMap(s['Track'])??{},'Name'),style:Theme.of(context).textTheme.titleMedium)),const SizedBox(width:8),SizedBox.square(dimension:56,child:ColoredBox(color:const Color(0xFF392064),child:FittedBox(child:StudentMathScene(kind:StudentMathSceneKind.exam,accent:const Color(0xFFD8B4FE),progress:progress))))]),
          const SizedBox(height:10),
          DropdownButtonFormField<int>(initialValue:category,isExpanded:true,decoration:InputDecoration(labelText:tr('نطاق الامتحان','Exam scope','Examenbereik')),items:[
            DropdownMenuItem(value:0,child:Text(tr('الصف الكامل','Entire grade','Volledig leerjaar'))),
            for(final c in cats)DropdownMenuItem(value:(c['Id'] as num).toInt(),child:Text(name(c,'Name'),overflow:TextOverflow.ellipsis)),
          ],onChanged:busy?null:(v)=>setState((){category=v??0;request=null;})),
          const SizedBox(height:12),
          DropdownButtonFormField<int>(initialValue:count,decoration:InputDecoration(labelText:tr('عدد الأسئلة','Questions','Aantal opgaven')),items:[for(final n in [5,10,15,20])DropdownMenuItem(value:n,enabled:n<=max,child:Text('$n'))],onChanged:busy?null:(v)=>setState((){count=v??10;request=null;})),
          const SizedBox(height:12),
          ExpansionTile(tilePadding:EdgeInsets.zero,childrenPadding:const EdgeInsets.only(bottom:8),
            initiallyExpanded:difficulty!=0,
            title:Text(tr('خيارات إضافية','More options','Meer opties')),
            subtitle:difficulty==0?null:Text('${tr('المستوى','Level','Niveau')} $difficulty'),
            children:[
          DropdownButtonFormField<int>(initialValue:difficulty,isExpanded:true,decoration:InputDecoration(labelText:tr('مستوى الصعوبة (اختياري)','Difficulty (optional)','Moeilijkheidsgraad (optioneel)')),items:[
                DropdownMenuItem(value:0,child:Text(tr('جميع المستويات','All levels','Alle niveaus'))),
                for(final level in [1,2,3,4,5])DropdownMenuItem(value:level,enabled:available(level)>0,child:Text('${tr('المستوى','Level','Niveau')} $level')),
              ],onChanged:busy?null:(v)=>setState((){difficulty=v??0;request=null;})),
              Text(tr('مستويات الصعوبة مراجَعة.','Only reviewed levels are used.','Alleen gecontroleerde niveaus worden gebruikt.'),style:Theme.of(context).textTheme.bodySmall),
              const SizedBox(height:12),

              Text("${tr('حد النجاح','Pass threshold','Slaaggrens')}: ${s['PassPercent']}%"),
            ]),
          const SizedBox(height:8),
          FilledButton(key:const ValueKey('exam-start-primary'),onPressed:busy||unfinished||count>max?null:start,style:FilledButton.styleFrom(minimumSize:const Size(0,48)),child:Text(tr('ابدأ الامتحان','Start exam','Examen starten'))),
          ])),
        ],
        if(e==null&&showHistory)...[
        if(!widget.certificatesOnly)...[MobileSectionTitle(title:tr('امتحاناتي وشهاداتي','My exams and certificates','Mijn examens en certificaten')),const SizedBox(height:12)],
        for(final h in history)Padding(padding:const EdgeInsets.only(bottom:8),child:MobilePanel(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(name(h,'Title'),style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700)),
          const SizedBox(height:4),
          Text(h['FinishedAtUtc']!=null?mathRatio(h['Score'], h['Total']):h['AbandonedAtUtc']!=null?tr('ملغى','Abandoned','Afgebroken'):tr('قيد التنفيذ','In progress','Bezig'),style:Theme.of(context).textTheme.bodySmall),
          const SizedBox(height:8),
          Wrap(children:[
            if(!widget.certificatesOnly&&h['AbandonedAtUtc']==null&&(premium||h['FinishedAtUtc']!=null))TextButton(onPressed:busy?null:()=>open(h['Id'].toString()),child:Text(h['FinishedAtUtc']!=null?tr('النتيجة','Result','Resultaat'):tr('استئناف','Resume','Hervatten'))),
            if(!widget.certificatesOnly&&h['FinishedAtUtc']==null&&h['AbandonedAtUtc']==null)TextButton(onPressed:busy?null:()=>abandon(h['Id'].toString()),child:Text(tr('إلغاء','Abandon','Afbreken'))),
          ]),
          if(h['CertificateIssued']==true||h['FinishedAtUtc']!=null||h['AbandonedAtUtc']!=null)
            ExamCertificateActions(
              showCertificate:h['CertificateIssued']==true,
              showDelete:h['FinishedAtUtc']!=null||h['AbandonedAtUtc']!=null,
              certificateLabel:tr('الشهادة','Certificate','Certificaat'),deleteLabel:tr('حذف','Delete','Verwijderen'),
              onCertificate:busy?null:()=>certificate(h['Id'].toString()),
              onDelete:busy?null:()=>removeExam(h['Id'].toString(),h['CertificateIssued']==true),
            ),
        ]))),
        if(historyPages>1)MathWorldPagination(page:historyPage,pageCount:historyPages,arabic:ar,onChanged:(p){if(!busy)run(()=>reload(refresh:false,page:p));}),
        if(loaded&&error==null&&history.isEmpty)AppEmptyView(icon:Icons.history_rounded,title:widget.certificatesOnly?tr('لم تصدر شهادات بعد','No certificates issued yet','Nog geen certificaten uitgegeven'):tr('لا توجد امتحانات سابقة','No previous exams','Geen eerdere examens')),
        ],
        ],
      ])),
    );
  }
}
