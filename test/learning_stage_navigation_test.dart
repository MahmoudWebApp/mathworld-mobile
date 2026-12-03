import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/config/app_routes.dart';
import 'package:mathworld_mobile/core/network/api_client.dart';
import 'package:mathworld_mobile/models/stage.dart';
import 'package:mathworld_mobile/models/user.dart';
import 'package:mathworld_mobile/providers/auth_provider.dart';
import 'package:mathworld_mobile/providers/learning_tracks_provider.dart';
import 'package:mathworld_mobile/providers/repositories_provider.dart';
import 'package:mathworld_mobile/providers/stages_provider.dart';
import 'package:mathworld_mobile/repositories/auth_repository.dart';
import 'package:mathworld_mobile/screens/stages/learning_stage_screen.dart';
import 'package:mathworld_mobile/screens/settings/settings_screen.dart';
import 'package:mathworld_mobile/widgets/learning_track_workspace.dart';

class _Api implements ApiClient {
  int stage=1, track=1;
  bool reject=false, mismatch=false;
  final writes=<int>[];
  @override
  Stream<void> get sessionExpiredStream => const Stream<void>.empty();
  @override
  Future<Response<dynamic>> put(String path,{Map<String,dynamic>? data,bool handleUnauthorized=true}) async {
    expect(path,'/users/learning-track');
    final selected=data!['TrackId'] as int;
    writes.add(selected);
    if(reject)throw StateError('Fixture failure');
    if(mismatch)return Response<dynamic>(requestOptions:RequestOptions(path:path),data:{'Data':{'TrackId':999,'StageId':1}});
    stage=selected==7?2:1;
    track=selected;
    return Response<dynamic>(requestOptions:RequestOptions(path:path),data:{'Data':{'TrackId':track,'StageId':stage}});
  }
  @override
  dynamic noSuchMethod(Invocation invocation)=>super.noSuchMethod(invocation);
}
class _Repository implements AuthRepository {
  final _Api api;
  final legacyWrites=<int>[];
  _Repository(this.api);
  @override
  Future<User?> restoreSession() async => User(id:42,fullName:'Fixture',email:'fixture@example.invalid',
    role:'Student',subscriptionType:'Premium',currentStageId:api.stage);
  @override
  Future<User> chooseLearningStage(User user,int stageId) async {
    legacyWrites.add(stageId);
    api.stage=stageId;
    return user.copyWith(currentStageId:stageId);
  }
  @override
  dynamic noSuchMethod(Invocation invocation)=>super.noSuchMethod(invocation);
}
// Observe the real auth transaction without replacing it. The selection UI
// localizes errors, so keep the fixture's original exception and stack for CI.
class _ObservedAuthNotifier extends AuthNotifier {
  _ObservedAuthNotifier(Ref ref,AuthRepository repository,ApiClient api)
      : super(ref,repository,api);
  Object? selectionError;
  StackTrace? selectionStack;
  @override
  Future<void> chooseLearningStage(int stageId) async {
    try {
      await super.chooseLearningStage(stageId);
    } catch (error,stack) {
      selectionError=error;
      selectionStack=stack;
      rethrow;
    }
  }
}
const _stages=[
  Stage(id:1,nameAr:'ابتدائية',nameEn:'Primary',order:1),
  Stage(id:2,nameAr:'إعدادية',nameEn:'Middle',order:2),
];
TrackCatalog _catalog(int id)=>TrackCatalog(true,id==1?[
  {'Id':1,'StageId':1,'NameAr':'الصف الأول','NameEn':'Grade one','ProblemsCount':10},
  {'Id':2,'StageId':1,'NameAr':'الصف الثاني','NameEn':'Grade two','ProblemsCount':10},
]:[
  {'Id':7,'StageId':2,'NameAr':'الصف السابع','NameEn':'Grade seven','ProblemsCount':10},
]);

