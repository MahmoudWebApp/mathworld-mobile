import '../../widgets/certificate_pdf_preview.dart';
import 'dart:async';
import 'dart:typed_data';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../widgets/student_grid_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/learning_journey.dart';
import '../../providers/auth_provider.dart';
import '../../providers/learning_journey_provider.dart';
import '../../providers/repositories_provider.dart';
import '../../providers/stage_category_access_provider.dart';
import '../../core/network/api_envelope.dart';
import '../../services/learning_session_api.dart';
import '../../config/design_tokens.dart';
import '../../widgets/mobile_section.dart';
import '../../widgets/app_states.dart';
import '../../widgets/mathsuper_file_progress.dart';
import '../../widgets/mathworld_pagination.dart';
import '../../config/constants.dart';
import '../premium/custom_exams_screen.dart';
import '../../utils/locale_text.dart';

final certificateListProvider=FutureProvider.autoDispose.family<Map<String,dynamic>,({int owner,int page})>((ref,key) async{
  final actor=ref.watch(studentReadScopeProvider).id;
  ref.watch(learningJourneyProvider.select((value)=>value.valueOrNull?.trackId));
  if(actor!=key.owner)return {};
  final lease=ref.keepAlive();
  final expiry=Timer(const Duration(seconds:60),lease.close);
  ref.onDispose(expiry.cancel);
  try {
    final response=await ref.watch(apiClientProvider).get('/users/certificates',queryParameters:{'page':key.page,'pageSize':AppConstants.pageSize});
    final data=ApiEnvelope.map(response.data);
    if(data['Total'] is! num||data['PageSize']!=AppConstants.pageSize||sessionRows(data['Items']).length>AppConstants.pageSize)throw const FormatException('Invalid certificate page');
    return data;
  } catch (_) {lease.close();rethrow;}
});

/// Fetch only when the summary scrolls into view. Share the same account-scoped
/// request with the full certificate screen.
class CertificateHomeSummary extends ConsumerWidget {
  final LearningJourney? journey;
  final bool examsEnabled;
  final bool loadSummary;
  const CertificateHomeSummary({super.key,this.journey,this.examsEnabled=false,this.loadSummary=true});
  @override Widget build(BuildContext context,WidgetRef ref){
    final lang=context.locale.languageCode;
    final owner=ref.watch(authProvider.select((s)=>s.user?.id));
    if(owner==null)return const SizedBox.shrink();
    final learningEnabled=journey?.certificatesEnabled==true;
    final learning=learningEnabled&&loadSummary?ref.watch(certificateListProvider((owner:owner,page:1))):null;
    final exams=examsEnabled&&loadSummary?ref.watch(customExamHistoryProvider((owner:owner,page:1,certificatesOnly:true))):null;
    final learningData=learning?.isLoading==true?null:learning?.valueOrNull;
    final examData=exams?.isLoading==true?null:exams?.valueOrNull;
    final learningItems=sessionRows(learningData?['Items']);
    final examHistory=rows(examData?['Items']);
    final total=sessionInt(learningData?['Total'])+sessionInt(examData?['Total']);
    final examItems=examHistory.where((x)=>x['CertificateIssued']==true).toList();
    final items=[for(final x in learningItems)(title:pickLocalizedField(lang,ar:sessionText(x,'TitleAr'),en:sessionText(x,'TitleEn'),nl:sessionText(x,'TitleNl')),date:DateTime.tryParse(sessionText(x,'IssuedAtUtc'))),for(final x in examItems)(title:pickLocalizedField(lang,ar:sessionText(x,'TitleAr'),en:sessionText(x,'TitleEn'),nl:sessionText(x,'TitleNl')),date:DateTime.tryParse(sessionText(x,'FinishedAtUtc')))];
    items.sort((a,b)=>(b.date??DateTime.fromMillisecondsSinceEpoch(0)).compareTo(a.date??DateTime.fromMillisecondsSinceEpoch(0)));
    final pending=(learningEnabled&&learningData==null)||(examsEnabled&&examData==null);
    final failed=learning?.hasError==true||exams?.hasError==true;
    final summary=!loadSummary?pickLocaleText(lang,'عرض الشهادات','View certificates','Certificaten bekijken'):pending?(failed?pickLocaleText(lang,'تعذّر تحميل الملخص','Summary unavailable','Overzicht niet beschikbaar'):pickLocaleText(lang,'جارٍ تحميل الشهادات…','Loading certificates…','Certificaten laden…'))
      :items.isEmpty?pickLocaleText(lang,'لم تصدر شهادات بعد','No certificates yet','Nog geen certificaten')
      :'$total ${pickLocaleText(lang,'شهادة','certificates','certificaten')} · ${items.first.title}';
    return MobilePanel(padding:EdgeInsets.zero,child:MobileActionRow(
      icon:Icons.workspace_premium_rounded,color:AppColors.pointsGold(context),
      title:pickLocaleText(lang,'شهاداتي','My certificates','Mijn certificaten'),subtitle:summary,
      onTap:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>learningEnabled?CertificatesScreen(journey:journey!,showExams:examsEnabled):const CustomExamsScreen(certificatesOnly:true))),
    ));
  }
}

