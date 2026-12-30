// Dutch (NL) student journey widgets. Dutch stays a QA-only locale: these
// tests pin the Dutch copy, the English fallback for untranslated API data,
// LTR layout and the absence of Arabic text on the rendered journey.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/config/app_routes.dart';
import 'package:mathworld_mobile/models/category.dart';
import 'package:mathworld_mobile/models/daily_challenge.dart';
import 'package:mathworld_mobile/models/problem.dart';
import 'package:mathworld_mobile/models/stage.dart';
import 'package:mathworld_mobile/providers/stages_provider.dart';
import 'package:mathworld_mobile/screens/home/home_screen.dart';
import 'package:mathworld_mobile/screens/stages/stages_screen.dart';
import 'package:mathworld_mobile/widgets/atlas_topic_card.dart';
import 'package:mathworld_mobile/widgets/mathworld_pagination.dart';
import 'package:mathworld_mobile/widgets/rich_math_text.dart';

const dutchLocales = [Locale('ar'), Locale('en'), Locale('nl')];
final arabicText = RegExp(r'[\u0600-\u06FF]');

Widget dutchApp(
  Widget home, {
  List<Override> overrides = const [],
  Iterable<LocalizationsDelegate<dynamic>> localizationDelegates = GlobalMaterialLocalizations.delegates,
}) => ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        locale: const Locale('nl'),
        supportedLocales: dutchLocales,
        localizationsDelegates: localizationDelegates,
        routes: {AppRoutes.premiumReport: (_) => const Scaffold(body: Text('JOURNEY FIXTURE'))},
        home: home,
      ),
    );

