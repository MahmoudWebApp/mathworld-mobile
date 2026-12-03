import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mathworld_mobile/providers/auth_provider.dart';
import 'package:mathworld_mobile/widgets/student_browse_navigation.dart';
import 'package:mathworld_mobile/widgets/atlas_mobile_navigation.dart';

void main(){
  testWidgets('browse tab returns to exact existing shell and rejects stale scope',(tester)async{
    final registry=StudentShellNavigation();
    const StudentReadScope scope=(id:1,stage:1,plan:'Free',role:'student');
    const StudentReadScope other=(id:2,stage:1,plan:'Free',role:'student');
    final navigator=GlobalKey<NavigatorState>();
    late StudentShellBinding binding;
    var selected=0,homeBuilds=0;
    await tester.pumpWidget(ProviderScope(overrides:[
      studentReadScopeProvider.overrideWithValue(scope),
      studentShellNavigationProvider.overrideWithValue(registry),
    ],child:MaterialApp(navigatorKey:navigator,home:StatefulBuilder(builder:(context,setState){
      homeBuilds++;
      if(homeBuilds==1){
        binding=StudentShellBinding(route:ModalRoute.of(context)!,scope:scope,onSelected:(i)=>setState(()=>selected=i));
        registry.attach(binding);
      }
      return Scaffold(body:Column(children:[
        Text('HOME $selected'),
        TextButton(onPressed:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>const Scaffold(body:Text('BROWSE'),bottomNavigationBar:StudentBrowseNavigation(parentIndex:2)))),child:const Text('Open browse')),
      ]));
    }))));
    await tester.tap(find.text('Open browse'));
    await tester.pumpAndSettle();
    expect(find.byType(AtlasMobileNavigation),findsOneWidget);
    expect(registry.select(navigator.currentState!,other,3),isFalse);
    const StudentReadScope upgraded=(id:1,stage:2,plan:'Premium',role:'student');
    expect(binding.updateScope(other),isFalse);
    expect(binding.updateScope(upgraded),isTrue);
    expect(registry.matching(navigator.currentState!,scope),isNull);
    expect(registry.matching(navigator.currentState!,upgraded),same(binding));
    expect(binding.updateScope(scope),isTrue);
    expect(find.text('BROWSE'),findsOneWidget);
    final bar=tester.widget<AtlasMobileNavigation>(find.byType(AtlasMobileNavigation));
    bar.onSelected(3);
    await tester.pumpAndSettle();
    expect(find.text('HOME 3'),findsOneWidget);
    expect(find.text('BROWSE'),findsNothing);
    expect(navigator.currentState!.canPop(),isFalse);
    registry.detach(binding);
    expect(registry.select(navigator.currentState!,scope,1),isFalse);
  });
}
