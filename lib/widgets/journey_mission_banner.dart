import 'package:flutter/material.dart';
import 'student_grid_header.dart';
import 'student_math_scene.dart';

/// Lightweight shared geometric introduction; no image assets or requests.
class JourneyMissionBanner extends StatelessWidget {
  const JourneyMissionBanner({super.key,required this.title,this.subtitle,required this.challenge,this.compact=false,this.progress});
  final String title;
  final String? subtitle;
  final bool challenge,compact;
  final double? progress;
  @override
  Widget build(BuildContext context) => StudentGridHeader(
    title:title,subtitle:subtitle,compact:compact,artSize:64,
    color:challenge?const Color(0xFF991B1B):const Color(0xFF392064),
    accent:challenge?const Color(0xFFFECACA):const Color(0xFFD8B4FE),
    art:StudentMathScene(progress:progress,kind:challenge?StudentMathSceneKind.challenge:StudentMathSceneKind.exam,accent:challenge?const Color(0xFFFECACA):const Color(0xFFD8B4FE)),
  );
}

