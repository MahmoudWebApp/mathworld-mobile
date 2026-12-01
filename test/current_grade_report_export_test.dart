import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/core/network/api_client.dart';
import 'package:mathworld_mobile/services/premium_analytics_service.dart';

class _BinaryApi implements ApiClient {
  String? path;
  Map<String,dynamic>? params;
  List<int> bytes = [];
  @override
  Future<List<int>> getBinary(String path,{Map<String,dynamic>? queryParameters}) async {
    this.path=path;
    params=queryParameters;
    return bytes;
  }
  @override
  dynamic noSuchMethod(Invocation invocation)=>super.noSuchMethod(invocation);
}

void main(){
  test('grade PDF and Excel use the same explicit shared-practice scope',() async {
    final api=_BinaryApi();
    final service=PremiumAnalyticsService(api);
    for(final pdf in [true,false]){
      api.bytes=pdf?[37,80,68,70,45]:[80,75,3,4];
      expect(await service.exportCurrentGrade(language:'ar',stageId:2,trackId:7,pdf:pdf),api.bytes);
      expect(api.path,'/users/current-grade-report/export.${pdf?'pdf':'xlsx'}');
      expect(api.params,{'lang':'ar','stageId':2,'trackId':7,'allowSharedPractice':true});
    }
    api.bytes=[123,125];
    await expectLater(service.exportCurrentGrade(language:'en',stageId:2,trackId:7,pdf:true),throwsFormatException);
    await expectLater(service.exportCurrentGrade(language:'en',stageId:2,trackId:7,pdf:false),throwsFormatException);
  });
}
