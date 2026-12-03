import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/atlas_mobile_navigation.dart';

void main(){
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
          final labels=ar?['الرئيسية','رحلتي التعليمية','الفئات','المفضلة','الإعدادات']:['Home','My Learning Journey','Topics','Favorites','Settings'];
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
