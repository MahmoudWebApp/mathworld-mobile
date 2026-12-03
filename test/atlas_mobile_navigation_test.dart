import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/atlas_mobile_navigation.dart';
import 'package:mathworld_mobile/widgets/student_browse_navigation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main(){
  for(final ar in [true,false]){
    testWidgets('shared bottom navigation uses only short journey label ar=$ar',(tester)async{
      tester.view.physicalSize=const Size(390,844);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var selected=-1;
      await tester.pumpWidget(MaterialApp(
        locale:Locale(ar?'ar':'en'),
        supportedLocales:const [Locale('ar'),Locale('en')],
        localizationsDelegates:GlobalMaterialLocalizations.delegates,
        home:Builder(builder:(context)=>Scaffold(
          bottomNavigationBar:AtlasMobileNavigation(selectedIndex:1,
            destinations:studentNavigationDestinations(context),onSelected:(i)=>selected=i),
        )),
      ));
      await tester.pumpAndSettle();
      final bar=tester.widget<AtlasMobileNavigation>(find.byType(AtlasMobileNavigation));
      final short=ar?'رحلتي':'My Journey';
      expect(bar.destinations.length,5);
      expect(bar.destinations[1].label,short);
      expect(find.text(short),findsOneWidget);
      expect(find.text(ar?'رحلتي التعليمية':'My Learning Journey'),findsNothing);
      final semantics=tester.ensureSemantics();
      try{await tester.tap(find.bySemanticsLabel(short));}finally{semantics.dispose();}
      expect(selected,1);
      expect(tester.takeException(),isNull);
    });
  }
  for(final width in [320.0,390.0,430.0,768.0]){
    for(final ar in [true,false]){
      for(final dark in [true,false]){
        testWidgets('fixed navigation $width ar=$ar dark=$dark large text',(tester)async{
          tester.view.devicePixelRatio=1;
          tester.view.physicalSize=Size(width,800);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final semantics=tester.ensureSemantics();
          try {
          final labels=ar?['الرئيسية','رحلتي','الفئات','المفضلة','الإعدادات']:['Home','My Journey','Topics','Favorites','Settings'];
          var current=0;
          await tester.pumpWidget(MaterialApp(theme:dark?ThemeData.dark():ThemeData.light(),
            home:Directionality(textDirection:ar?TextDirection.rtl:TextDirection.ltr,
              child:MediaQuery(data:MediaQueryData(size:Size(width,800),textScaler:TextScaler.linear(2),disableAnimations:true,padding:const EdgeInsets.only(bottom:24)),
                child:StatefulBuilder(builder:(context,setState)=>Scaffold(body:Center(child:Text('PAGE $current')),
                  bottomNavigationBar:AtlasMobileNavigation(selectedIndex:current,onSelected:(i)=>setState(()=>current=i),
                    destinations:[for(final label in labels)NavigationDestination(icon:const Icon(Icons.book_outlined),label:label)]),
                )),
              ),
            ),
          ));
          await tester.pumpAndSettle();
          for(final i in [3,1,4,0]){
            final destination=find.bySemanticsLabel(labels[i]);
            expect(destination,findsOneWidget);
            expect(tester.getSize(destination).width,greaterThanOrEqualTo(48));
            await tester.tap(destination);
            await tester.pumpAndSettle();
            expect(find.text('PAGE $i'),findsOneWidget);
            expect(find.text(labels[i]),findsOneWidget,reason:'Full selected label stays visible');
            final bar=tester.getRect(find.byType(AtlasMobileNavigation));
            expect(bar.height,lessThan(280),reason:'Keep content area available for every selected tab');
            expect(tester.takeException(),isNull);
          }
          final bar=tester.getRect(find.byType(AtlasMobileNavigation));
          expect(bar.bottom,800);
          expect(bar.height,lessThan(280));
          } finally {
            semantics.dispose();
          }
        });
      }
    }
  }
}
