// Copy into mathworld-mobile/test/models/ after applying the local patch.
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/models/problem_visual.dart';
import 'dart:convert';

void main(){
  // Minimal synthetic header for parser testing, not an actual illustration.
  final bytes=List<int>.filled(33,0);
  bytes.setRange(0,8,[137,80,78,71,13,10,26,10]);
  bytes.setRange(12,16,[73,72,68,82]);
  bytes[19]=1;bytes[23]=1;
  final valid=<String,dynamic>{'ProblemId':1,'Scope':'solution','Locale':'ar',
    'AltText':'رسم','Width':1,'Height':1,'PngBase64':base64Encode(bytes)};
  ProblemVisual? parse(dynamic x)=>ProblemVisual.parse(x,scope:'solution',languageCode:'ar',problemId:1);
  test('matches the intended problem, scope and locale',(){
    expect(parse(valid),isNotNull);
    expect(parse({...valid,'ProblemId':2}),isNull);
    expect(parse({...valid,'Scope':'question'}),isNull);
    expect(parse({...valid,'Locale':'en'}),isNull);
  });
  test('accepts Dutch only for Dutch requests',(){
    final dutch={...valid,'Locale':'nl'};
    ProblemVisual? parseDutch(dynamic value)=>ProblemVisual.parse(value,scope:'solution',languageCode:'nl',problemId:1);
    expect(parseDutch(dutch)?.locale,'nl');
    expect(parse(dutch),isNull);
    expect(parseDutch(valid),isNull);
    expect(parseDutch({...dutch,'Locale':'en'}),isNull);
    expect(parseDutch({...dutch,'ProblemId':2}),isNull);
    expect(parseDutch({...dutch,'Scope':'question'}),isNull);
    expect(parseDutch({...dutch,'PngBase64':'AAAA'}),isNull);
  });
  test('rejects invalid dimension, alt text and non-PNG content',(){
    expect(parse({...valid,'Width':2}),isNull);
    expect(parse({...valid,'Height':2049}),isNull);
    expect(parse({...valid,'AltText':' '}),isNull);
    expect(parse({...valid,'PngBase64':'data:image/svg+xml;base64,AAAA'}),isNull);
    expect(parse({...valid,'PngBase64':'AAAA'}),isNull);
  });
}
