import 'package:flutter/material.dart';
import '../config/app_routes.dart';
import '../services/premium_api_service.dart';
import 'rich_math_text.dart';
import '../utils/locale_text.dart';

/// The server controls both entitlement and progression. No solution preview.
class PremiumHintPanel extends StatefulWidget {
  final int problemId;
  final int? practiceScopeId;
  final String? practiceCycleVersion;
  final PremiumApiService service;
  final bool isArabic;
  const PremiumHintPanel({super.key,required this.problemId,this.practiceScopeId,this.practiceCycleVersion,required this.service,required this.isArabic});
  @override State<PremiumHintPanel> createState()=>_PremiumHintPanelState();
}
class _PremiumHintPanelState extends State<PremiumHintPanel>{
  StudentEntitlement? _entitlement;
  ProblemHints? _hints;
  bool _loading=true;
  bool _error=false;
  int _generation=0;
  @override void initState(){super.initState();_load();}
  @override void didUpdateWidget(covariant PremiumHintPanel oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.problemId!=widget.problemId||oldWidget.isArabic!=widget.isArabic||oldWidget.practiceScopeId!=widget.practiceScopeId||oldWidget.practiceCycleVersion!=widget.practiceCycleVersion){_load();}
  }
  Future<void> _load({int? level}) async{
    if(level!=null&&_loading)return;
    final generation=++_generation;
    setState((){_loading=true;_error=false;if(level==null){_entitlement=null;_hints=null;}});
    try{
      // The reveal endpoint validates entitlement itself. Avoid an extra GET
      // for each hint, but revalidate entitlement on initial load/recovery.
      final entitlement=level!=null&&_entitlement!=null
          ?_entitlement!:await widget.service.getEntitlement();
      if(!mounted||generation!=_generation)return;
      final hints=entitlement.isPremium?await widget.service.getHints(widget.problemId,level:level,practiceScopeId:widget.practiceScopeId,practiceCycleVersion:widget.practiceCycleVersion):null;
      if(!mounted||generation!=_generation)return;
      setState((){_entitlement=entitlement;_hints=hints?.problemId==widget.problemId?hints:null;});
    }catch(_){if(mounted&&generation==_generation)setState(()=>_error=true);}
    finally{if(mounted&&generation==_generation)setState(()=>_loading=false);}
  }
  @override Widget build(BuildContext context){
    final ar=widget.isArabic;
    final lang = ar ? 'ar' : (Localizations.maybeLocaleOf(context)?.languageCode == 'nl' ? 'nl' : 'en');
    final hints=_hints;
    return Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(pickLocaleText(lang,'تلميحات تساعدك على الحل','Hints to help you solve','Hints om je te helpen oplossen'),style:Theme.of(context).textTheme.titleMedium),
      if(_loading)const LinearProgressIndicator(),
      if(_error)TextButton(onPressed:_loading?null:()=>_load(),child:Text(pickLocaleText(lang,'تعذّر تحميل التلميحات. إعادة المحاولة','Could not load hints. Retry','Kan hints niet laden. Opnieuw proberen'))),
      if(_entitlement?.isPremium==false)OutlinedButton.icon(onPressed:()=>Navigator.pushNamed(context,AppRoutes.premiumBenefits),icon:const Icon(Icons.lock_outline),label:Text(pickLocaleText(lang,'تلميحات Premium','Premium hints','Premium-hints'))),
      if(hints!=null)...[
        if(!hints.available)Text(pickLocaleText(lang,'لا توجد تلميحات لهذه المسألة بعد.','Hints are not yet available for this problem.','Er zijn nog geen hints beschikbaar voor deze opgave.')),
        for(var i=0;i<hints.hints.length;i++)...[
          const SizedBox(height:8),Text('${pickLocaleText(lang,'التلميح','Hint','Hint')} ${i+1}',style:Theme.of(context).textTheme.titleSmall),
          RichMathText(text:hints.hints[i],isArabic:ar),
        ],
        if(hints.available&&hints.revealedCount<hints.hintCount)OutlinedButton(onPressed:_loading||_error?null:()=>_load(level:hints.revealedCount+1),child:Text('${pickLocaleText(lang,'عرض التلميح','Reveal hint','Toon hint')} ${hints.revealedCount+1}')),
      ],
      const SizedBox(height:8),
      Text(pickLocaleText(lang,'الإجابة وطريقة الحل تظهران بعد الحل الصحيح لجميع الطلاب.','The answer and solution appear after a correct solve for all learners.','Het antwoord en de uitwerking verschijnen na een goed antwoord voor alle leerlingen.'),style:Theme.of(context).textTheme.bodySmall),
    ])));
  }
}
