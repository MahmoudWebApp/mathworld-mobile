import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/core/errors/app_exception.dart';
import 'package:mathworld_mobile/core/network/api_client.dart';
import 'package:mathworld_mobile/models/problem.dart';
import 'package:mathworld_mobile/providers/problem_details_provider.dart';
import 'package:mathworld_mobile/repositories/problems_repository.dart';

class _UnusedClient implements ApiClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Problem _problem({bool committed = false, String cycle = 'same'}) =>
    Problem.fromJson({
      'Id': 1,
      'Title': 'Fraction',
      'QuestionText': 'Select an answer',
      'StageId': 1,
      'CategoryId': 2,
      'PracticeScopeId': 7,
      'PracticeCycleVersion': cycle,
      'HasAttempted': committed,
      'IsSolved': committed,
      'WasCorrect': committed ? true : null,
      'SelectedOptionId': committed ? 10 : null,
      'CorrectOptionId': committed ? 10 : null,
      'AttemptCount': committed ? 1 : 0,
      'CanRetry': false,
      'Options': [
        {'Id': 10, 'LatexCode': '1/2', 'Order': 1},
      ],
    }, languageCode: 'en');

class _Repository extends ProblemsRepository {
  final Problem refreshed;
  final AppException failure;
  int posts = 0;
  int reads = 0;
  _Repository(this.refreshed, this.failure) : super(_UnusedClient());

  @override
  Future<Problem> getProblem(int problemId, String languageCode) async {
    reads++;
    return refreshed;
  }

  @override
  Future<AnswerResult> submitAnswer({
    required int problemId,
    int? practiceScopeId,
    String? practiceCycleVersion,
    required int selectedOptionId,
    required int timeSpentSeconds,
    required String languageCode,
  }) async {
    posts++;
    throw failure;
  }
}

void main() {
  const timeout = AppException(
    type: AppExceptionType.timeout,
    messageKey: 'connection_timeout',
  );
  const conflict = AppException(
    type: AppExceptionType.validation,
    messageKey: 'validation_error',
    statusCode: 409,
    serverMessage: 'AlreadySolvedResetTopicOrStage',
  );

  for (final failure in [timeout, conflict]) {
    test('recovers a committed answer without repeating the POST: ${failure.type}', () async {
      final repository = _Repository(_problem(committed: true), failure);
      var refreshes = 0;
      final notifier = ProblemDetailsNotifier(
        repository: repository,
        problemId: 1,
        languageCode: 'en',
        onAttemptCompleted: () => refreshes++,
        onFavoriteChanged: () {},
        initialProblem: () async => _problem(),
      );
      addTearDown(notifier.dispose);
      await Future<void>.delayed(Duration.zero);
      notifier.selectOption(10);
      await notifier.submitAnswer();
      expect(notifier.state.answerResult?.isCorrect, isTrue);
      expect(notifier.state.answerResult?.pointsEarned, 0);
      expect(notifier.state.recoveredAnswer, isTrue);
      expect(notifier.state.isSubmitting, isFalse);
      await notifier.submitAnswer();
      expect(repository.posts, 1);
      expect(repository.reads, 1);
      expect(refreshes, 1);
    });
  }

  for (final refreshed in [_problem(), _problem(committed: true, cycle: 'changed')]) {
    test('does not treat an unconfirmed or changed-cycle result as success: ${refreshed.practiceCycleVersion}', () async {
      final repository = _Repository(refreshed, timeout);
      final notifier = ProblemDetailsNotifier(
        repository: repository,
        problemId: 1,
        languageCode: 'en',
        onAttemptCompleted: () => fail('Unexpected confirmed attempt'),
        onFavoriteChanged: () {},
        initialProblem: () async => _problem(),
      );
      addTearDown(notifier.dispose);
      await Future<void>.delayed(Duration.zero);
      notifier.selectOption(10);
      await expectLater(notifier.submitAnswer(), throwsA(isA<AppException>()));
      expect(notifier.state.answerResult, isNull);
      expect(notifier.state.isSubmitting, isFalse);
      expect(repository.posts, 1);
    });
  }
}