void main(){
  for(final scenario in ['same','different','cancel','back','empty','legacy','network','mismatch','rejected']){
    testWidgets('stage screen selection route: $scenario',(tester)async{
      tester.view.physicalSize=const Size(390,844);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api=_Api()
        ..reject=(scenario=='rejected')
        ..mismatch=(scenario=='mismatch');
      final repo=_Repository(api);
      late _ObservedAuthNotifier observed;
      final container=ProviderContainer(overrides:[
        authProvider.overrideWith((ref)=>observed=_ObservedAuthNotifier(ref,repo,api)),
        apiClientProvider.overrideWithValue(api),
        authRepositoryProvider.overrideWithValue(repo),
        stagesProvider.overrideWith((ref)async=>_stages),
        publishedTracksProvider.overrideWith((ref,id)async{
          if(id==2&&scenario=='empty')return const TrackCatalog(true,[]);
          if(id==2&&scenario=='legacy')return const TrackCatalog(false,[]);
          if(id==2&&scenario=='network')throw StateError('Fixture catalog failure');
          return _catalog(id);
        }),
        trackSelectionProvider.overrideWith((ref)async=>{'TrackId':api.track,'StageId':api.stage}),
      ]);
      addTearDown(container.dispose);
      final ar=scenario=='same'||scenario=='cancel'||scenario=='network';
      await tester.pumpWidget(UncontrolledProviderScope(container:container,child:MaterialApp(
        locale:Locale(ar?'ar':'en'),supportedLocales:const [Locale('ar'),Locale('en')],
        localizationsDelegates:GlobalMaterialLocalizations.delegates,
        routes:{AppRoutes.home:(_)=>const Scaffold(body:Text('HOME FIXTURE')),
          AppRoutes.learningStage:(_)=>const LearningStageScreen()},
        home:const Scaffold(body:LearningStageSettingsEntry(color:Colors.purple,stageName:'Primary')),
      )));
      await tester.pumpAndSettle();
      final entry=find.text(ar?'المرحلة والصف':'Stage and grade');
      expect(entry,findsOneWidget);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.byType(LearningStageScreen),findsOneWidget);
      expect(api.writes,isEmpty);
      final different=['different','empty','legacy','network'].contains(scenario);
      if(different){
        await tester.tap(find.text(ar?'إعدادية':'Middle'));
        await tester.pumpAndSettle();
      }
      final proceed=find.text(ar?'متابعة':'Continue');
      await tester.ensureVisible(proceed);
      await tester.tap(proceed);
      await tester.pumpAndSettle();
      expect(api.writes,isEmpty);
      if(scenario=='empty'||scenario=='network'){
        expect(find.byType(LearningTrackWorkspace),findsNothing);
        expect(find.byType(SnackBar),findsOneWidget);
        expect(repo.legacyWrites,isEmpty);
        expect(api.stage,1);
      }else if(scenario=='legacy'){
        expect(repo.legacyWrites,[2]);
        expect(observed.selectionError,isNull,reason:'Original legacy stage exception: ${observed.selectionError}\n${observed.selectionStack}');
        expect(container.read(authProvider).user?.currentStageId,2);
        expect(find.text('HOME FIXTURE'),findsOneWidget);
      }else{
        expect(find.byType(LearningTrackWorkspace),findsOneWidget);
        expect(find.text(ar?'اختر الصف أو المستوى':'Choose grade or level'),findsOneWidget);
        expect(repo.legacyWrites,isEmpty);
        if(scenario=='cancel'||scenario=='back'){
          if(scenario=='cancel'){
            await tester.tap(find.text(ar?'إلغاء':'Cancel'));
          }else{
            await tester.pageBack();
          }
          await tester.pumpAndSettle();
          expect(find.byType(LearningStageScreen),findsOneWidget);
          expect(find.byType(LearningTrackWorkspace),findsNothing);
          expect(api.writes,isEmpty);
          expect(api.stage,1);
        }else{
          final grade=different?'Grade seven':ar?'الصف الثاني':'Grade two';
          await tester.tap(find.text(grade));
          await tester.pumpAndSettle();
          expect(api.writes,[different?7:2]);
          if(scenario=='rejected'||scenario=='mismatch'){
            expect(find.byType(LearningTrackWorkspace),findsOneWidget);
            expect(find.text('HOME FIXTURE'),findsNothing);
            expect(api.stage,1);
          }else{
            expect(find.text('HOME FIXTURE'),findsOneWidget);
            expect(container.read(authProvider).user?.currentStageId,different?2:1);
            expect(container.read(authProvider).user?.subscriptionType,'Premium');
            expect(container.read(authProvider).user?.id,42);
          }
        }
      }
      expect(tester.takeException(),isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  }
}
