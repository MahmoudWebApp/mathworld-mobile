import 'package:flutter/material.dart';
import '../models/problem_visual.dart';

class OriginalProblemVisual extends StatelessWidget {
  const OriginalProblemVisual({super.key,required this.visual,required this.problemId,required this.scope,required this.isArabic});
  final ProblemVisual? visual;
  final int problemId;
  final String scope;
  final bool isArabic;
  @override
  Widget build(BuildContext context) {
    final v=visual;
    final language = isArabic ? 'ar' : (Localizations.maybeLocaleOf(context)?.languageCode == 'nl' ? 'nl' : 'en');
    if(v==null || v.problemId!=problemId || v.scope!=scope || v.locale!=language)return const SizedBox.shrink();
    return Padding(padding:const EdgeInsets.symmetric(vertical:12),child:Semantics(
      image:true,label:v.altText,excludeSemantics:true,
      child:Container(decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(12),
        border:Border.all(color:Theme.of(context).colorScheme.outlineVariant)),padding:const EdgeInsets.all(8),
        child:Image.memory(v.png,fit:BoxFit.contain,width:double.infinity,
          errorBuilder:(_,__,___)=>const SizedBox.shrink()))));
  }
}
