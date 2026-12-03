import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

enum StudentMathSceneKind { journey, challenge, exam }

/// Native counterpart of the bounded WebGL scene, not a WebView.
class StudentMathScene extends StatefulWidget {
  const StudentMathScene({super.key, required this.kind, required this.accent,this.progress});
  final StudentMathSceneKind kind;
  final Color accent;
  /// Verified completion fraction; null means no available progress.
  final double? progress;

  @override
  State<StudentMathScene> createState()=>_StudentMathSceneState();
}

class _StudentMathSceneState extends State<StudentMathScene> {
  static Future<ui.FragmentProgram>? _program;
  ui.FragmentShader? _shader;
  double _yaw=0;
  @override
  void initState(){
    super.initState();
    _loadShader();
  }
  Future<void> _loadShader() async {
    try {
      final program=await (_program??=ui.FragmentProgram.fromAsset('shaders/student_scene.frag'));
      if(!mounted)return;
      final shader=program.fragmentShader();
      setState(()=>_shader=shader);
    } catch (_) {
      // The projected geometry is also a fully usable non-shader fallback.
    }
  }
  @override
  void dispose(){
    _shader?.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(child: RepaintBoundary(
      child: SizedBox.square(dimension: 96, child: GestureDetector(
        key:const ValueKey('student-math-scene-touch'),
        behavior:HitTestBehavior.opaque,
        onHorizontalDragUpdate:reduced?null:(details){
          setState(()=>_yaw=(_yaw+details.delta.dx*.025).clamp(-1.2,1.2).toDouble());
        },
        onDoubleTap:reduced?null:()=>setState(()=>_yaw=0),
        child:TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: reduced ? 1 : 0, end: 1),
          duration: reduced ? Duration.zero : const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) => CustomPaint(
            key:const ValueKey('student-math-scene-paint'),
            painter: _ScenePainter(widget.kind,widget.accent,value,_yaw,_shader,widget.progress),
          ),
        ),
      )),
    ));
  }
}

typedef _Point = (double, double, double);
typedef _Edge = (_Point, _Point);

class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.kind, this.accent, this.arrival,this.yaw,this.shader,this.progress);
  final StudentMathSceneKind kind;
  final Color accent;
  final double arrival,yaw;
  final ui.FragmentShader? shader;
  final double? progress;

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
    final angle = .53 + (1 - arrival) * .9 + yaw;
    final c = math.cos(angle), s = math.sin(angle), t = math.cos(.35), u = math.sin(.35);
    Offset project(_Point p) {
      final x = c*p.$1+s*p.$3, y = p.$2, z = -s*p.$1+c*p.$3;
      final scale = r*.82/(1+(u*y+t*z)*.22);
      return center + Offset(x*scale, -(t*y-u*z)*scale);
    }
    final glow=shader;
    if(glow!=null){
      glow.setFloat(0,size.width);
      glow.setFloat(1,size.height);
      glow.setFloat(2,angle);
      glow.setFloat(3,accent.r);
      glow.setFloat(4,accent.g);
      glow.setFloat(5,accent.b);
      canvas.drawRect(Offset.zero&size,Paint()..shader=glow);
    }else{
      canvas.drawCircle(center,r*.82,Paint()..shader=ui.Gradient.radial(center,r*.82,[accent.withValues(alpha:.15),accent.withValues(alpha:0)]));
    }
    canvas.drawCircle(center, r*.84, Paint()..color=Colors.white.withValues(alpha:.23)..style=PaintingStyle.stroke..strokeWidth=1.5);
    final fraction=progress;
    if(fraction!=null&&fraction.isFinite&&fraction>0){
      final ring=Rect.fromCircle(center:center,radius:r*.84);
      canvas.drawArc(ring,-math.pi/2,2*math.pi*fraction.clamp(0.0,1.0).toDouble(),false,
        Paint()..color=accent..strokeWidth=3.5..strokeCap=StrokeCap.round..style=PaintingStyle.stroke);
    }
    final fill=Paint();
    for(final face in faces()){
      final first=project(face.first);
      final shape=Path()..moveTo(first.dx,first.dy);
      for(final p in face.skip(1)){final q=project(p);shape.lineTo(q.dx,q.dy);}
      final light=(.13+.12*(math.sin(angle+face.first.$1*2+face.first.$3)+1)).clamp(0.0,1.0).toDouble();
      canvas.drawPath(shape..close(),fill..color=accent.withValues(alpha:light));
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
    oldDelegate.kind != kind || oldDelegate.accent != accent || oldDelegate.arrival != arrival || oldDelegate.yaw != yaw || oldDelegate.shader != shader || oldDelegate.progress != progress;
}
