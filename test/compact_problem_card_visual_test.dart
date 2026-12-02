import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/models/problem.dart';
import 'package:mathworld_mobile/config/design_tokens.dart';
import 'package:mathworld_mobile/widgets/problem_card.dart';
import 'package:mathworld_mobile/widgets/topic_geometry_glyph.dart';

void main() {
  testWidgets('Compact problem cards render in both directions and reset independently', (tester) async {
    const capture = bool.fromEnvironment('MATHSUPER_VISUAL_CAPTURE');
    if (capture) {
      final font = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
      final bytes = await tester.runAsync(() => font.readAsBytes());
      final loader = FontLoader('VisualReview')..addFont(Future.value(ByteData.sublistView(bytes!)));
      await loader.load();
      // Flutter test uses a stub font unless package fonts are loaded explicitly.
      final manifest = await rootBundle.loadString('FontManifest.json');
      final families = (jsonDecode(manifest) as List).cast<Map<String,dynamic>>();
      for (final entry in families) {
        final family = entry['family'] as String;
        if (family != 'MaterialIcons' && !family.contains('flutter_math_fork') && !family.contains('KaTeX')) continue;
        final fontLoader = FontLoader(family);
        for (final raw in entry['fonts'] as List) {
          final asset = (raw as Map)['asset'] as String;
          fontLoader.addFont(rootBundle.load(asset));
        }
        await fontLoader.load();
      }
    }
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    for (final ar in [true, false]) {
      for (final dark in [false, true]) {
        for (final width in [320.0, 390.0, 430.0, 768.0]) {
        tester.view.physicalSize = Size(width, width >= 768 ? 900 : 640);
        final boundary = GlobalKey();
        var opens = 0;
        var resets = 0;
        final solved = ProblemPreview(id: 1, title: ar ? r'حل المعادلة $2x+7=19$' : r'Solve $2x+7=19$', stageId: 2,
          stageName: ar ? 'الإعدادية' : 'Middle school', categoryId: 6,
          categoryName: ar ? 'الجبر والدوال' : 'Algebra', viewsCount: 0, points: 10,
          isSolved: true, hasAttempted: true, progressKnown: true);
        final fresh = ProblemPreview(id: 2, title: ar ? r'أوجد قيمة $x$ إذا كان $3x-5=16$' : r'Find $x$ when $3x-5=16$', stageId: 2,
          categoryId: 6, categoryName: 'Algebra', viewsCount: 0, points: 10, progressKnown: true);
        await tester.pumpWidget(MaterialApp(
          locale: Locale(ar ? 'ar' : 'en'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light,
            fontFamily: capture ? 'VisualReview' : null),
          home: Scaffold(body: RepaintBoundary(key: boundary, child: Builder(builder: (context) =>
            ColoredBox(color: Theme.of(context).scaffoldBackgroundColor, child:
              Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                ProblemCard(problem: solved, onTap: () => opens++, showReset: true, onReset: () => resets++),
                const SizedBox(height: 8),
                ProblemCard(problem: fresh, onTap: () => opens++, showCategory: false),
              ])))))),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(topicGeometryKind(solved.categoryId), 'algebra');
        expect(find.byType(TopicGeometryGlyph), findsNWidgets(2));
        final expectedGold = dark ? AppColors.rewardGoldBright : AppColors.rewardGold;
        final points = tester.widgetList<Text>(find.text('10')).toList();
        expect(points, hasLength(2));
        expect(points.every((text) => text.style?.color == expectedGold), isTrue);
        final stars = tester.widgetList<Icon>(find.byIcon(Icons.star_rounded)).toList();
        expect(stars, hasLength(2));
        expect(stars.every((icon) => icon.color == expectedGold), isTrue);
        final reset = find.text(ar ? 'إعادة التدريب' : 'Restart practice');
        expect(reset, findsOneWidget);
        expect(find.text(ar ? 'جديدة' : 'New'), findsOneWidget);
        expect(tester.getSize(find.byType(ProblemCard).first).width, lessThanOrEqualTo(width));
        if (capture) {
          await tester.runAsync(() async {
            final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
            final image = await render.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
            final dir = Directory('visual-results')..createSync(recursive: true);
            final lang = ar ? 'ar' : 'en';
            final mode = dark ? 'dark' : 'light';
            await File('${dir.path}/problem-card-$lang-$mode-${width.toInt()}.png').writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.tap(reset);
        await tester.pumpAndSettle();
        expect(resets, 1);
        expect(opens, 0, reason: 'Reset must not navigate to the question');
        await tester.tap(find.byType(ProblemCard).last);
        await tester.pumpAndSettle();
        expect(opens, 1);
        expect(tester.takeException(), isNull);
        }
      }
    }
  });
}
