import 'package:flutter/material.dart';
import '../config/design_tokens.dart';

/// Data-first metric ledger. Values remain authoritative and unknown is distinct
/// from zero. The compact layout preserves long localized labels.
class AtlasReportMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accent;
  final bool compact;
  const AtlasReportMetric({super.key,required this.label,required this.value,
    required this.icon,required this.accent,required this.compact});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final caption = Text(label,style:theme.textTheme.bodySmall);
    final number = Text(value,textAlign:compact?TextAlign.end:TextAlign.start,
      style:theme.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800,color:scheme.onSurface));
    return DecoratedBox(
      decoration: BoxDecoration(color:scheme.surface,
        borderRadius:BorderRadius.circular(AppRadius.sm),
        border:Border.all(color:scheme.outlineVariant)),
      child: Padding(padding:const EdgeInsets.all(12),
        child: compact
          ? Row(children:[
              Icon(icon,color:accent,size:22),const SizedBox(width:10),
              Expanded(flex:3,child:caption),const SizedBox(width:8),
              Flexible(flex:2,child:number),
            ])
          : Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Icon(icon,color:accent,size:22),const SizedBox(height:8),
              number,const SizedBox(height:4),caption,
            ]),
      ),
    );
  }
}
