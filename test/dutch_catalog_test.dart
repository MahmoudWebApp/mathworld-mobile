import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/config/design_tokens.dart';

void main() {
  test('Report and category keys exist in all three catalogs', () {
    Map<String, dynamic> catalog(String code) => jsonDecode(
          File('assets/translations/$code.json').readAsStringSync(),
        ) as Map<String, dynamic>;

    final english = catalog('en');
    for (final code in ['ar', 'en', 'nl']) {
      final entries = catalog(code);
      expect(entries.keys.toSet(), english.keys.toSet());
      for (final key in [
        'category_locked_explanation_title',
        'category_locked_explanation_body',
        'category_locked_continue_free',
        'premium_free_includes_detail',
        'premium_reports_locked',
        'registration_stage_required',
        'premium_report_title',
        'premium_report_categories',
        'premium_report_completion',
        'premium_report_solved',
        'premium_report_first_try',
        'premium_report_mastered',
        'premium_report_points',
        'premium_report_export_notice',
      ]) {
        expect((entries[key] as String).trim(), isNotEmpty, reason: '$code.$key');
      }
    }
  });

  test('Known stage names work independently of legacy order', () {
    const stages = [
      ['Basisonderwijs', 'Elementary', 'ابتدائي'],
      ['Onderbouw voortgezet onderwijs', 'Middle', 'إعدادي'],
      ['Bovenbouw voortgezet onderwijs', 'High School', 'ثانوي'],
      ['Universitair onderwijs', 'University', 'جامعي'],
    ];
    for (var i = 0; i < stages.length; i++) {
      for (final name in stages[i]) {
        expect(AppColors.stageForIdentity(i + 2, ' $name '),
            AppColors.stageForOrder(i + 1));
      }
    }
    expect(AppColors.stageForIdentity(3, null), AppColors.stageForOrder(3));
  });
}