class CertificatesScreen extends ConsumerStatefulWidget {
  final LearningJourney journey;
  final bool showExams;
  const CertificatesScreen({super.key,required this.journey,this.showExams=false});
  @override ConsumerState<CertificatesScreen> createState()=>_CertificatesScreenState();
}
class _CertificatesScreenState extends ConsumerState<CertificatesScreen>{
  static const _root='/users/certificates';
  Map<String,dynamic>? _list,_eligibility;
  int? _choice;
  int _page=1;
  bool _busy=true,_checking=false,_error=false,_preparingPdf=false;
  String? _notice;
  late final int? _owner;
  bool get _sameOwner=>_owner!=null&&ref.read(authProvider).user?.id==_owner;
  String get lang=>context.locale.languageCode;
  bool get ar=>lang=='ar';
  String tr(String a,String e,String n)=>pickLocaleText(lang,a,e,n);
  @override void initState(){super.initState();_owner=ref.read(authProvider).user?.id;_load();}
  Future<void> _load({bool refresh=false,int? page}) async{
    if(!mounted||!_sameOwner)return;
    setState((){_busy=true;_error=false;});
    try{
      final target=page??_page;
      final provider=certificateListProvider((owner:_owner!,page:target));
      if(refresh)ref.invalidate(certificateListProvider);
      final data=await ref.read(provider.future);
      if(mounted&&_sameOwner)setState((){_list=data;_page=target;});
    }catch(_){if(mounted&&_sameOwner)setState(()=>_error=true);}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  Map<String,dynamic> get _scope=>{
    'StageId':widget.journey.stageId,
    if(widget.journey.trackId!=null)'TrackId':widget.journey.trackId,
    if(_choice!=null&&_choice!=0)'CategoryId':_choice,
  };
  Future<void> _check(int? choice) async{
    if(!_sameOwner||_busy||_checking)return;
    setState((){_choice=choice;_eligibility=null;_notice=null;_error=false;_checking=choice!=null;});
    if(choice==null)return;
    try{
      final r=await ref.read(apiClientProvider).get('$_root/eligibility',queryParameters:{
        'stageId':widget.journey.stageId,if(widget.journey.trackId!=null)'trackId':widget.journey.trackId,
        if(choice!=0)'categoryId':choice});
      if(mounted&&_sameOwner&&_choice==choice)setState(()=>_eligibility=ApiEnvelope.map(r.data));
    }catch(_){if(mounted&&_sameOwner)setState(()=>_error=true);}
    finally{if(mounted)setState(()=>_checking=false);}
  }
  Future<void> _issue() async{
    if(!_sameOwner||_busy||_checking||_eligibility?['Eligible']!=true)return;
    setState((){_busy=true;_error=false;_notice=null;});
    try{
      await ref.read(apiClientProvider).post('$_root/issue',data:_scope);
      if(!mounted||!_sameOwner)return;
      setState((){_choice=null;_eligibility=null;_notice=tr('تم إصدار الشهادة وحفظها.','Certificate issued and saved.','Certificaat uitgegeven en opgeslagen.');});
      await _load(refresh:true,page:1);
    }catch(_){if(mounted&&_sameOwner)setState((){_error=true;_eligibility=null;});}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  Future<void> _preview(Map<String,dynamic> cert) async{
    final exportLang=lang=='nl'?'nl':(ar?'ar':'en');
    if(_busy||!_sameOwner)return;
    final id=sessionText(cert,'Id');
    if(!RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(id))return;
    setState((){_busy=true;_error=false;_preparingPdf=true;});
    try{
      final bytes=await prepareMathSuperFile(context,
        message:tr('جارٍ تجهيز الملف…','Preparing file…','Bestand voorbereiden…'),
        prepare:()=>ref.read(apiClientProvider).getBinary('$_root/$id/pdf',queryParameters:{'lang':exportLang}),
      );
      if(bytes.length<5||String.fromCharCodes(bytes.take(5))!='%PDF-')throw const FormatException('Invalid PDF');
      if(!mounted||!_sameOwner)return;
      final pdf=Uint8List.fromList(bytes);
      setState(()=>_preparingPdf=false);
      await Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>CertificatePdfPreview(bytes:pdf,fileName:'mathsuper-certificate-$id-$exportLang.pdf',title:tr('معاينة الشهادة','Certificate preview','Certificaatvoorbeeld'),arabic:exportLang=='ar',languageCode:exportLang,canUse:()=>mounted&&_sameOwner)));
    }catch(_){if(mounted&&_sameOwner)setState(()=>_error=true);}
    finally{if(mounted)setState((){_busy=false;_preparingPdf=false;});}
  }
  @override Widget build(BuildContext context){
    final user=ref.watch(authProvider.select((s)=>s.user));
    if(user?.id!=_owner||user?.role!='Student')return Scaffold(appBar:AppBar(),body:Center(child:Text(tr('سجّل الدخول مجدداً','Sign in again','Log opnieuw in'))));
    final premium=ref.watch(studentPremiumProvider).valueOrNull==true;
    final j=widget.journey;
    final categories=j.categories.where((c)=>c.accessVerified&&!c.isLocked&&c.totalProblems>=5).toList();
    final items=sessionRows(_list?['Items']);
    final pages=(sessionInt(_list?['Total'])+AppConstants.pageSize-1)~/AppConstants.pageSize;
    final e=_eligibility;
    return Scaffold(appBar:AppBar(),body:SafeArea(top:false,child:ListView(padding:AppSpacing.studentPage,children:[
      StudentGridHeader(title:tr('شهاداتي التعليمية','My learning certificates','Mijn leercertificaten'),kicker:tr('سجل الإنجاز الأكاديمي','Academic record','Studieresultaten'),color:const Color(0xFF514018),accent:AppColors.rewardGold,icon:Icons.workspace_premium_outlined,meta:Text('${tr('الشهادات الصادرة','Issued certificates','Uitgegeven certificaten')} · ${_list==null?'—':'${sessionInt(_list?['Total'])}'}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800))),
      const SizedBox(height:16),
      if((_busy&&_list!=null&&!_preparingPdf)||_checking)const LinearProgressIndicator(),
      if(_error)Card(child:ListTile(title:Text(tr('تعذّر إكمال الطلب. أعد المحاولة.','Request failed. Please retry.','Verzoek mislukt. Probeer opnieuw.')),trailing:IconButton(onPressed:_busy||_checking?null:() async{await _load(refresh:true);if(mounted&&_choice!=null)await _check(_choice);},icon:const Icon(Icons.refresh)))),
      if(_notice!=null)Text(_notice!),
      if(widget.showExams)MobilePanel(padding:EdgeInsets.zero,child:MobileActionRow(icon:Icons.school_outlined,color:AppColors.pointsGold(context),title:tr('شهادات الامتحانات','Exam certificates','Examencertificaten'),onTap:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>const CustomExamsScreen(certificatesOnly:true))))),
      const SizedBox(height:16),
      if(_list?['IssuanceEnabled']==true&&premium)MobilePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text(tr('استحقاق شهادة جديدة','New certificate eligibility','Geschiktheid voor nieuw certificaat'),style:Theme.of(context).textTheme.titleMedium),
        Text(tr('أكمل جميع مسائل النطاق المعتمد وأثبت الحل المستقل في كل مهارة.','Complete every problem in the approved scope and demonstrate independent solving in every skill.','Voltooi alle opgaven binnen het goedgekeurde bereik en toon zelfstandig oplossen in elke vaardigheid.')),
        const SizedBox(height:12),
        DropdownButtonFormField<int>(key:ValueKey(_choice),isExpanded:true,initialValue:_choice,decoration:InputDecoration(labelText:tr('اختر النطاق','Choose scope','Kies bereik')),onChanged:_busy||_checking?null:_check,items:[
          if(j.trackId!=null)DropdownMenuItem(value:0,child:Text(tr('الصف أو المساق الكامل','Entire grade or course','Volledig leerjaar of cursus'))),
          for(final c in categories)DropdownMenuItem(value:c.categoryId,child:Text(c.getName(lang),overflow:TextOverflow.ellipsis)),
        ]),
        if(e!=null)...[
          Text('${tr('المسائل المكتملة','Completed problems','Voltooide opgaven')}: ${sessionInt(e['SolvedProblems'])} / ${sessionInt(e['TotalProblems'])}'),
          Text('${tr('المهارات المستقلة','Independent skills','Zelfstandige vaardigheden')}: ${sessionInt(e['IndependentSkills'])} / ${sessionInt(e['RequiredSkills'])}'),
          if(e['CatalogReady']!=true)Text(tr('محتوى هذا النطاق لم يستوف شروط إصدار الشهادة.','This scope has not met certificate catalog requirements.','Dit bereik voldoet nog niet aan de vereisten voor certificaten.')),
          FilledButton(onPressed:_busy||_checking||e['Eligible']!=true?null:_issue,child:Text(tr('إصدار الشهادة','Issue certificate','Certificaat uitgeven'))),
        ],
      ])),
      const SizedBox(height:12),Text(tr('الشهادات الصادرة','Issued certificates','Uitgegeven certificaten'),style:Theme.of(context).textTheme.titleMedium),
      if(_busy&&_list==null)const SizedBox(height:400,child:AppContentSkeleton(count:5,layout:AppSkeletonLayout.certificate)),
      if(_list!=null&&items.isEmpty)Padding(padding:const EdgeInsets.all(12),child:Text(tr('لم تصدر لك شهادات بعد.','No certificates issued yet.','Nog geen certificaten uitgegeven.'))),
      for(final c in items)Padding(padding:const EdgeInsets.only(top:16),child:MobilePanel(borderColor:AppColors.rewardGoldInk.withValues(alpha:.35),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        ListTile(contentPadding:EdgeInsets.zero,leading:const MobileMedal(icon:Icons.workspace_premium_rounded,earned:true,size:40),title:Text(pickLocalizedField(lang,ar:sessionText(c,'TitleAr'),en:sessionText(c,'TitleEn'),nl:sessionText(c,'TitleNl'))),subtitle:Text(sessionText(c,'StudentName'))),
        Text(sessionText(c,'IssuedAtUtc').split('T').first),
        const SizedBox(height:8),
        Text(tr('رمز التحقق','Verification code','Verificatiecode'),style:Theme.of(context).textTheme.labelSmall),
        SelectableText(sessionText(c,'VerificationCode'),style:Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height:8),
        Wrap(spacing:8,children:[
          FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:const Color(0xFFB91C1C),foregroundColor:Colors.white,minimumSize:const Size(0,44),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12))),onPressed:_busy?null:()=>_preview(c),icon:const Icon(Icons.picture_as_pdf_outlined),label:Text(tr('معاينة الشهادة PDF','Preview certificate PDF','Certificaat bekijken (PDF)'))),
        ]),
      ]))),
      if(pages>1)Padding(padding:const EdgeInsets.symmetric(vertical:16),child:MathWorldPagination(page:_page,pageCount:pages,arabic:ar,onChanged:(p){if(!_busy&&!_checking)_load(page:p);})),
    ])));
  }
}
