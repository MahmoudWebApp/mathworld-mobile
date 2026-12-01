import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/widgets/mobile_release_gate.dart';

void main(){
  const package='com.mathworld.mathworld_mobile';
  const base=<String,dynamic>{
    'Revision':3,'Action':'required','LatestVersion':'1.4.0','LatestBuild':5,'MinimumBuild':3,
    'StoreUrl':'https://play.google.com/store/apps/details?id=com.mathworld.mathworld_mobile',
    'NotesAr':'تحديث جديد','NotesEn':'New update',
  };
  test('required and optional policies respect installed build',(){
    expect(MobileReleaseDecision.parse(base,'android',2,package)?.action,'required');
    expect(MobileReleaseDecision.parse(base,'android',3,package),isNull);
    expect(MobileReleaseDecision.parse({...base,'Action':'optional'},'android',3,package)?.action,'optional');
    expect(MobileReleaseDecision.parse({...base,'Action':'optional'},'android',5,package),isNull);
    expect(MobileReleaseDecision.parse({...base,'MinimumBuild':6},'android',1,package),isNull);
    expect(MobileReleaseDecision.parse({...base,'Action':'none'},'android',1,package),isNull);
  });
  test('only official store and exact Android package may block the app',(){
    for(final link in ['https://example.com/app','https://play.google.com.evil.example/store/apps/details?id=$package','https://play.google.com/store/apps/details?id=com.example.other','http://play.google.com/store/apps/details?id=$package','https://play.google.com/store/apps/details?id=$package#other']){
      expect(MobileReleaseDecision.parse({...base,'StoreUrl':link},'android',1,package),isNull);
    }
    expect(MobileReleaseDecision.parse({...base,'StoreUrl':'https://apps.apple.com/us/app/maths/id123456'},'ios',1,package)?.action,'required');
    expect(MobileReleaseDecision.parse(base,'ios',1,package),isNull);
  });
  test('maintenance requires bilingual content; malformed policies fail open',(){
    final m={'Revision':4,'Action':'maintenance','MaintenanceAr':'صيانة','MaintenanceEn':'Maintenance'};
    expect(MobileReleaseDecision.parse(m,'ios',1,package)?.action,'maintenance');
    expect(MobileReleaseDecision.parse({...m,'MaintenanceAr':''},'ios',1,package),isNull);
    expect(MobileReleaseDecision.parse(null,'ios',1,package),isNull);
    expect(MobileReleaseDecision.parse({'Revision':'1'},'ios',1,package),isNull);
  });
}
