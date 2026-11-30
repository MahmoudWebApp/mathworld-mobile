import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/mobile_section.dart';
import 'package:mathworld_mobile/config/design_tokens.dart';

void main(){
  testWidgets('shared section title uses branded gradient',(tester)async{
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:MobileSectionTitle(title:'Reports'))));
    final mask=find.descendant(of:find.byType(MobileSectionTitle),matching:find.byType(ShaderMask));
    expect(mask,findsOneWidget);
    expect(find.text('Reports'),findsOneWidget);
  });
  testWidgets('mobile panels use branded borders even with a black outlineVariant',(tester)async{
    for(final brightness in [Brightness.light,Brightness.dark]){
      final scheme=ColorScheme.fromSeed(seedColor:AppColors.brandPurple,brightness:brightness).copyWith(outlineVariant:Colors.black);
      await tester.pumpWidget(MaterialApp(themeAnimationDuration:Duration.zero,theme:ThemeData(colorScheme:scheme),home:const Scaffold(body:MobilePanel(child:Text('Panel')))));
      final panel=find.descendant(of:find.byType(MobilePanel),matching:find.byType(DecoratedBox));
      final decoration=tester.widget<DecoratedBox>(panel.first).decoration as BoxDecoration;
      final border=decoration.border as Border;
      expect(border.top.color,brightness==Brightness.dark?AppColors.darkBorder:AppColors.lightBorder);
      expect(border.top.color,isNot(Colors.black));
      expect(tester.takeException(),isNull);
    }
  });

  testWidgets('gold medal uses yellow artwork and green earned indicator',(tester)async{
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:MobileMedal(icon:Icons.emoji_events_rounded,earned:true))));
    expect(find.byIcon(Icons.check_circle),findsOneWidget);
    expect(find.byIcon(Icons.emoji_events_rounded),findsOneWidget);
    expect(tester.widget<Icon>(find.byIcon(Icons.emoji_events_rounded)).color,AppColors.rewardGold);
    expect(tester.widget<Icon>(find.byIcon(Icons.check_circle)).color,AppColors.success);
    final frame=find.descendant(of:find.byType(MobileMedal),matching:find.byType(CustomPaint));
    expect(frame,findsOneWidget);
    expect(tester.widget<CustomPaint>(frame).painter,isNotNull);
    expect(tester.getSize(frame),const Size(48,48));
    expect(tester.takeException(),isNull);
  });
  testWidgets('flat action row fits a narrow screen with large text',(tester)async{
    await tester.pumpWidget(MaterialApp(home:MediaQuery(data:const MediaQueryData(size:Size(320,640),textScaler:TextScaler.linear(1.4)),child:Scaffold(body:Align(alignment:Alignment.topCenter,child:SizedBox(width:288,child:MobilePanel(padding:EdgeInsets.zero,child:MobileActionRow(icon:Icons.school,color:Colors.purple,title:'Current grade reports',subtitle:'Your progress in this grade',onTap:(){}))))))));
    expect(find.text('Current grade reports'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });

  testWidgets('progress starts at the real value, animates updates and honors reduced motion',(tester)async{
    Widget app(double value,{bool reduced=false})=>MaterialApp(home:Scaffold(body:MediaQuery(
      data:MediaQueryData(disableAnimations:reduced),
      child:Align(alignment:Alignment.topCenter,child:SizedBox(width:200,child:LearningProgressBar(value:value))),
    )));
    double displayed()=>tester.widget<FractionallySizedBox>(find.descendant(of:find.byType(LearningProgressBar),matching:find.byType(FractionallySizedBox))).widthFactor!;
    await tester.pumpWidget(app(.4));
    expect(displayed(),.4);
    await tester.pumpWidget(app(.8));
    expect(displayed(),.4);
    await tester.pump(const Duration(milliseconds:100));
    expect(displayed(),greaterThan(.4));
    expect(displayed(),lessThan(.8));
    await tester.pumpAndSettle();
    expect(displayed(),.8);
    await tester.pumpWidget(app(.2,reduced:true));
    expect(displayed(),.2);
    expect(tester.takeException(),isNull);
  });

  testWidgets('learning progress is gray at zero, gold during progress and green at completion',(tester)async{
    for(final direction in [TextDirection.ltr,TextDirection.rtl]){
      for(final value in [0.0,.4,1.0]){
        await tester.pumpWidget(MaterialApp(home:Scaffold(body:Directionality(textDirection:direction,child:Align(alignment:Alignment.topCenter,child:SizedBox(width:200,child:LearningProgressBar(value:value)))))));
        await tester.pumpAndSettle();
        final fill=find.descendant(of:find.byType(LearningProgressBar),matching:find.byType(FractionallySizedBox));
        expect(tester.widget<FractionallySizedBox>(fill).widthFactor,value);
        final color=find.descendant(of:fill,matching:find.byType(ColoredBox));
        expect(tester.widget<ColoredBox>(color).color,value==1?AppColors.success:AppColors.rewardGoldBright);
        expect(tester.getSize(color).width,closeTo(200*value,.01));
        expect(tester.takeException(),isNull);
      }
    }
  });
}
