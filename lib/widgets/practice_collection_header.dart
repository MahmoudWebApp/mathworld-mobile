import 'package:flutter/material.dart';
import 'student_grid_header.dart';

/// Shared native heading for saved, solved and review collections.
class PracticeCollectionHeader extends StatelessWidget {
  const PracticeCollectionHeader({
    super.key,
    required this.title,
    required this.kicker,
    required this.accent,
    required this.icon,
    this.count,
    this.countLabel,
  });

  final String title;
  final String kicker;
  final Color accent;
  final IconData icon;
  final int? count;
  final String? countLabel;

  @override
  Widget build(BuildContext context) {
    final background=icon==Icons.favorite_rounded?const Color(0xFF831843):Color.lerp(const Color(0xFF21172F),accent,.30)!;
    return StudentGridHeader(title:title,kicker:kicker,color:background,accent:Colors.white,icon:icon,
      meta:count==null?null:Wrap(spacing:8,runSpacing:4,crossAxisAlignment:WrapCrossAlignment.center,children:[
        Text('$count',style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w900,color:Colors.white)),
        if(countLabel!=null)Text(countLabel!,style:const TextStyle(color:Colors.white)),
      ]));
  }
}

