import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:mathworld_mobile/core/network/api_client.dart';
import 'package:mathworld_mobile/core/errors/app_exception.dart';
import 'package:mathworld_mobile/providers/learning_tracks_provider.dart';
import 'package:mathworld_mobile/widgets/learning_track_workspace.dart';
class _SelectionApi implements ApiClient {
  final writes = <Map<String,dynamic>>[];
  Map<String,dynamic> result = {};
  bool fail = false;

  @override
  Future<Response<dynamic>> put(String path, {
    Map<String,dynamic>? data, bool handleUnauthorized=true,
  }) async {
    writes.add({'path':path,'data':data});
    if (fail) throw StateError('Fixture network failure');
    return Response<dynamic>(requestOptions:RequestOptions(path:path),
      data:{'Data':result});
  }

  @override
  dynamic noSuchMethod(Invocation invocation)=>super.noSuchMethod(invocation);
}

void main(){
  const primary = TrackCatalog(true,[
    {'Id':1,'StageId':1,'ProblemsCount':10},
    {'Id':2,'StageId':1,'ProblemsCount':12},
  ]);
  const middle = TrackCatalog(true,[{'Id':7,'StageId':2,'ProblemsCount':15}]);
  test('stage selection distinguishes published, empty and legacy catalogs',(){
    expect(stageSelectionMode(primary),StageSelectionMode.publishedTracks);
    expect(stageSelectionMode(const TrackCatalog(true,[])),StageSelectionMode.noPublishedTracks);
    expect(stageSelectionMode(const TrackCatalog(false,[])),StageSelectionMode.legacyStage);
  });
  test('same-stage grade and different-stage track write only the selected ID',()async{
    final api=_SelectionApi()..result={'StageId':1,'TrackId':2};
    await savePublishedTrackSelection(api,catalog:primary,stageId:1,trackId:2);
    api.result={'StageId':2,'TrackId':7};
    await savePublishedTrackSelection(api,catalog:middle,stageId:2,trackId:7);
    expect(api.writes,[
      {'path':'/users/learning-track','data':{'TrackId':2}},
      {'path':'/users/learning-track','data':{'TrackId':7}},
    ]);
  });
  test('unpublished, empty, legacy or cross-stage track cannot write',()async{
    final api=_SelectionApi();
    for(final candidate in [
      (catalog:primary,stage:1,track:99),
      (catalog:primary,stage:2,track:1),
      (catalog:const TrackCatalog(true,[]),stage:1,track:1),
      (catalog:const TrackCatalog(false,[]),stage:1,track:1),
    ]){
      await expectLater(savePublishedTrackSelection(api,catalog:candidate.catalog,
        stageId:candidate.stage,trackId:candidate.track),throwsA(isA<AppException>()));
    }
    expect(api.writes,isEmpty);
  });
  test('mismatched stage or track and network failure never confirm selection',()async{
    final api=_SelectionApi();
    for(final response in [{'StageId':2,'TrackId':2},{'StageId':1,'TrackId':99},<String,dynamic>{}]){
      api.result=response;
      await expectLater(savePublishedTrackSelection(api,catalog:primary,stageId:1,trackId:2),
        throwsA(isA<AppException>()));
    }
    api.fail=true;
    await expectLater(savePublishedTrackSelection(api,catalog:primary,stageId:1,trackId:2),
      throwsStateError);
    expect(api.writes,hasLength(4));
  });
  test('restart requires complete unlocked topics and exact track',(){
    final detail=<String,dynamic>{'Categories':[{'Id':1,'ProblemsCount':5},{'Id':2,'ProblemsCount':5}]};
    Map<String,dynamic> progress({int track=9,int solved=5,bool locked=false,bool enabled=true})=>{
      'TrackId':track,'TrackPracticeIsolationEnabled':enabled,'ProblemsCount':10,'Solved':10,
      'Categories':[{'CategoryId':1,'Solved':5,'IsLocked':false},{'CategoryId':2,'Solved':solved,'IsLocked':locked}],
    };
    expect(canRestartTrackPractice(detail,progress(),9),isTrue);
    expect(canRestartTrackPractice(detail,progress(solved:4),9),isFalse);
    expect(canRestartTrackPractice(detail,progress(locked:true),9),isFalse);
    expect(canRestartTrackPractice(detail,progress(track:8),9),isFalse);
    expect(canRestartTrackPractice(detail,progress(enabled:false),9),isFalse);
    expect(canRestartTrackPractice(detail,progress(solved:4),9,categoryId:1),isTrue);
    expect(canRestartTrackPractice(detail,progress(solved:4),9,categoryId:2),isFalse);
    expect(canRestartTrackPractice(detail,progress(),9,categoryId:3),isFalse);
    expect(canRestartTrackPractice(detail,null,9),isFalse);
  });
  test('direct station entry verifies stage, track, inventory and explicit unlocked access',(){
    final detail=<String,dynamic>{'Track':{'Id':9,'StageId':2},'Categories':[{'Id':1,'ProblemsCount':5},{'Id':2,'ProblemsCount':0}]};
    Map<String,dynamic> progress({int stage=2,int track=9,Object? locked=false})=>{
      'StageId':stage,'TrackId':track,'Categories':[{'CategoryId':1,'IsLocked':locked},{'CategoryId':2,'IsLocked':false}],
    };
    expect(canOpenTrackStation(detail,progress(),9,1,2),isTrue);
    expect(canOpenTrackStation(detail,progress(locked:true),9,1,2),isFalse);
    expect(canOpenTrackStation(detail,progress(locked:null),9,1,2),isFalse);
    expect(canOpenTrackStation(detail,progress(stage:3),9,1,2),isFalse);
    expect(canOpenTrackStation(detail,progress(track:8),9,1,2),isFalse);
    expect(canOpenTrackStation(detail,progress(),9,2,2),isFalse);
    expect(canOpenTrackStation(detail,progress(),9,1,3),isFalse);
    expect(canOpenTrackStation(null,progress(),9,1,2),isFalse);
  });
  test('disabled or empty tracks preserve legacy catalog',(){
    expect(TrackCatalog.fromJson({'Enabled':false,'Items':[]}).enabled,isFalse);
    final catalog=TrackCatalog.fromJson({'Enabled':true,'Items':[{'Id':1,'ProblemsCount':0},{'Id':2,'ProblemsCount':3}]});
    expect(catalog.items.single['Id'],2);
    expect(trackText({'NameAr':'الصف الأول','NameEn':'Grade 1'},'Name',true),'الصف الأول');
  });
}
