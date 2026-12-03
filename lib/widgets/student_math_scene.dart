import 'dart:math' as math;
import 'package:flutter/material.dart';

enum StudentMathSceneKind { journey, challenge, exam }

/// Native counterpart of the bounded WebGL scene, not a WebView.
class StudentMathScene extends StatelessWidget {
  const StudentMathScene({super.key, required this.kind, required this.accent});
  final StudentMathSceneKind kind;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.of(context).disableAnimations;
    return ExcludeSemantics(child: RepaintBoundary(
      child: SizedBox.square(dimension: 96, child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: reduced ? 1 : 0, end: 1),
        duration: reduced ? Duration.zero : const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) => CustomPaint(
          painter: _ScenePainter(kind, accent, value),
        ),
      )),
    ));
  }
}

typedef _Point = (double, double, double);
typedef _Edge = (_Point, _Point);

class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.kind, this.accent, this.arrival);
  final StudentMathSceneKind kind;
  final Color accent;
  final double arrival;

  List<_Point> ring(double radius, [double z = 0]) =>
    List.generate(6, (i) => (radius * math.cos(i * math.pi / 3), radius * math.sin(i * math.pi / 3), z));
  List<_Edge> polygon(List<_Point> points) => [
    for (int i = 0; i < points.length; i++) (points[i], points[(i + 1) % points.length]),
  ];
  List<_Edge> geometry() {
    switch (kind) {
      case StudentMathSceneKind.journey:
        final a = ring(.57, -.4), b = ring(.57, .4);
        return [...polygon(a), ...polygon(b), for (int i = 0; i < a.length; i++) (a[i], b[i])];
      case StudentMathSceneKind.challenge:
        final a = ring(.73);
        return [...polygon(a), for (final p in a) ...[(p, (0.0, 0.0, .64)), (p, (0.0, 0.0, -.64))]];
      case StudentMathSceneKind.exam:
        final edges = <_Edge>[];
        for (int i = 0; i < 3; i++) {
          final x = -.61 + i * .44, y = -.64 + i * .40;
          final a = <_Point>[(x,y,-.27),(x+.38,y,-.27),(x+.38,y+.32,-.27),(x,y+.32,-.27)];
          final b = a.map((p) => (p.$1, p.$2, .27)).toList();
          edges.addAll([...polygon(a), ...polygon(b), for (int j = 0; j < a.length; j++) (a[j], b[j])]);
        }
        return edges;
    }
  }

  List<List<_Point>> faces() {
    List<List<_Point>> prism(List<_Point> a,List<_Point> b) => [
      a,b,for(int i=0;i<a.length;i++) [a[i],a[(i+1)%a.length],b[(i+1)%a.length],b[i]],
    ];
    switch(kind){
      case StudentMathSceneKind.journey:
        return prism(ring(.57,-.40),ring(.57,.40));
      case StudentMathSceneKind.challenge:
        final a=ring(.73);
        return [for(int i=0;i<a.length;i++) ...[
          <_Point>[a[i],a[(i+1)%a.length],(0.0,0.0,.64)],
          <_Point>[a[i],a[(i+1)%a.length],(0.0,0.0,-.64)],
        ]];
      case StudentMathSceneKind.exam:
        final surfaces=<List<_Point>>[];
        for(int i=0;i<3;i++){
          final x=-.61+i*.44,y=-.64+i*.40;
          final a=<_Point>[(x,y,-.27),(x+.38,y,-.27),(x+.38,y+.32,-.27),(x,y+.32,-.27)];
          surfaces.addAll(prism(a,a.map((p)=>(p.$1,p.$2,.27)).toList()));
        }
        return surfaces;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero), r = size.shortestSide / 2;
    final angle = .53 + (1 - arrival) * .9;
    final c = math.cos(angle), s = math.sin(angle), t = math.cos(.35), u = math.sin(.35);
    Offset project(_Point p) {
      final x = c*p.$1+s*p.$3, y = p.$2, z = -s*p.$1+c*p.$3;
      final scale = r*.82/(1+(u*y+t*z)*.22);
      return center + Offset(x*scale, -(t*y-u*z)*scale);
    }
    canvas.drawCircle(center, r*.84, Paint()..color=Colors.white.withValues(alpha:.23)..style=PaintingStyle.stroke..strokeWidth=1.5);
    final fill=Paint()..color=accent.withValues(alpha:.15);
    for(final face in faces()){
      final first=project(face.first);
      final shape=Path()..moveTo(first.dx,first.dy);
      for(final p in face.skip(1)){final q=project(p);shape.lineTo(q.dx,q.dy);}
      canvas.drawPath(shape..close(),fill);
    }
    final line = Paint()..color=accent..strokeWidth=2.2..strokeCap=StrokeCap.round;
    final dot = Paint()..color=Colors.white.withValues(alpha:.85);
    for (final edge in geometry()) {
      final a = project(edge.$1), b = project(edge.$2);
      canvas.drawLine(a,b,line);
      canvas.drawCircle(a,1.65,dot);
    }
  }

  @override
  bool shouldRepaint(covariant _ScenePainter oldDelegate) =>
    oldDelegate.kind != kind || oldDelegate.accent != accent || oldDelegate.arrival != arrival;
}
