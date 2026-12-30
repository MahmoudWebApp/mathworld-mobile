import 'package:flutter_test/flutter_test.dart';

import 'package:mathworld_mobile/config/constants.dart';
import 'package:mathworld_mobile/features/category_access/stage_category_access.dart';
import 'package:mathworld_mobile/models/daily_challenge.dart';
import 'package:mathworld_mobile/models/leaderboard.dart';
import 'package:mathworld_mobile/models/learning_journey.dart';
import 'package:mathworld_mobile/models/stage_daily_quota.dart';
import 'package:mathworld_mobile/providers/learning_tracks_provider.dart';
import 'package:mathworld_mobile/services/notification_api_service.dart';
import 'package:mathworld_mobile/services/premium_analytics_service.dart';
import 'package:mathworld_mobile/services/student_badges_service.dart';
import 'package:mathworld_mobile/utils/locale_text.dart';
import 'package:mathworld_mobile/widgets/atlas_plan_comparison.dart';

void main() {
  test('pickLocaleText and intlLocaleFor map ar/en/nl cleanly', () {
    expect(pickLocaleText('ar', 'ع', 'E', 'N'), 'ع');
    expect(pickLocaleText('en', 'ع', 'E', 'N'), 'E');
    expect(pickLocaleText('nl', 'ع', 'E', 'N'), 'N');
    expect(pickLocaleText('fr', 'ع', 'E', 'N'), 'E');

    expect(intlLocaleFor('ar'), 'ar_SA');
    expect(intlLocaleFor('en'), 'en_US');
    expect(intlLocaleFor('nl'), 'nl_NL');
  });

  test('pickLocalizedField applies NL -> EN -> AR fallback chain', () {
    expect(
      pickLocalizedField('nl', ar: 'عربي', en: 'English', nl: 'Nederlands'),
      'Nederlands',
    );
    expect(
      pickLocalizedField('nl', ar: 'عربي', en: 'English', nl: '   '),
      'English',
    );
    expect(
      pickLocalizedField('nl', ar: 'عربي', en: '', nl: null),
      'عربي',
    );
    expect(
      pickLocalizedField('en', ar: 'عربي', en: '', nl: 'Nederlands'),
      'عربي',
    );
    expect(
      pickLocalizedField('ar', ar: '', en: 'English', nl: 'Nederlands'),
      'English',
    );
  });

  test('trackText supports Dutch with English and Arabic fallback', () {
    expect(
      trackText({'NameAr': 'الجبر', 'NameEn': 'Algebra', 'NameNl': 'Algebra NL'}, 'Name', false, languageCode: 'nl'),
      'Algebra NL',
    );
    expect(
      trackText({'NameAr': 'الجبر', 'NameEn': 'Algebra', 'NameNl': ''}, 'Name', false, languageCode: 'nl'),
      'Algebra',
    );
    expect(
      trackText({'NameAr': 'الجبر', 'NameEn': '', 'NameNl': null}, 'Name', false, languageCode: 'nl'),
      'الجبر',
    );
    expect(
      trackText({'NameAr': 'الجبر', 'NameEn': 'Algebra'}, 'Name', true),
      'الجبر',
    );
  });

  test('DTO models resolve Dutch fields with safe English fallback', () {
    final notice = UserNotice.fromJson({
      'Id': 1,
      'Type': 'system',
      'TitleAr': 'عنوان',
      'TitleEn': 'Title',
      'TitleNl': 'Titel',
      'BodyAr': 'نص',
      'BodyEn': 'Body',
      'BodyNl': '',
      'CreatedAtUtc': '2026-12-29T10:00:00Z',
    });
    expect(notice.localizedTitle('nl'), 'Titel');
    expect(notice.localizedBody('nl'), 'Body');
    expect(notice.localizedTitle('ar'), 'عنوان');
    expect(notice.localizedTitle('en'), 'Title');

    final badge = MathBadge.fromJson({
      'Key': 'first',
      'TitleAr': 'شارة',
      'TitleEn': 'Badge',
      'TitleNl': 'Insigne',
      'DescriptionAr': 'وصف',
      'DescriptionEn': 'Desc',
      'DescriptionNl': 'Uitleg',
      'RequiredSolved': 1,
      'Earned': true,
      'IsAvailable': true,
      'CurrentProgress': 1,
    });
    expect(badge.localizedTitle('nl'), 'Insigne');
    expect(badge.localizedDescription('nl'), 'Uitleg');

    final daily = DailyChallengeProblem.fromJson({
      'Id': 5,
      'CategoryId': 2,
      'TitleAr': 'مسألة',
      'TitleEn': 'Problem',
      'TitleNl': 'Opgave',
      'Points': 10,
      'IsSolved': false,
    });
    expect(daily.getName('nl'), 'Opgave');
    expect(
      DailyChallengeProblem.fromJson({
        'Id': 6,
        'CategoryId': 2,
        'TitleAr': 'مسألة',
        'TitleEn': 'Problem',
        'Points': 10,
      }).getName('nl'),
      'Problem',
    );

    final journey = LearningJourney.fromJson({
      'StageId': 1,
      'NameAr': 'أساسي',
      'NameEn': 'Primary',
      'NameNl': 'Basis',
      'TotalProblems': 10,
      'AttemptedProblems': 2,
      'SolvedProblems': 1,
      'FirstTryCorrect': 1,
      'MasteredProblems': 0,
      'TotalPoints': 10,
      'CompletionPercent': 10,
      'Categories': [
        {
          'CategoryId': 3,
          'NameAr': 'جمع',
          'NameEn': 'Addition',
          'NameNl': 'Optellen',
          'TotalProblems': 5,
          'SolvedProblems': 1,
          'CompletionPercent': 20,
          'IsLocked': false,
        },
      ],
    });
    expect(journey.getName('nl'), 'Basis');
    expect(journey.categories.single.getName('nl'), 'Optellen');

    final board = LeaderboardData.fromJson({
      'StageId': 1,
      'NameAr': 'أساسي',
      'NameEn': 'Primary',
      'NameNl': 'Basis',
      'Period': 'all',
      'Page': 1,
      'PageSize': 10,
      'TotalLearners': 1,
      'Entries': [],
    });
    expect(board.stageName('nl'), 'Basis');

    final quota = StageDailyQuota.fromJson({
      'StageId': 1,
      'NameAr': 'أساسي',
      'NameEn': 'Primary',
      'NameNl': 'Basis',
      'Limit': 5,
      'Used': 1,
      'Remaining': 4,
      'Unlimited': false,
    });
    expect(quota.stageName('nl'), 'Basis');

    final categoryItem = StageCategoryItem.fromJson({
      'Id': 1,
      'NameAr': 'هندسة',
      'NameEn': 'Geometry',
      'NameNl': 'Meetkunde',
      'Order': 1,
      'IsFree': true,
    });
    expect(categoryItem.localizedName('nl'), 'Meetkunde');
    expect(categoryItem.localizedName('en'), 'Geometry');
    expect(categoryItem.localizedName('ar'), 'هندسة');

    final stat = PremiumCategoryStatistics.fromJson({
      'CategoryId': 1,
      'StageId': 1,
      'StageNameAr': 'أساسي',
      'StageNameEn': 'Primary',
      'StageNameNl': 'Basis',
      'CategoryNameAr': 'جبر',
      'CategoryNameEn': 'Algebra',
      'CategoryNameNl': 'Algebra NL',
      'AttemptedProblems': 2,
      'SolvedProblems': 2,
      'ErrorNotebookProblems': 0,
      'Attempts': 2,
      'CorrectAttempts': 2,
      'IncorrectAttempts': 0,
      'FirstTryCorrect': 2,
      'AwardedPoints': 20,
      'TimeSpentSeconds': 30,
    });
    expect(stat.localizedCategoryName('nl'), 'Algebra NL');
    expect(stat.stageNameNl, 'Basis');

    final attempt = PremiumRecentAttempt(
      problemId: 10,
      titleAr: 'سؤال',
      titleEn: 'Question',
      titleNl: 'Vraag',
      isCorrect: true,
      submittedAtUtc: DateTime.utc(2026, 12, 29),
    );
    expect(attempt.localizedTitle('nl'), 'Vraag');
    expect(attempt.localizedTitle('en'), 'Question');
    expect(attempt.localizedTitle('ar'), 'سؤال');
  });

  test('PlanFeature and passwordRecoveryUrl handle Dutch safely', () {
    for (final feature in [
      ...freePlanFeatures,
      ...premiumPlanFeatures(examsEnabled: true),
    ]) {
      final nl = feature.label(false, languageCode: 'nl');
      expect(nl, isNotEmpty, reason: feature.id);
      expect(nl, isNot(feature.ar), reason: 'NL leaked AR for ${feature.id}');
    }
    expect(AppConstants.passwordRecoveryUrl('nl').path, '/en/forgot-password');
    expect(AppConstants.passwordRecoveryUrl('en').path, '/en/forgot-password');
    expect(AppConstants.passwordRecoveryUrl('ar').path, '/ar/forgot-password');
  });
}
