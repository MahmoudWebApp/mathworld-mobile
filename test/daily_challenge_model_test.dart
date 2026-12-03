import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/models/daily_challenge.dart';

void main() {
  test('parses bilingual, server-selected optional daily practice', () {
    final result = DailyChallenge.fromJson({
      'DateUtc': '2026-11-17',
      'StageId': 2,
      'Total': 5,
      'Completed': 1,
      'Problems': [
        {
          'Id': 21, 'CategoryId': 4,
          'TitleAr': 'أوجد س',
          'TitleEn': 'Find x',
          'Points': 10, 'IsSolved': true,
        },
        {
          'Id': 22, 'CategoryId': 4,
          'TitleAr': 'حل المعادلة',
          'TitleEn': 'Solve equation',
          'Points': 10, 'IsSolved': false,
        },
      ],
    });
    expect(result.stageId, 2);
    expect(result.dateUtc, '2026-11-17');
    expect(result.total, 2);
    expect(result.completed, 1);
    expect(result.problems.first.getName('ar'), 'أوجد س');
    expect(result.problems.first.getName('en'), 'Find x');
  });

  test('empty inventory never invents challenge questions or quota', () {
    final result = DailyChallenge.fromJson({
      'StageId': 4, 'DateUtc': '2026-11-17',
      'Total': 5, 'Completed': 5, 'Problems': [],
    });
    expect(result.problems, isEmpty);
    expect(result.total, 0);
    expect(result.completed, 0);
  });

  test('wrong answer advances challenge but remains in error notebook', () {
    final result = DailyChallenge.fromJson({
      'StageId': 1, 'Problems': [
        {'Id': 8, 'TitleAr': 'مسألة', 'TitleEn': 'Problem',
         'IsAnswered': true, 'IsSolved': false},
        {'Id': 9, 'TitleAr': 'أخرى', 'TitleEn': 'Another',
         'IsAnswered': false, 'IsSolved': false},
      ],
    });
    expect(result.completed, 1);
    expect(result.correct, 0);
    expect(result.problems.first.isAnswered, true);
    expect(result.problems.first.isSolved, false);
  });

  test('daily continuation cannot cross day, stage, changed inventory or repeat a visited question',(){
    DailyChallenge make({String date='2026-12-03',int stage=1,int second=22,bool answered=false})=>DailyChallenge.fromJson({
      'DateUtc':date,'StageId':stage,'Problems':[{'Id':21,'IsAnswered':answered},{'Id':second}]});
    final original=make();
    expect(original.nextForSession(original,{}),21);
    expect(original.nextForSession(original,{21}),isNull);
    expect(make(answered:true).nextForSession(original,{21}),22);
    expect(make(answered:true,date:'2026-12-04').nextForSession(original,{21}),isNull);
    expect(make(answered:true,stage:2).nextForSession(original,{21}),isNull);
    expect(make(answered:true,second:99).nextForSession(original,{21}),isNull);
  });
  test('invalid daily inventory cannot open a question',(){
    DailyChallenge make(String date,int stage,List<int> ids)=>DailyChallenge.fromJson({
      'DateUtc':date,'StageId':stage,'Problems':[for(final id in ids){'Id':id}],
    });
    final valid=make('2026-12-03',1,[21,22]);
    expect(valid.isValidForStage(1),isTrue);
    expect(make('2026-12-03',1,[]).isValidForStage(1),isTrue);
    for(final invalid in [
      make('2026-12-03',2,[21,22]),
      make('2026-12-03',1,[21,21]),
      make('2026-12-03',1,[21,0]),
      make('2026-02-30',1,[21,22]),
      make('',1,[21,22]),
    ]){
      expect(invalid.isValidForStage(1),isFalse);
      expect(invalid.nextForSession(valid,{}),isNull);
    }
  });
  test('missing solved flag is not interpreted as solved', () {
    final result = DailyChallenge.fromJson({
      'StageId': 1,
      'Problems': [
        {'Id': 7, 'TitleAr': 'اختبار', 'TitleEn': 'Example'},
      ],
    });
    expect(result.problems.single.isSolved, false);
    expect(result.completed, 0);
  });
}