/// Journey widgets may animate continuously; advance a bounded time instead
/// of pumpAndSettle, which would wait for a frame budget that never ends.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// Every visible Text on the journey must be free of Arabic script.
void expectNoArabic(WidgetTester tester, String label) {
  for (final element in find.byType(Text).evaluate()) {
    final text = (element.widget as Text).data ?? '';
    expect(text, isNot(matches(arabicText)), reason: '$label renders Arabic: "$text"');
  }
  expect(tester.takeException(), isNull);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Dutch daily challenge card shows Dutch progress and stations LTR', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var opened = 0;
    final challenge = DailyChallenge.fromJson({
      'DateUtc': '2026-12-04',
      'StageId': 1,
      'Total': 3,
      'Completed': 1,
      'Problems': [
        {'Id': 11, 'CategoryId': 1, 'TitleAr': 'مسألة', 'TitleEn': 'Problem', 'TitleNl': 'Opgave', 'Points': 10, 'IsAnswered': true, 'IsSolved': true},
        {'Id': 12, 'CategoryId': 1, 'TitleAr': 'مسألة', 'TitleEn': 'Problem', 'TitleNl': 'Opgave', 'Points': 10, 'IsAnswered': false, 'IsSolved': false},
        {'Id': 13, 'CategoryId': 1, 'TitleAr': 'مسألة', 'TitleEn': 'Problem', 'TitleNl': 'Opgave', 'Points': 10, 'IsAnswered': false, 'IsSolved': false},
      ],
    });
    await tester.pumpWidget(dutchApp(Scaffold(
      body: SingleChildScrollView(
        child: DailyPracticeCard(challenge: challenge, ar: false, onOpen: (_) => opened++),
      ),
    )));
    await settle(tester);
    expect(find.text('Jouw voortgang vandaag'), findsOneWidget);
    expect(find.text('Een stap dichterbij!'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('Jouw voortgang vandaag'))), ui.TextDirection.ltr);
    expectNoArabic(tester, 'daily card');
    expect(opened, 0);
  });

  testWidgets('Empty Dutch daily card continues to the journey instead of a fake index', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final challenge = DailyChallenge.fromJson({'DateUtc': '2026-12-04', 'StageId': 1, 'Total': 5, 'Problems': []});
    await tester.pumpWidget(dutchApp(Scaffold(
      body: SingleChildScrollView(child: DailyPracticeCard(challenge: challenge, ar: false, onOpen: (_) {})),
    )));
    await settle(tester);
    expect(find.text('0 / 0'), findsNothing);
    expect(find.text('Ga verder met je leerpad'), findsOneWidget);
    expectNoArabic(tester, 'empty daily card');
    await tester.tap(find.text('Ga verder met je leerpad'));
    await settle(tester);
    expect(find.text('JOURNEY FIXTURE'), findsOneWidget);
  });

  testWidgets('Dutch pagination announces the page in Dutch', (tester) async {
    var changed = 0;
    await tester.pumpWidget(dutchApp(Scaffold(
      body: Center(
        child: MathWorldPagination(page: 2, pageCount: 3, arabic: false, onChanged: (_) => changed++),
      ),
    )));
    await settle(tester);
    expect(find.bySemanticsLabel('Pagina 2 van 3'), findsOneWidget);
    expect(Directionality.of(tester.element(find.byType(MathWorldPagination))), ui.TextDirection.ltr);
    expectNoArabic(tester, 'pagination');
    expect(changed, 0);
  });

  testWidgets('Dutch topic card opens practice in Dutch with English fallback for API names', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var opened = 0;
    // The API sent no NameNl, so the model keeps the English name.
    final category = Category.fromJson({'Id': 1, 'NameAr': 'الأعداد', 'NameEn': 'Numbers', 'Order': 1, 'IsFree': true}, languageCode: 'nl');
    expect(category.getName('nl'), 'Numbers');
    await tester.pumpWidget(dutchApp(Scaffold(
      body: SingleChildScrollView(
        child: SizedBox(
          width: 320,
          child: AtlasTopicCard(
            artwork: const SizedBox.square(dimension: 48),
            accent: Colors.teal,
            title: category.getName('nl'),
            count: '12',
            openLabel: 'Oefenen',
            skillsLabel: 'Vaardigheden',
            restartLabel: 'Opnieuw',
            onOpen: () => opened++,
          ),
        ),
      ),
    )));
    await settle(tester);
    expect(find.text('Numbers'), findsOneWidget);
    expect(opened, 0);
    expectNoArabic(tester, 'topic card');
  });

  group('Dutch stages screen', () {
    late List<Stage> stages;
    setUp(() {
      stages = [
        Stage.fromJson({'Id': 1, 'NameAr': 'الابتدائية', 'NameEn': 'Primary', 'NameNl': 'Basisonderwijs', 'Order': 1}, languageCode: 'nl'),
        Stage.fromJson({'Id': 2, 'NameAr': 'الإعدادية', 'NameEn': 'Middle school', 'Order': 2}, languageCode: 'nl'),
      ];
    });

    Future<void> pumpScreen(WidgetTester tester) async {
      // EasyLocalization probes SharedPreferences while initializing and reads
      // its catalog through the asset bundle; neither exists in widget tests,
      // so answer the preferences channel and load the committed catalogs
      // directly from disk.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/shared_preferences'),
        (call) async => <String, Object>{},
      );
      addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/shared_preferences'),
        null,
      ));
      final catalogs = <String, Map<String, dynamic>>{};
      for (final language in ['ar', 'en', 'nl']) {
        catalogs[language] = jsonDecode(File('assets/translations/$language.json').readAsStringSync()) as Map<String, dynamic>;
      }
      await EasyLocalization.ensureInitialized();
      await tester.pumpWidget(EasyLocalization(
        supportedLocales: dutchLocales,
        assetLoader: _CatalogLoader(catalogs),
        path: 'assets/translations',
        startLocale: const Locale('nl'),
        fallbackLocale: const Locale('ar'),
        saveLocale: false,
        // Like the real app, the MaterialApp must adopt the EasyLocalization delegate.
        child: Builder(builder: (context) => dutchApp(
          const StagesScreen(),
          overrides: [stagesProvider.overrideWith((ref) async => stages)],
          localizationDelegates: [
            ...GlobalMaterialLocalizations.delegates,
            EasyLocalization.of(context)!.delegate,
          ],
        )),
      ));
      await settle(tester);
    }

    testWidgets('shows approved Dutch stage names and falls back to English otherwise', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pumpScreen(tester);
      expect(find.text('Basisonderwijs'), findsOneWidget);
      expect(find.text('Middle school'), findsOneWidget);
      expect(find.text('Schoolfasen'), findsWidgets);
      expect(Directionality.of(tester.element(find.byType(StagesScreen))), ui.TextDirection.ltr);
      expectNoArabic(tester, 'stages');
    });

    testWidgets('explains an empty catalog in Dutch', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      stages = [];
      await pumpScreen(tester);
      expect(
        find.text('Er zijn nog geen schoolfasen gepubliceerd. Trek omlaag om te vernieuwen.'),
        findsOneWidget,
      );
      expect(find.text('Geen resultaten gevonden'), findsOneWidget);
      expect(find.text('Opnieuw proberen'), findsOneWidget);
      expectNoArabic(tester, 'empty stages');
    });
  });
  group('Dutch math content', () {
    // Student DTO as the backend returns it for an approved Dutch translation:
    // the Dutch overlay sits in the locale-resolved fields. Synthetic copy.
    final dutchDto = {
      'Id': 1, 'Title': 'Optellen tot tien', 'QuestionText': 'Hoeveel is \$1+1\$?',
      'StageId': 1, 'StageName': 'Basisonderwijs', 'CategoryId': 1,
      'CategoryName': 'Getallen', 'Points': 10, 'IsSolved': true,
      'HasAttempted': true, 'WasCorrect': true,
      'DetailedSolution': 'Eén plus één is twee: \$1+1=2\$.',
      'Options': [
        {'Id': 10, 'LatexCode': '2', 'Order': 1},
        {'Id': 11, 'LatexCode': '3', 'Order': 2},
      ],
    };

    test('the student problem keeps its Dutch statement, options and solution', () {
      final problem = Problem.fromJson(dutchDto, languageCode: 'nl');
      expect(problem.title, 'Optellen tot tien');
      expect(problem.questionText, 'Hoeveel is \$1+1\$?');
      expect(problem.detailedSolution, 'Eén plus één is twee: \$1+1=2\$.');
      expect(problem.stageName, 'Basisonderwijs');
      expect(problem.categoryName, 'Getallen');
      expect(problem.options.map((option) => option.latexCode), ['2', '3']);
    });

    testWidgets('renders the Dutch statement and solution in LTR with LaTeX mathematics', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final problem = Problem.fromJson(dutchDto, languageCode: 'nl');
      await tester.pumpWidget(dutchApp(Scaffold(
        body: ListView(children: [
          RichMathText(text: problem.questionText, isArabic: false),
          RichMathText(text: problem.detailedSolution!, isArabic: false),
        ]),
      )));
      await settle(tester);
      expect(find.byType(RichMathText), findsNWidgets(2));
      expect(find.textContaining('Hoeveel is', findRichText: true), findsOneWidget);
      expect(find.textContaining('Eén plus één is twee', findRichText: true), findsOneWidget);
      // One inline formula per text.
      expect(find.byType(Math), findsNWidgets(2));
      expect(Directionality.of(tester.element(find.byType(RichMathText).first)), ui.TextDirection.ltr);
      expectNoArabic(tester, 'Dutch math text');
    });
  });
}

/// Serves already parsed translation catalogs without the platform asset bundle.
class _CatalogLoader extends AssetLoader {
  const _CatalogLoader(this.catalogs);

  final Map<String, Map<String, dynamic>> catalogs;

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      catalogs[locale.languageCode] ?? const {};
}
