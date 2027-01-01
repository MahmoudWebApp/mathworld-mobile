import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/config/locale_policy.dart';
import 'package:mathworld_mobile/models/category.dart';
import 'package:mathworld_mobile/models/stage.dart';
import 'package:mathworld_mobile/models/problem.dart';

void main() {
  test('Dutch requires both QA flags and a local API', () {
    bool allows(String url, {bool qa = true, bool nl = true}) =>
        LocalePolicy.allowsDutch(qaBuild: qa, dutchFlag: nl, apiUrl: url);
    expect(allows('http://localhost:5000/api'), isTrue);
    expect(allows('http://10.0.2.2:5000/api'), isTrue);
    expect(allows('http://127.0.0.1:5000/api', qa: false), isFalse);
    expect(allows('http://127.0.0.1:5000/api', nl: false), isFalse);
    for (final url in [
      'https://mathwordbackend.onrender.com/api',
      'http://localhost.evil.invalid/api',
      'http://localhost@evil.invalid/api',
      'http://user@localhost/api',
      'http://localhost/api?x=1',
      'http://localhost/other',
      'ftp://localhost/api',
    ]) {
      expect(allows(url), isFalse, reason: url);
    }
    expect(LocalePolicy.normalize('nl', allowDutch: false), 'ar');
    expect(LocalePolicy.normalize('nl', allowDutch: true), 'nl');
    expect(LocalePolicy.normalize('en', allowDutch: false), 'en');
    expect(LocalePolicy.normalize('ar', allowDutch: true), 'ar');
  });

  test('Dutch production opt-in flag (NL-v056) defaults closed', () {
    // The pure decision function: the compile-time flag itself defaults to false
    // (bool.fromEnvironment defaultValue), so a build without the define stays closed.
    expect(LocalePolicy.isDutchProductionEnabled(true), isTrue);
    expect(LocalePolicy.isDutchProductionEnabled(false), isFalse);
    expect(LocalePolicy.dutchProductionEnabled, isFalse,
        reason: 'this test build passes no --dart-define, so Dutch stays closed');
    // The QA gate must stay closed for production origins regardless of the flags.
    expect(
      LocalePolicy.allowsDutch(
          qaBuild: true, dutchFlag: true, apiUrl: 'https://mathwordbackend.onrender.com/api'),
      isFalse,
    );
  });

  test('stage and category retain approved Dutch names through cache', () {
    final json = {'Id': 1, 'NameAr': 'AR', 'NameEn': 'EN', 'NameNl': 'NL'};
    final stage = Stage.fromJson(json, languageCode: 'nl');
    final category = Category.fromJson(json, languageCode: 'nl');
    expect(Stage.fromJson(stage.toJson()).getName('nl'), 'NL');
    expect(Category.fromJson(category.toJson()).getName('nl'), 'NL');
    expect(stage.getName('ar'), 'AR');
    expect(category.getName('en'), 'EN');
    expect(Stage.fromJson({'Id': 1, 'NameEn': 'EN'}).getName('nl'), 'EN');
  });

  test('NL student problem prefers server-resolved text, AR/EN unchanged', () {
    final json = {'Title': 'Opgave', 'TitleAr': 'AR', 'TitleEn': 'EN'};
    String title(String lang) => localizedString(json, languageCode: lang,
        localizedKey: 'Title', arabicKey: 'TitleAr', englishKey: 'TitleEn');
    expect(title('nl'), 'Opgave');
    expect(title('ar'), 'AR');
    expect(title('en'), 'EN');
  });
}
