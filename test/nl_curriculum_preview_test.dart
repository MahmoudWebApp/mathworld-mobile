import 'package:flutter_test/flutter_test.dart';
import '../lib/models/nl_curriculum_preview.dart';
void main() {
  Map<String,Object?> sample() => {
    'Version':'nl-curriculum-v060','PreviewOnly':true,'DistinctProblemsCount':1,
    'Items':[{'Code':'MSNL-PO-BAND-A','StageId':1,'NameNl':'Band A','ProblemsCount':1,'SkillsCount':1,'ExtensionProblemsCount':0,
      'Categories':[{'Id':1,'NameNl':'Getallen','ProblemsCount':1,'SkillsCount':1}]}],
  };
  test('parses read-only test catalog',()=>expect(DutchCurriculumPreview.parse(sample()).distinctProblems,1));
  test('rejects incorrect totals',()=>expect(()=>DutchCurriculumPreview.parse({...sample(),'DistinctProblemsCount':0}),throwsFormatException));
  test('rejects non-preview response',()=>expect(()=>DutchCurriculumPreview.parse({...sample(),'PreviewOnly':false}),throwsFormatException));
}
