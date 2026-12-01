import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/atlas_home_panel.dart';
import 'package:mathworld_mobile/widgets/premium_button.dart';
import 'package:mathworld_mobile/widgets/brand_logo.dart';
import 'package:mathworld_mobile/widgets/atlas_auth_panel.dart';
import 'package:mathworld_mobile/widgets/atlas_plan_comparison.dart';
import 'package:mathworld_mobile/widgets/mobile_section.dart';
import 'package:mathworld_mobile/widgets/atlas_achievement_tile.dart';
import 'package:mathworld_mobile/widgets/problem_card.dart';
import 'package:mathworld_mobile/models/problem.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:mathworld_mobile/widgets/atlas_topic_card.dart';
import 'package:mathworld_mobile/widgets/locked_category_overlay.dart';
import 'package:mathworld_mobile/widgets/atlas_mobile_navigation.dart';
import 'package:mathworld_mobile/widgets/atlas_learning_progress.dart';
import 'package:mathworld_mobile/widgets/practice_collection_header.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final brightness in Brightness.values) {
      testWidgets('Atlas panel at 320px, $direction, $brightness', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: Directionality(
              textDirection: direction,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: AtlasHomePanel(
                    accent: Colors.deepPurple,
                    index: '01 / ∞',
                    child: Text(direction == TextDirection.rtl
                      ? 'تابع التعلم وتقدمك الدراسي'
                      : 'Continue learning and review progress'),
                  ),
                ),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(find.byType(AtlasHomePanel), findsOneWidget);
        expect(find.text('01 / ∞'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: Directionality(
              textDirection: direction,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: PracticeCollectionHeader(
                    title: direction == TextDirection.rtl
                      ? 'المسائل المحلولة'
                      : 'Solved practice questions',
                    kicker: '05 / ∞',
                    accent: Colors.green,
                    icon: Icons.check_circle_outline,
                    count: 12345,
                    countLabel: direction == TextDirection.rtl
                      ? 'إجمالي المسائل المحلولة'
                      : 'Total solved questions',
                  ),
                ),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(find.byType(PracticeCollectionHeader), findsOneWidget);
        expect(find.text('12345'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets('Atlas panel preserves tappable Material surface', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AtlasHomePanel(
          accent: Colors.deepPurple,
          index: '',
          showConstruction: false,
          child: ListTile(
            title: const Text('Continue'),
            onTap: () => taps++,
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  for (final reduced in [true, false]) {
    testWidgets('Brand heading settles without idle animation: $reduced', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: const Scaffold(body: AnimatedBrandHeading(title: 'Learning atlas')),
        ),
      ));
      await tester.pumpAndSettle(const Duration(milliseconds: 50),
        EnginePhase.sendSemanticsUpdate, const Duration(seconds: 2));
      expect(find.text('Learning atlas'), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(find.byType(TweenAnimationBuilder<double>), reduced ? findsNothing : findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }


  for (final direction in TextDirection.values) {
    for (final brightness in Brightness.values) {
      for (final height in [380.0, 640.0]) {
        testWidgets('Study dialog reachable actions: $direction $brightness $height', (tester) async {
          tester.view.physicalSize = Size(320, height);
          tester.view.devicePixelRatio = 1;
          tester.view.padding = const FakeViewPadding(top: 24, bottom: 32);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPadding);
          var exports = 0;
          var next = false;
          final ar = direction == TextDirection.rtl;
          await tester.pumpWidget(MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Scaffold(body: Builder(builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
                  child: Directionality(
                    textDirection: direction,
                    child: MobileStudyDialog(
                      title: ar ? 'أحسنت!' : 'Well done!',
                      accent: Colors.green,
                      content: Column(children: [
                        TextButton(onPressed: () => exports++, child: const Text('PDF')),
                        for (var i = 0; i < 30; i++) Text('Solution step $i: 2 + 3 = 5'),
                        TextButton(onPressed: () => exports++, child: const Text('Word')),
                      ]),
                      actions: [
                        OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(ar ? 'العودة إلى المسائل' : 'Back to problems')),
                        FilledButton(onPressed: () {next = true; Navigator.pop(context);}, child: Text(ar ? 'المسألة التالية' : 'Next problem')),
                      ],
                    ),
                  ),
                ),
              ),
              child: const Text('Open result'),
            ))),
          ));
          await tester.tap(find.text('Open result'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(find.text('PDF'));
          await tester.tap(find.text('PDF'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Word'));
          await tester.tap(find.text('Word'));
          await tester.pumpAndSettle();
          expect(exports, 2);
          final nextButton = find.widgetWithText(FilledButton, ar ? 'المسألة التالية' : 'Next problem');
          await tester.ensureVisible(nextButton);
          await tester.pumpAndSettle();
          expect(tester.getRect(nextButton).bottom, lessThanOrEqualTo(height - 32));
          await tester.tap(nextButton);
          await tester.pumpAndSettle();
          expect(next, isTrue);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  for (final direction in TextDirection.values) {
    for (final brightness in Brightness.values) {
      testWidgets('Atlas home progress and navigation at 320px $direction $brightness', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        tester.view.padding = const FakeViewPadding(bottom: 32);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPadding);
        final ar = direction == TextDirection.rtl;
        final labels = ar
            ? ['الرئيسية', 'فئات المرحلة', 'المفضلة', 'الإعدادات']
            : ['Home', 'Stage categories', 'Favorites', 'Settings'];
        var selected = 0;
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Builder(builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3), disableAnimations: true),
            child: Directionality(
              textDirection: direction,
              child: StatefulBuilder(builder: (context, setState) => Scaffold(
                body: SingleChildScrollView(child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: AtlasLearningProgress(
                    title: ar ? 'تقدمك الدراسي' : 'Your progress',
                    pointsLabel: ar ? 'النقاط' : 'Points',
                    points: '70',
                    solvedLabel: ar ? 'المحلولة' : 'Solved',
                    solved: '7/142',
                    progressLabel: ar ? 'الإنجاز' : 'Progress',
                    progressValue: '5%',
                    fraction: .05,
                    accent: Colors.deepPurple,
                  ),
                )),
                bottomNavigationBar: AtlasMobileNavigation(
                  selectedIndex: selected,
                  onSelected: (index) => setState(() => selected = index),
                  destinations: [
                    for (var i = 0; i < labels.length; i++)
                      NavigationDestination(icon: const Icon(Icons.circle_outlined), selectedIcon: const Icon(Icons.circle), label: labels[i]),
                  ],
                ),
              )),
            ),
          )),
        ));
        await tester.pumpAndSettle();
        expect(find.text('70'), findsOneWidget);
        expect(find.text('7/142'), findsOneWidget);
        expect(tester.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).value, .05);
        for (var i = 0; i < labels.length; i++) {
          final destination = find.text(labels[i]);
          expect(tester.getRect(destination).bottom, lessThanOrEqualTo(608));
          await tester.tap(destination);
          await tester.pumpAndSettle();
          expect(selected, i);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('Unknown grade completion is not labeled as zero percent', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: AtlasLearningProgress(
      title: 'Your progress', pointsLabel: 'Points', points: '70', solvedLabel: 'Solved',
      solved: '7', progressLabel: 'Progress', progressValue: null, fraction: null, accent: Colors.deepPurple,
    ))));
    expect(find.text('—'), findsOneWidget);
    expect(find.text('0%'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final direction in TextDirection.values) {
    for (final brightness in Brightness.values) {
      testWidgets('Compact topic actions at 320px $direction $brightness', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final ar = direction == TextDirection.rtl;
        var opens = 0, skills = 0, resets = 0, upgrades = 0;
        final name = ar ? 'المعادلات والمتباينات الخطية وتطبيقاتها' : 'Linear equations and inequalities with applications';
        final open = ar ? 'عرض المسائل' : 'View questions';
        final skill = ar ? 'عرض المهارات' : 'View skills';
        final reset = ar ? 'إعادة التدريب' : 'Restart practice';
        Widget card(bool locked) => AtlasTopicCard(
          artwork: const Icon(Icons.calculate_outlined), accent: Colors.deepPurple,
          title: name, count: ar ? '20 مسألة' : '20 problems',
          progressLabel: '20/20', progress: 1, locked: locked,
          openLabel: open, skillsLabel: skill, restartLabel: reset,
          onOpen: () => opens++, onSkills: () => skills++, onRestart: () => resets++,
        );
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Builder(builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: Directionality(textDirection: direction, child: Scaffold(
              body: ListView(padding: const EdgeInsets.all(16), children: [
                card(false),
                const SizedBox(height: 12),
                LockedCategoryCard(locked: true, arabic: ar, name: name,
                  onUpgrade: () => upgrades++, child: card(true)),
              ]),
            )),
          )),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(AtlasTopicCard).first).height, lessThan(325));
        await tester.tap(find.text(open));
        await tester.tap(find.byTooltip(skill));
        await tester.tap(find.byTooltip(reset));
        final upgrade = find.text(ar ? 'ترقية الحساب' : 'Upgrade account');
        await tester.ensureVisible(upgrade);
        await tester.tap(upgrade);
        await tester.pumpAndSettle();
        expect([opens, skills, resets, upgrades], [1, 1, 1, 1]);
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final ar in [true, false]) {
    testWidgets('Favorite removal is independent from problem navigation: $ar', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var opens = 0, removes = 0;
      var busy = false;
      const preview = ProblemPreview(id: 1, title: '2 + 3 = 5', stageId: 1,
        categoryId: 1, categoryName: 'Arithmetic', viewsCount: 0, points: 10, isFavorite: true);
      final label = ar ? 'إزالة من المفضلة' : 'Remove favorite';
      await tester.pumpWidget(MaterialApp(
        locale: Locale(ar ? 'ar' : 'en'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: StatefulBuilder(builder: (context, update) => Scaffold(
            body: ListView(padding: const EdgeInsets.all(16), children: [
              ProblemCard(problem: preview, onTap: () => opens++,
                onRemoveFavorite: () {removes++; update(() => busy = true);},
                favoriteRemovalBusy: busy),
            ]),
          )),
        )),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pump();
      expect(removes, 1);
      expect(opens, 0);
      final button = tester.widget<TextButton>(find.ancestor(of: find.text(label), matching: find.byWidgetPredicate((widget) => widget is TextButton)));
      expect(button.onPressed, isNull);
      expect(tester.takeException(), isNull);
    });
  }

  for (final direction in TextDirection.values) {
    for (final brightness in Brightness.values) {
      testWidgets('Achievement states and locked action at 320px $direction $brightness', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var upgrades = 0;
        final ar = direction == TextDirection.rtl;
        final labels = ar ? ['مكتسبة', 'قيد الإنجاز', 'Premium مقفولة'] : ['Earned', 'In progress', 'Premium locked'];
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Builder(builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: Directionality(textDirection: direction, child: Scaffold(
              body: ListView(padding: const EdgeInsets.all(16), children: [
                for (var i = 0; i < labels.length; i++)
                  AtlasAchievementTile(name: ar ? 'إنجاز في الرياضيات' : 'Mathematics achievement',
                    stateLabel: labels[i], icon: Icons.emoji_events_rounded,
                    earned: i == 0, locked: i == 2,
                    details: Text(i == 2 ? 'Premium' : '3/5'),
                    onTap: i == 2 ? () => upgrades++ : null),
              ]),
            )),
          )),
        ));
        await tester.pumpAndSettle();
        for (final label in labels) {
          expect(find.text(label), findsOneWidget);
        }
        final medals = tester.widgetList<MobileMedal>(find.byType(MobileMedal)).toList();
        expect(medals.map((m) => m.earned), [true, false, false]);
        expect(medals.map((m) => m.locked), [false, false, true]);
        await tester.ensureVisible(find.text(labels[2]));
        await tester.tap(find.text(labels[2]));
        await tester.pumpAndSettle();
        expect(upgrades, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }

  test('Plan catalogue matches current web benefits and gates exams', () {
    expect(freePlanFeatures.map((f)=>f.id), ['topics','practice','progress']);
    expect(premiumPlanFeatures(examsEnabled:false).map((f)=>f.id),
      ['practice','topics','hints','documents','analytics','challenge','adfree']);
    expect(premiumPlanFeatures(examsEnabled:true).map((f)=>f.id),
      ['practice','topics','hints','documents','analytics','challenge','exams','adfree']);
    expect(premiumPlanFeatures(examsEnabled:true).singleWhere((f)=>f.id=='analytics').en, contains('Excel'));
    expect(premiumPlanFeatures(examsEnabled:true).singleWhere((f)=>f.id=='documents').en, contains('Word after a correct answer'));
  });

  for (final direction in TextDirection.values) {
    for (final brightness in Brightness.values) {
      testWidgets('Plan ledger at 320px with large text $direction $brightness', (tester) async {
        tester.view.physicalSize = const Size(320,640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final ar=direction==TextDirection.rtl;
        await tester.pumpWidget(MaterialApp(
          theme:ThemeData(brightness:brightness),
          home:Builder(builder:(context)=>MediaQuery(
            data:MediaQuery.of(context).copyWith(textScaler:const TextScaler.linear(1.3)),
            child:Directionality(textDirection:direction,child:Scaffold(
              body:SingleChildScrollView(padding:const EdgeInsets.all(16),
                child:AtlasPlanComparison(arabic:ar,premium:ar,examsEnabled:ar)),
            )),
          )),
        ));
        expect(find.text(ar?'خطتك الحالية':'Current plan'),findsOneWidget);
        expect(find.text(premiumPlanFeatures(examsEnabled:true).singleWhere((f)=>f.id=='exams').label(ar)),
          ar?findsOneWidget:findsNothing);
        expect(find.text(premiumPlanFeatures(examsEnabled:false).singleWhere((f)=>f.id=='documents').label(ar)),findsOneWidget);
        expect(tester.takeException(),isNull);
      });
    }
  }

  for(final direction in TextDirection.values){
    for(final brightness in Brightness.values){
      testWidgets('Account panel keeps form reachable with narrow keyboard viewport $direction $brightness',(tester)async{
        tester.view.physicalSize=const Size(320,480);
        tester.view.devicePixelRatio=1;
        tester.view.viewInsets=const FakeViewPadding(bottom:180);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        final ar=direction==TextDirection.rtl;
        var submitted=0;
        await tester.pumpWidget(MaterialApp(
          theme:ThemeData(brightness:brightness),
          home:Builder(builder:(context)=>MediaQuery(
            data:MediaQuery.of(context).copyWith(textScaler:const TextScaler.linear(1.3),disableAnimations:true),
            child:Directionality(textDirection:direction,child:Scaffold(
              body:SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.all(16),child:
                AtlasAuthPanel(title:ar?'تسجيل الدخول':'Sign in',subtitle:ar?'أهلاً بك مجدداً':'Welcome back',
                  child:Column(children:[
                    const TextField(decoration:InputDecoration(labelText:'Email')),
                    const TextField(obscureText:true,decoration:InputDecoration(labelText:'Password')),
                    FilledButton(onPressed:()=>submitted++,child:Text(ar?'متابعة':'Continue')),
                  ]))),
              ),
            )),
          )),
        ));
        await tester.pumpAndSettle();
        final action=find.text(ar?'متابعة':'Continue');
        await tester.ensureVisible(action);
        await tester.pumpAndSettle();
        await tester.tap(action);
        expect(submitted,1);
        expect(tester.takeException(),isNull);
      });
    }
  }

  for(final reduced in [true,false]){
    testWidgets('Native primary action settles and respects reduced motion $reduced',(tester)async{
      var pressed=0;
      await tester.pumpWidget(MaterialApp(home:MediaQuery(
        data:MediaQueryData(disableAnimations:reduced),
        child:Scaffold(body:Center(child:PremiumButton(label:'Continue',onPressed:()=>pressed++))),
      )));
      await tester.pumpAndSettle();
      final action=find.byType(PremiumButton);
      final animated=find.descendant(of:action,matching:find.byType(AnimatedContainer));
      final scale=find.descendant(of:action,matching:find.byType(AnimatedScale));
      final before=(tester.widget<AnimatedContainer>(animated).decoration! as BoxDecoration).gradient;
      final gesture=await tester.startGesture(tester.getCenter(action));
      await tester.pump(const Duration(milliseconds:200));
      final during=(tester.widget<AnimatedContainer>(animated).decoration! as BoxDecoration).gradient;
      expect(during,isNot(before));
      expect(tester.widget<AnimatedScale>(scale).scale,reduced?1.0:.98);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(pressed,1);
      expect(tester.widget<AnimatedScale>(scale).scale,1.0);
      expect(tester.binding.hasScheduledFrame,isFalse);
      expect(tester.takeException(),isNull);
    });
  }

  testWidgets('Disabled and loading primary actions do not submit',(tester)async{
    var submitted=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Column(children:[
      const PremiumButton(label:'Disabled',onPressed:null),
      PremiumButton(label:'Loading',onPressed:()=>submitted++,isLoading:true),
    ]))));
    await tester.tap(find.byType(PremiumButton).last);
    await tester.pump();
    expect(submitted,0);
    expect(find.byType(CircularProgressIndicator),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Brand wordmark settles instead of repeating',(tester)async{
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:BrandLogo())));
    await tester.pump();
    await tester.pump(const Duration(seconds:10));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame,isFalse);
    expect(tester.takeException(),isNull);
  });
}
