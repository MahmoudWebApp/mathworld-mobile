import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/screens/premium/current_grade_report_screen.dart';
import 'package:mathworld_mobile/widgets/challenge_station_path.dart';
import 'package:mathworld_mobile/widgets/journey_mission_banner.dart';
import 'package:mathworld_mobile/widgets/student_math_scene.dart';
import 'package:mathworld_mobile/widgets/student_grid_header.dart';
import 'package:mathworld_mobile/utils/math_ratio.dart';
import 'package:mathworld_mobile/config/design_tokens.dart';

void main() {
  testWidgets('Grade report renders populated bilingual visual fixtures', (tester) async {
    const capture = bool.fromEnvironment('MATHSUPER_VISUAL_CAPTURE');
    if (capture) {
      final bytes = await tester.runAsync(() =>
        File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf').readAsBytes());
      await (FontLoader('VisualReview')..addFont(Future.value(ByteData.sublistView(bytes!)))).load();
      final manifest = await rootBundle.loadString('FontManifest.json');
      for (final entry in (jsonDecode(manifest) as List).cast<Map<String,dynamic>>()) {
        if (entry['family'] != 'MaterialIcons') continue;
        final loader = FontLoader('MaterialIcons');
        for (final raw in entry['fonts'] as List) {
          loader.addFont(rootBundle.load((raw as Map)['asset'] as String));
        }
        await loader.load();
      }
    }
    if(capture){
      tester.view.devicePixelRatio=1;
      for(final ar in [true,false]){
        for(final dark in [true,false]){
          tester.view.physicalSize=const Size(390,900);
          final key=GlobalKey();
          await tester.pumpWidget(MaterialApp(
            locale:Locale(ar?'ar':'en'),supportedLocales:const [Locale('ar'),Locale('en')],
            localizationsDelegates:GlobalMaterialLocalizations.delegates,
            theme:ThemeData(brightness:dark?Brightness.dark:Brightness.light,fontFamily:'VisualReview'),
            home:RepaintBoundary(key:key,child:Scaffold(body:SafeArea(child:Padding(
              padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                JourneyMissionBanner(title:ar?'تحدي اليوم':'Daily challenge',subtitle:ar?'مغامرة جديدة كل يوم':'A new adventure every day',challenge:true),
                const SizedBox(height:8),
                const Center(child:SizedBox.square(dimension:56,child:ColoredBox(color:Color(0xFF991B1B),child:FittedBox(child:StudentMathScene(kind:StudentMathSceneKind.challenge,accent:Color(0xFFFECACA),progress:.4))))),
                const SizedBox(height:12),
                ChallengeStationPath(arabic:ar,states:const [ChallengeStationState.correct,ChallengeStationState.review,ChallengeStationState.current,ChallengeStationState.upcoming,ChallengeStationState.upcoming]),
                const SizedBox(height:20),
                JourneyMissionBanner(title:ar?'الامتحانات المخصصة':'Custom exams',subtitle:ar?'ركز على مسألة واحدة في كل خطوة.':'Focus on one question at each step.',challenge:false),
                const SizedBox(height:8),
                const Center(child:SizedBox.square(dimension:56,child:ColoredBox(color:Color(0xFF392064),child:FittedBox(child:StudentMathScene(kind:StudentMathSceneKind.exam,accent:Color(0xFFD8B4FE),progress:.6))))),
                const SizedBox(height:12),
                ExamJourneyPath(phase:1,arabic:ar),
              ]),
            )))),
          ));
          await tester.pumpAndSettle();
          expect(tester.takeException(),isNull);
          final render=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          expect(render.debugNeedsPaint,isFalse);
          await tester.runAsync(()async{
            final image=await render.toImage(pixelRatio:2);
            final bytes=await image.toByteData(format:ui.ImageByteFormat.png);
            final dir=Directory('visual-results')..createSync(recursive:true);
            await File('${dir.path}/expedition-${ar?'ar':'en'}-${dark?'dark':'light'}-390.png').writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      }
    }
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    for (final ar in [true, false]) {
      for (final dark in [true, false]) {
        for (final width in [320.0, 390.0, 768.0]) {
          tester.view.physicalSize = Size(width, capture ? 1440 : 900);
          final boundary = GlobalKey();
          await tester.pumpWidget(MaterialApp(
            locale: Locale(ar ? 'ar' : 'en'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light,
              fontFamily: capture ? 'VisualReview' : null),
            home: RepaintBoundary(key: boundary, child: Scaffold(
              appBar: AppBar(),
              body: Column(children:[
                Padding(padding:const EdgeInsets.fromLTRB(AppSpacing.lg,0,AppSpacing.lg,AppSpacing.md),child:StudentGridHeader(title:ar?'رحلتي التعليمية':'My Learning Journey',color:const Color(0xFF251747),accent:const Color(0xFFFF80CA),icon:Icons.route_outlined)),
                Expanded(child:CurrentGradeReportBody(
                ar: ar, onRefresh: () async {},
                exportActions:TextButton.icon(onPressed:(){},icon:const Icon(Icons.file_download_outlined),label:Text(ar?'تحميل تقدمي':'Download my progress')),
                report: {
                  'TrackId':7, 'StageId': 2, 'Track': {'StageId': 2, 'NameAr': 'الصف السابع', 'NameEn': 'Grade seven'},
                  'CompletionPercent': 30, 'Solved': 6, 'ProblemsCount': 20,
                  'AccuracyPercent': 80, 'Points': 60, 'Attempts': 10,
                  'Categories': [
                    {'CategoryId':1,'NameAr':'الأعداد','NameEn':'Numbers','Solved':4,'ProblemsCount':4,'Attempts':4},
                    {'CategoryId':2,'NameAr':'الجبر والمعادلات','NameEn':'Algebra and equations','Solved':2,'ProblemsCount':8,'Attempts':6},
                    {'CategoryId':3,'NameAr':'الهندسة','NameEn':'Geometry','Solved':0,'ProblemsCount':8,'Attempts':0},
                  ],
                  'RecentAttempts': <Map<String,dynamic>>[],
                },
              )),
              ]),
            )),
          ));
          await tester.pumpAndSettle();
          expect(find.text('30.0%'), findsWidgets);
          final summary=find.byKey(const ValueKey('journey-summary'));
          final summaryBox=tester.widget<Container>(summary);
          expect((summaryBox.decoration! as BoxDecoration).gradient,isNull);
          expect(find.descendant(of:summary,matching:find.byType(StudentGridSurface)),findsNothing);
          expect(find.descendant(of:summary,matching:find.text(ar?'تحميل تقدمي':'Download my progress')),findsOneWidget);
          await tester.scrollUntilVisible(find.byKey(const ValueKey('grade-report-metrics')), 120);
          await tester.pumpAndSettle();
          expect(find.text('80.0%'), findsWidgets);
          final metricWrap=tester.widget<Wrap>(find.byKey(const ValueKey('grade-report-metrics')));
          expect(metricWrap.children, hasLength(2));
          final boxes=metricWrap.children.map((child)=>tester.getRect(find.byWidget(child))).toList();
          final columns=boxes.length==2&&boxes[0].top==boxes[1].top?2:1;
          for(var i=1;i<boxes.length;i++){
            if(i%columns==0){
              expect(boxes[i].top, greaterThanOrEqualTo(boxes[i-1].bottom));
            }else{
              expect(boxes[i].top, closeTo(boxes[i-1].top, 1));
              expect(boxes[i].overlaps(boxes[i-1]), isFalse);
            }
          }
          expect(find.byKey(const ValueKey('journey-map-start')),findsOneWidget);
          final firstWorld=find.byKey(const ValueKey('world-art-1'));
          final secondWorld=find.byKey(const ValueKey('world-art-2'));
          await tester.scrollUntilVisible(secondWorld,100);
          final firstX=tester.getCenter(firstWorld).dx;
          final secondX=tester.getCenter(secondWorld).dx;
          expect((firstX-secondX).abs(),greaterThan(width*.20));
          expect(ar?firstX>secondX:firstX<secondX,isTrue);
          final topicName=find.text(ar?'الجبر والمعادلات':'Algebra and equations');
          final ratio=find.descendant(of:find.byKey(const ValueKey('journey-recommendation')),matching:find.text(mathRatio(2,8)));
          expect(ratio,findsOneWidget);
          final caption=tester.widget<Container>(find.byKey(const ValueKey('journey-recommendation')));
          expect(caption.color,isNull);
          expect(caption.decoration,isNull);
          final dock=find.byKey(const ValueKey('journey-docked-action'));
          expect(find.descendant(of:dock,matching:find.text(ar?'استمر':'Continue')),findsOneWidget);
          expect(tester.getCenter(dock).dx,closeTo(secondX,2));
          expect(tester.getRect(dock).bottom,lessThanOrEqualTo(tester.getRect(topicName).top));
          expect((tester.widget<Container>(dock).decoration! as BoxDecoration).color!.a,1.0);
          expect(tester.widget<Text>(ratio).textAlign,TextAlign.center);
          expect(tester.widget<Text>(ratio).textDirection,TextDirection.ltr);
          expect(tester.getCenter(ratio).dx,tester.getCenter(topicName).dx);
          expect((tester.getCenter(ratio).dx-secondX).abs(),lessThan(2));

          expect(tester.takeException(), isNull);
          if (capture) {
            final scrollable=find.byType(Scrollable).first;
            tester.state<ScrollableState>(scrollable).position.jumpTo(0);
            await tester.pumpAndSettle();
            expect(find.byType(StudentGridHeader),findsOneWidget);
            expect(find.byKey(const ValueKey('journey-map-finish')),findsOneWidget);
            final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
            expect(render.debugNeedsPaint, isFalse);
            await tester.runAsync(() async {
              final image = await render.toImage(pixelRatio: 2);
              final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
              final dir = Directory('visual-results')..createSync(recursive: true);
              final lang = ar ? 'ar' : 'en';
              final mode = dark ? 'dark' : 'light';
              await File('${dir.path}/grade-report-$lang-$mode-${width.toInt()}.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }
          if(!capture)await tester.scrollUntilVisible(find.byKey(const ValueKey('journey-station-1')), -120);
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('journey-station-1')), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    }
    // Free visual matrix: entitlement fixtures only, no production account changes.
    for(final ar in [true,false]){
      for(final dark in [true,false]){
        tester.view.physicalSize=const Size(390,1800);
        final boundary=GlobalKey();
        await tester.pumpWidget(MaterialApp(
          key:ValueKey('free-$ar-$dark'),
          locale:Locale(ar?'ar':'en'),
          supportedLocales:const [Locale('ar'),Locale('en')],
          localizationsDelegates:GlobalMaterialLocalizations.delegates,
          theme:ThemeData(brightness:dark?Brightness.dark:Brightness.light,fontFamily:capture?'VisualReview':null),
          home:RepaintBoundary(key:boundary,child:Scaffold(appBar:AppBar(),body:Column(children:[
            Padding(padding:const EdgeInsets.fromLTRB(AppSpacing.lg,0,AppSpacing.lg,AppSpacing.md),child:StudentGridHeader(title:ar?'رحلتي التعليمية':'My Learning Journey',color:const Color(0xFF251747),accent:const Color(0xFFFF80CA),icon:Icons.route_outlined)),
            Expanded(child:CurrentGradeReportBody(ar:ar,basic:true,onRefresh:()async{},report:{
              'TrackId':7,'StageId':2,'Track':{'NameAr':'الصف السابع','NameEn':'Grade seven'},
              'Solved':6,'ProblemsCount':40,'Points':60,'AccuracyPercent':80,
              'Categories':[
                {'CategoryId':1,'NameAr':'الأعداد','NameEn':'Numbers','Solved':4,'ProblemsCount':10,'Attempts':4,'IsLocked':false,'AccessVerified':true},
                {'CategoryId':2,'NameAr':'الجبر','NameEn':'Algebra','Solved':2,'ProblemsCount':10,'Attempts':3,'IsLocked':false,'AccessVerified':true},
                {'CategoryId':3,'NameAr':'الهندسة','NameEn':'Geometry','Solved':0,'ProblemsCount':10,'Attempts':0,'IsLocked':true,'AccessVerified':true},
                {'CategoryId':4,'NameAr':'القياس','NameEn':'Measurement','Solved':0,'ProblemsCount':10,'Attempts':0,'IsLocked':true,'AccessVerified':true},
              ],
            })),
          ]))),
        ));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('journey-accuracy')),findsNothing);
        expect(find.text(ar?'تحميل تقدمي':'Download my progress'),findsNothing);
        expect(find.byKey(const ValueKey('journey-continue')),findsOneWidget);
        expect(find.byKey(const ValueKey('world-entry-1')),findsOneWidget);
        expect(find.byKey(const ValueKey('world-entry-2')),findsOneWidget);
        expect(find.byKey(const ValueKey('world-entry-3')),findsNothing);
        expect(find.byKey(const ValueKey('world-entry-4')),findsNothing);
        expect(find.text('Premium'),findsNWidgets(2));
        expect(tester.takeException(),isNull);
        if(capture){
          final render=boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          await tester.runAsync(()async{
            final image=await render.toImage(pixelRatio:2);
            final bytes=await image.toByteData(format:ui.ImageByteFormat.png);
            final dir=Directory('visual-results')..createSync(recursive:true);
            await File('${dir.path}/grade-report-free-${ar?'ar':'en'}-${dark?'dark':'light'}-390.png').writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      }
    }
  });

  testWidgets('Current grade report preserves shared metrics at 1.3x text scale', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    for (final ar in [true, false]) {
      for (final dark in [true, false]) {
        for (final width in [320.0, 360.0, 390.0]) {
          tester.view.physicalSize = Size(width, 900);
          await tester.pumpWidget(MaterialApp(
            key: ValueKey('$ar-$dark-$width'),
            locale: Locale(ar ? 'ar' : 'en'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: Scaffold(body: CurrentGradeReportBody(
              ar: ar, onRefresh: () async {},
              report: {
                'TrackId': 7, 'StageId': 2,
                'Track': {'Id': 7, 'NameAr': 'الصف السابع', 'NameEn': 'Grade seven'},
                'MetricsScope': 'CurrentTrack',
                'ProgressScope': 'SharedStagePracticeCycle',
                'HistoryScope': 'SharedPracticeAndRecordedTrackAttempts',
                'TrackPracticeIsolationEnabled': false,
                'CompletionPercent': 4.9, 'Solved': 7, 'ProblemsCount': 142,
                'AccuracyPercent': 72.7, 'Points': 70, 'Attempts': 11,
                'Categories': <Map<String,dynamic>>[],
                'RecentAttempts': <Map<String,dynamic>>[],
              },
            )),
          ));
          await tester.pumpAndSettle();
          expect(find.textContaining('7 / 142'), findsOneWidget);
          expect(find.text('4.9%'), findsOneWidget);
          final accuracy=find.byKey(const ValueKey('journey-accuracy'));
          final points=find.byKey(const ValueKey('journey-points'));
          await tester.scrollUntilVisible(accuracy,120);
          expect(find.descendant(of:accuracy,matching:find.text('72.7%')),findsOneWidget);
          expect(find.descendant(of:points,matching:find.text('70')),findsOneWidget);
          final rects = [tester.getRect(accuracy),tester.getRect(points)];
          for (var i = 0; i < rects.length; i++) {
            expect(rects[i].left, greaterThanOrEqualTo(0));
            expect(rects[i].right, lessThanOrEqualTo(width));
            for (var j = 0; j < i; j++) {
              expect(rects[i].overlaps(rects[j]), isFalse);
            }
          }
          final details = find.text(ar ? 'عن أرقام رحلتي' : 'About your progress');
          await tester.scrollUntilVisible(details, 120);
          await tester.tap(details);
          await tester.pumpAndSettle();
          expect(find.textContaining(ar ? 'التدريب المشترك للمرحلة' : 'shared stage practice'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    }
  });

  testWidgets('Zero attempts and unknown accuracy remain distinct after reset', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CurrentGradeReportBody(
      ar: false, onRefresh: () async {},
      report: {
        'TrackId': 7, 'StageId': 2,
        'Track': {'Id': 7, 'NameEn': 'Grade seven'},
        'MetricsScope': 'CurrentTrack', 'ProgressScope': 'CurrentPracticeCycle',
        'HistoryScope': 'RecordedTrackAttempts', 'TrackPracticeIsolationEnabled': true,
        'CompletionPercent': 0, 'Solved': 0, 'ProblemsCount': 142,
        'AccuracyPercent': null, 'Points': 0, 'Attempts': 0,
        'Categories': <Map<String,dynamic>>[], 'RecentAttempts': <Map<String,dynamic>>[],
      },
    ))));
    await tester.pumpAndSettle();
    expect(find.textContaining('0 / 142'), findsOneWidget);
    expect(find.text('0.0%'), findsOneWidget);
    final accuracy=find.byKey(const ValueKey('journey-accuracy'));
    await tester.scrollUntilVisible(accuracy,120);
    expect(find.descendant(of:accuracy,matching:find.text('—')),findsOneWidget);
    expect(find.descendant(of:find.byKey(const ValueKey('journey-points')),matching:find.text('0')),findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
