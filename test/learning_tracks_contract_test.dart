import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/providers/learning_tracks_provider.dart';
import 'package:mathworld_mobile/widgets/learning_track_workspace.dart';
void main(){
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
  test('learning goals and example titles never mix stations',(){
    final detail=<String,dynamic>{
      'Skills':[{'Id':10,'CategoryId':1},{'Id':11,'CategoryId':2}],
      'Examples':[{'Id':20,'CategoryId':2},{'Id':21,'CategoryId':1}],
    };
    expect(publishedStationRows(detail,'Skills',1).single['Id'],10);
    expect(publishedStationRows(detail,'Examples',1).single['Id'],21);
    expect(publishedStationRows(detail,'Skills',3),isEmpty);
    expect(publishedStationRows({},'Examples',1),isEmpty);
  });
  test('disabled or empty tracks preserve legacy catalog',(){
    expect(TrackCatalog.fromJson({'Enabled':false,'Items':[]}).enabled,isFalse);
    final catalog=TrackCatalog.fromJson({'Enabled':true,'Items':[{'Id':1,'ProblemsCount':0},{'Id':2,'ProblemsCount':3}]});
    expect(catalog.items.single['Id'],2);
    expect(trackText({'NameAr':'الصف الأول','NameEn':'Grade 1'},'Name',true),'الصف الأول');
  });
}
