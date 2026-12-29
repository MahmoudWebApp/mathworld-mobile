import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:mathworld_mobile/models/problem_visual.dart';
import 'package:mathworld_mobile/widgets/original_problem_visual.dart';
import 'package:mathworld_mobile/models/problem.dart';

const questionPng='iVBORw0KGgoAAAANSUhEUgAAAFAAAAAoCAIAAADmAupWAAAAS0lEQVR4nO3PAQkAIBDAQOMYzMQmMoawP1iA3drnjmp9PwAGBgYGBgYeE3A94HrA9YDrAdcDrgdcD7gecD3gesD1gOsB1wOuB1zvAb/JGAB1wBwIAAAAAElFTkSuQmCC';
const solutionPng='iVBORw0KGgoAAAANSUhEUgAAAFAAAAAoCAIAAADmAupWAAAAS0lEQVR4nO3PAQkAIBDAQOMYzOzmMIawP1iA3bpnj2p9PwAGBgYGBgYeE3A94HrA9YDrAdcDrgdcD7gecD3gesD1gOsB1wOuB1zvAXCzEg84hhGXAAAAAElFTkSuQmCC';

Map<String,dynamic> fixture(String scope,String locale)=>{'ProblemId':1,'Scope':scope,'Locale':locale,'AltText':'Synthetic '+scope+' '+locale,
  'Width':80,'Height':40,'PngBase64':scope=='question'?questionPng:solutionPng};

void main(){
  for(final locale in ['ar','en','nl']){
    for(final brightness in [Brightness.light,Brightness.dark]){
      testWidgets('original PNG widget binds locale, scope and problem $locale $brightness',(tester) async {
        final v=ProblemVisual.parse(fixture('question',locale),scope:'question',languageCode:locale,problemId:1);
        expect(v,isNotNull);
        Widget app(int id,String scope,String language)=>MaterialApp(theme:ThemeData(brightness:brightness),
          locale:Locale(language),supportedLocales:const [Locale('ar'),Locale('en'),Locale('nl')],
          localizationsDelegates:GlobalMaterialLocalizations.delegates,
          home:Scaffold(body:Directionality(textDirection:language=='ar'?TextDirection.rtl:TextDirection.ltr,
            child:SizedBox(width:320,child:OriginalProblemVisual(visual:v,problemId:id,scope:scope,isArabic:language=='ar')))));
        await tester.pumpWidget(app(1,'question',locale));
        await tester.pumpAndSettle();
        expect(find.byType(Image),findsOneWidget);
        final image=tester.widget<Image>(find.byType(Image));
        expect((image.image as MemoryImage).bytes,orderedEquals(base64Decode(questionPng)));
        expect(find.byWidgetPredicate((w)=>w is Semantics && w.properties.label=='Synthetic question '+locale),findsOneWidget);
        await tester.pumpWidget(app(2,'question',locale));
        await tester.pumpAndSettle();
        expect(find.byType(Image),findsNothing);
        await tester.pumpWidget(app(1,'solution',locale));
        await tester.pumpAndSettle();
        expect(find.byType(Image),findsNothing);
        await tester.pumpWidget(app(1,'question',locale=='ar'?'en':'ar'));
        await tester.pumpAndSettle();
        expect(find.byType(Image),findsNothing);
        expect(tester.takeException(),isNull);
      });
    }
  }
  test('wrong-answer payload discards even a valid solution image',(){
    for (final locale in ['ar','en','nl']) {
      final data=<String,dynamic>{'IsCorrect':false,'IsSolved':false,'SolutionVisual':fixture('solution',locale)};
      expect(AnswerResult.fromJson(data,languageCode:locale).solutionVisual,isNull);
      final correct=AnswerResult.fromJson({...data,'IsCorrect':true,'IsSolved':true},languageCode:locale);
      expect(correct.solutionVisual?.scope,'solution');
      expect(correct.copyWith(isCorrect:false).solutionVisual,isNull);
    }
  });
}
