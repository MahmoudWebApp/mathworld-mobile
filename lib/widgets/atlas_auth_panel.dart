import 'package:flutter/material.dart';
import '../config/design_tokens.dart';
import 'brand_logo.dart';
import 'mobile_section.dart';

/// Shared account form composition. The parent owns form state and callbacks.
class AtlasAuthPanel extends StatelessWidget {
  final String title, subtitle;
  final Widget child;
  const AtlasAuthPanel({super.key,required this.title,required this.subtitle,required this.child});

  @override
  Widget build(BuildContext context) {
    final theme=Theme.of(context);
    return MobilePanel(
      padding:const EdgeInsets.all(16),
      child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[
          const BrandMark(size:56),
          const SizedBox(width:12),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('MathSuper',style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w900)),
            const SizedBox(height:6),
            Align(alignment:AlignmentDirectional.centerStart,child:Container(
              width:64,height:3,decoration:const BoxDecoration(gradient:AppGradients.primary))),
          ])),
        ]),
        const SizedBox(height:20),
        AnimatedBrandHeading(title:title),
        const SizedBox(height:8),
        Text(subtitle,style:theme.textTheme.bodyMedium),
        const SizedBox(height:20),
        child,
      ]),
    );
  }
}
