import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/core/network/api_client.dart';
import 'package:mathworld_mobile/models/problem_search.dart';
import 'package:mathworld_mobile/repositories/problems_repository.dart';

void main() {
  test('legacy reset requires confirmation of exact scope and counters', () async {
    final valid=<String,dynamic>{'PracticeCycleReset':true,'StageId':2,'TrackId':null,'CategoryId':7,'ResetProblems':5,'ResetSolved':5,'PreservedFavorites':1};
    final client=_FakeApiClient(postBody:valid);
    await ProblemsRepository(client).resetPractice(stageId:2,categoryId:7);
    expect(client.lastPostData,{'StageId':2,'CategoryId':7});
    for(final invalid in [
      {...valid,'StageId':3},{...valid,'CategoryId':8},{...valid,'TrackId':9},
      {...valid,'PracticeCycleReset':false},{...valid,'ResetSolved':-1},
      {'StageId':2,'CategoryId':7},
    ]){
      await expectLater(ProblemsRepository(_FakeApiClient(postBody:invalid)).resetPractice(stageId:2,categoryId:7),throwsFormatException);
    }
  });
  test('notebook requires a matching archive confirmation', () async {
    final valid=ProblemsRepository(_FakeApiClient(putBody:{'Data':{'ProblemId':9,'IsArchived':true}}));
    expect(await valid.setErrorNotebookArchive(problemId:9,isArchived:true),isTrue);
    for(final body in [{'Data':{'ProblemId':9}}, {'Data':{'ProblemId':10,'IsArchived':true}}, {'Data':{'ProblemId':9,'IsArchived':false}}]) {
      final repository=ProblemsRepository(_FakeApiClient(putBody:body));
      await expectLater(repository.setErrorNotebookArchive(problemId:9,isArchived:true),throwsFormatException);
    }
  });
  test('notebook sends the original row track even when it is zero', () async {
    final client=_FakeApiClient(putBody:{'Data':{'ProblemId':9,'IsArchived':true}});
    final repository=ProblemsRepository(client);
    for(final track in [0,7]){
      expect(await repository.setErrorNotebookArchive(problemId:9,isArchived:true,notebookTrackId:track),isTrue);
      expect(client.lastPutData,{'IsArchived':true,'NotebookTrackId':track});
    }
  });
  test('search parses localized problem previews and pagination', () async {
    final client = _FakeApiClient(
      getBody: {
        'Data': {
          'Results': [
            {
              'Id': 5,
              'TitleAr': 'عنوان',
              'TitleEn': 'Title',
              'CategoryNameAr': 'جبر',
              'CategoryNameEn': 'Algebra',
              'ViewsCount': 7,
              'Points': 10,
            },
          ],
          'Total': 1,
          'Page': 1,
          'TotalPages': 1,
        },
      },
    );
    final repository = ProblemsRepository(client);

    final result = await repository.search(
      const ProblemSearchParams(page: 1),
      'en',
    );

    expect(result.problems.single.title, 'Title');
    expect(result.problems.single.categoryName, 'Algebra');
    expect(result.total, 1);
    expect(client.lastQueryParameters?['engine'], 'postgresql');
  });

  test('submit answer parses server validation metadata', () async {
    final client = _FakeApiClient(
      postBody: {
        'Data': {
          'IsCorrect': false,
          'CorrectOptionText': r'$x=3$',
          'PointsEarned': 0,
          'DetailedSolutionEn': 'Explanation',
        },
      },
    );
    final repository = ProblemsRepository(client);

    final result = await repository.submitAnswer(
      problemId: 1,
      selectedOptionId: 2,
      timeSpentSeconds: 30,
      languageCode: 'en',
    );

    expect(result.isCorrect, isFalse);
    expect(result.selectedOptionId, 2);
    expect(result.correctOptionText, r'$x=3$');
    expect(result.detailedSolution, 'Explanation');
  });

  test('favorite rejects missing or contradictory server confirmation', () async {
    for (final body in [
      {'Data': <String, dynamic>{}},
      {'Data': {'IsFavorite': false}},
      {'Data': {'IsFavorite': 'true'}},
    ]) {
      final repository = ProblemsRepository(_FakeApiClient(postBody: body));
      await expectLater(
        repository.setFavorite(problemId: 9, isFavorite: true),
        throwsFormatException,
      );
    }
    final repository = ProblemsRepository(_FakeApiClient(
      postBody: {'Data': {'IsFavorite': false}},
    ));
    expect(await repository.setFavorite(problemId: 9, isFavorite: false), isFalse);
  });

  test('favorite update sends explicit requested state', () async {
    final client = _FakeApiClient(
      postBody: {
        'Data': {'IsFavorite': true},
      },
    );
    final repository = ProblemsRepository(client);

    final result = await repository.setFavorite(
      problemId: 9,
      isFavorite: true,
    );

    expect(result, isTrue);
    expect(client.lastPostData, {
      'ProblemId': 9,
      'IsFavorite': true,
    });
  });
}

class _FakeApiClient implements ApiClient {
  final dynamic getBody;
  final dynamic postBody;
  final dynamic putBody;
  final StreamController<void> _sessionController =
      StreamController<void>.broadcast();

  Map<String, dynamic>? lastQueryParameters;
  Map<String, dynamic>? lastPostData;
  Map<String, dynamic>? lastPutData;

  _FakeApiClient({this.getBody, this.postBody,this.putBody});

  @override
  Stream<void> get sessionExpiredStream => _sessionController.stream;

  @override
  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool handleUnauthorized = true,
  }) async {
    lastQueryParameters = queryParameters;
    return _response(path, getBody);
  }

  @override
  Future<List<int>> getBinary(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    throw UnimplementedError('This fake only exercises JSON problem routes.');
  }

  @override
  Future<Response<dynamic>> post(
    String path, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    bool handleUnauthorized = true,
  }) async {
    lastPostData = data;
    return _response(path, postBody);
  }

  Response<dynamic> _response(String path, dynamic body) {
    return Response<dynamic>(
      data: body,
      statusCode: 200,
      requestOptions: RequestOptions(path: path),
    );
  }

  @override
  Future<void> deleteToken() async {}

  @override
  Future<String?> readToken() async => null;

  @override
  Future<void> saveToken(String token) async {}

  @override
  Future<Response<dynamic>> delete(
    String path, {
    bool handleUnauthorized = true,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Response<dynamic>> put(
    String path, {
    Map<String, dynamic>? data,
    bool handleUnauthorized = true,
  }) {
    lastPutData=data;
    return Future.value(_response(path,putBody));
  }
}
