import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/core/network/api_client.dart';
import 'package:mathworld_mobile/providers/auth_provider.dart';
import 'package:mathworld_mobile/providers/learning_tracks_provider.dart';
import 'package:mathworld_mobile/providers/premium_reports_provider.dart';
import 'package:mathworld_mobile/providers/repositories_provider.dart';
import 'package:mathworld_mobile/providers/stage_category_access_provider.dart';

final _scope=StateProvider<StudentReadScope>((ref)=>(id:1,stage:2,plan:'Premium',role:'student'));
final _track=StateProvider<int>((ref)=>7);

class _Api implements ApiClient {
  int reports=0;
  int entitlements=0;
  int owner=1;
  int stage=2;
  int track=7;
  bool premium=true;
  String progressScope='SharedStagePracticeCycle';
  String historyScope='SharedPracticeAndRecordedTrackAttempts';
  @override
  Future<Response<dynamic>> get(String path,{Map<String,dynamic>? queryParameters,
    bool handleUnauthorized=true}) async {
    final Map<String,dynamic> data;
    if(path=='/users/current-grade-report'){
      reports++;
      expect(queryParameters, {'allowSharedPractice':true,'includeRecent':false});
      data={'TrackId':track,'StageId':stage,'MetricsScope':'CurrentTrack',
        'ProgressScope':progressScope,
        'HistoryScope':historyScope,'Points':owner*10};
    }else if(path=='/users/subscription'){
      entitlements++;
      data={'IsPremium':premium};
    }else{
      throw StateError('Unexpected path: $path');
    }
    return Response<dynamic>(data:{'Data':data},requestOptions:RequestOptions(path:path));
  }
  @override
  dynamic noSuchMethod(Invocation invocation)=>super.noSuchMethod(invocation);
}
void main(){
  test('warm report is reused; account and grade changes invalidate it',() async {
    final api=_Api();
    final container=ProviderContainer(overrides:[
      studentReadScopeProvider.overrideWith((ref)=>ref.watch(_scope)),
      trackSelectionProvider.overrideWith((ref) async {
        final s=ref.watch(_scope);
        final id=ref.watch(_track);
        return {'StageId':s.stage,'TrackId':id};
      }),
      apiClientProvider.overrideWithValue(api),
    ]);
    addTearDown(container.dispose);
    final first=container.listen(currentGradeReportProvider,(_,__) {});
    expect((await container.read(currentGradeReportProvider.future))['Points'],10);
    first.close();
    await container.pump();
    final second=container.listen(currentGradeReportProvider,(_,__) {});
    addTearDown(second.close);
    expect((await container.read(currentGradeReportProvider.future))['Points'],10);
    expect(api.reports,1);

    api.owner=2;
    container.read(_scope.notifier).state=(id:2,stage:2,plan:'Premium',role:'student');
    await container.pump();
    expect((await container.read(currentGradeReportProvider.future))['Points'],20);
    expect(api.reports,2);

    api.track=8;
    container.read(_track.notifier).state=8;
    await container.pump();
    expect((await container.read(currentGradeReportProvider.future))['TrackId'],8);
    expect(api.reports,3);

    // Never present mixed practice/history scope as a canonical report.
    api.historyScope='RecordedTrackAttempts';
    container.invalidate(currentGradeReportProvider);
    await expectLater(container.read(currentGradeReportProvider.future),throwsFormatException);
    api.progressScope='CurrentPracticeCycle';
    container.invalidate(currentGradeReportProvider);
    expect((await container.read(currentGradeReportProvider.future))['ProgressScope'],'CurrentPracticeCycle');

    // Explicit mismatched stage must not produce a usable report.
    api.stage=3;
    container.invalidate(currentGradeReportProvider);
    await expectLater(container.read(currentGradeReportProvider.future),throwsFormatException);
  });

  test('a signed-out or non-student scope cannot reuse Premium entitlement',() async {
    final api=_Api();
    final container=ProviderContainer(overrides:[
      studentReadScopeProvider.overrideWith((ref)=>ref.watch(_scope)),
      apiClientProvider.overrideWithValue(api),
    ]);
    addTearDown(container.dispose);
    final sub=container.listen(studentPremiumProvider,(_,__) {});
    addTearDown(sub.close);
    expect(await container.read(studentPremiumProvider.future),isTrue);
    expect(api.entitlements,1);
    container.read(_scope.notifier).state=(id:null,stage:null,plan:null,role:null);
    await container.pump();
    expect(await container.read(studentPremiumProvider.future),isFalse);
    expect(api.entitlements,1);
    api.premium=false;
    container.read(_scope.notifier).state=(id:2,stage:2,plan:'Free',role:'student');
    await container.pump();
    expect(await container.read(studentPremiumProvider.future),isFalse);
    expect(api.entitlements,2);
  });
}
