import 'package:flutter/material.dart';
import '../config/design_tokens.dart';
import 'mobile_section.dart';

/// Mirrors the web benefits catalogue; these descriptions never grant access.
class PlanFeature {
  final String id, ar, en;
  final IconData icon;
  const PlanFeature(this.id,this.ar,this.en,this.icon);
  String label(bool arabic)=>arabic?ar:en;
}

const freePlanFeatures = [
  PlanFeature('topics','فئتان مفتوحتان من كل مرحلة','Two unlocked categories per stage',Icons.lock_open_rounded),
  PlanFeature('practice','حل عدد غير محدود من المسائل المتاحة','Unlimited problems in your open categories',Icons.functions_rounded),
  PlanFeature('progress','الاحتفاظ بالنقاط والتقدم في كل مرحلة','Stage points and progress are preserved',Icons.insights_outlined),
];

const _premiumPlanFeatures = [
  PlanFeature('practice','حل عدد غير محدود من المسائل في جميع الفئات','Unlimited problems in all categories',Icons.functions_rounded),
  PlanFeature('topics','فتح جميع فئات الصف أو المساق الحالي','Unlock all topics in the selected grade or course',Icons.lock_open_rounded),
  PlanFeature('hints','تلميحات متدرجة تساعد على حل المسائل','Progressive hints to help solve problems',Icons.lightbulb_outline),
  PlanFeature('documents','تحميل السؤال وطريقة الحل بصيغتي PDF وWord بعد الإجابة الصحيحة','Download the question and solution as PDF and Word after a correct answer',Icons.file_download_outlined),
  PlanFeature('analytics','تقارير وإحصائيات شخصية مع تصدير PDF وExcel','Personal analytics with PDF and Excel reports',Icons.insights_outlined),
  PlanFeature('challenge','تحدٍ يومي تفاعلي حتى خمس مسائل متتالية','Sequential daily challenge with up to five questions',Icons.emoji_events_outlined),
  PlanFeature('exams','امتحانات مخصصة وشهادة عند الاجتياز','Custom exams with a certificate on passing',Icons.school_outlined),
  PlanFeature('adfree','بدون إعلانات ضمن MathSuper','Ad-free MathSuper',Icons.shield_outlined),
];

List<PlanFeature> premiumPlanFeatures({required bool examsEnabled}) =>
  _premiumPlanFeatures.where((feature)=>feature.id!='exams'||examsEnabled).toList(growable:false);

class AtlasPlanComparison extends StatelessWidget {
  final bool arabic, premium, examsEnabled;
  const AtlasPlanComparison({super.key,required this.arabic,required this.premium,required this.examsEnabled});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    _tier(context,title:'Free',selected:!premium,features:freePlanFeatures),
    const SizedBox(height:12),
    _tier(context,title:'Premium',selected:premium,features:premiumPlanFeatures(examsEnabled:examsEnabled)),
  ]);

  Widget _tier(BuildContext context,{required String title,required bool selected,required List<PlanFeature> features}){
    final theme=Theme.of(context), scheme=theme.colorScheme;
    final accent=title=='Premium'
      ? (theme.brightness==Brightness.dark?AppColors.rewardGoldBright:AppColors.rewardGoldInk)
      : scheme.primary;
    final iconAccent=title=='Premium'?AppColors.pointsGold(context):scheme.primary;
    return MobilePanel(padding:EdgeInsets.zero,borderColor:selected?accent:scheme.outlineVariant,
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[
            Icon(title=='Premium'?Icons.workspace_premium_rounded:Icons.school_outlined,color:iconAccent,size:26),
            const SizedBox(width:8),
            Expanded(child:Text(title,style:theme.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w900))),
          ]),
          if(selected)...[
            const SizedBox(height:6),
            Row(children:[Icon(Icons.check_circle_outline,color:iconAccent,size:18),const SizedBox(width:6),
              Expanded(child:Text(arabic?'خطتك الحالية':'Current plan',style:theme.textTheme.labelLarge?.copyWith(color:accent,fontWeight:FontWeight.w700)))]),
          ],
        ])),
        for(final feature in features)...[
          Divider(height:1,color:scheme.outlineVariant),
          Padding(padding:const EdgeInsets.symmetric(horizontal:14,vertical:10),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Icon(feature.icon,size:20,color:feature.id=='challenge'?scheme.error:iconAccent),
            const SizedBox(width:10),
            Expanded(child:Text(feature.label(arabic),style:theme.textTheme.bodyMedium)),
          ])),
        ],
      ]));
  }
}
