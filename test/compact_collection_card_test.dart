import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/models/problem.dart';
import 'package:mathworld_mobile/widgets/problem_card.dart';

void main() {
  for (final ar in [true, false]) {
    for (final dark in [true, false]) {
      testWidgets('Compact collection preserves context and independent actions $ar/$dark', (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final problem = ProblemPreview(
          id: 1, title: ar ? 'أوجد المضاعف المشترك الأصغر للعددين' : 'Find the least common multiple',
          stageId: 2, stageName: ar ? 'المرحلة الإعدادية' : 'Middle school',
          categoryId: 1, categoryName: ar ? 'نظرية الأعداد' : 'Number theory',
          viewsCount: 0, points: 10, isSolved: true, hasAttempted: true,
          progressKnown: true, isFavorite: true,
        );
        var opened = 0, removed = 0, restarted = 0;
        Future<void> render({required bool compact, bool busy = false, bool reset = false, double scale = 1}) =>
          tester.pumpWidget(MaterialApp(
            locale: Locale(ar ? 'ar' : 'en'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: dark ? ThemeData.dark() : ThemeData.light(),
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Scaffold(body: ListView(padding: const EdgeInsets.all(16), children: [
                ProblemCard(
                  problem: problem, compactCollection: compact,
                  onTap: () => opened++, showReset: reset,
                  onReset: reset ? () => restarted++ : null,
                  onRemoveFavorite: reset ? null : () => removed++,
                  favoriteRemovalBusy: busy,
                ),
              ])),
            ),
          ));
        await render(compact: false);
        await tester.pumpAndSettle();
        final standardHeight = tester.getSize(find.byType(ProblemCard)).height;
        expect(find.text(problem.stageName!), findsOneWidget);
        await render(compact: true);
        await tester.pumpAndSettle();
        expect(tester.getSize(find.byType(ProblemCard)).height, lessThan(standardHeight));
        expect(find.text(problem.stageName!), findsNothing);
        expect(find.text(problem.categoryName), findsOneWidget);
        expect(find.text('10'), findsOneWidget);
        await tester.tap(find.byTooltip(ar ? 'إزالة من المفضلة' : 'Remove favorite'));
        expect(removed, 1);
        expect(opened, 0);
        await tester.tap(find.text(ar ? 'عرض' : 'View'));
        expect(opened, 1);

        await render(compact: true, busy: true, scale: 1.5);
        await tester.pump();
        final removal = tester.widget<IconButton>(find.byType(IconButton));
        expect(removal.onPressed, isNull);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(tester.takeException(), isNull);
        await render(compact: true, reset: true, scale: 1.5);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip(ar ? 'إعادة التدريب' : 'Restart practice'));
        expect(restarted, 1);
        expect(opened, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
