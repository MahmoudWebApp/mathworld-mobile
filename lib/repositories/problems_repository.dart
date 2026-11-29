import '../config/constants.dart';
import '../core/network/api_client.dart';
import '../core/network/api_envelope.dart';
import '../models/problem.dart';
import '../models/problem_search.dart';
import '../models/solution_preview.dart';

/// Handles problem search, details, answers, favorites, and user lists.
class ProblemsRepository {
  final ApiClient _apiService;

  const ProblemsRepository(this._apiService);

  /// Searches through the unified backend endpoint.
  ///
  /// The selected engine is read from `SEARCH_ENGINE` and defaults to
  /// PostgreSQL. MeiliSearch can be enabled explicitly through the same endpoint.
  Future<ProblemSearchResult> search(
    ProblemSearchParams params,
    String languageCode,
  ) async {
    final queryParameters = <String, dynamic>{
      'engine': ApiConstants.searchEngine,
      'page': params.page,
      'pageSize': params.pageSize,
    };

    if (params.query?.trim().isNotEmpty == true) {
      queryParameters['q'] = params.query!.trim();
    }
    if (params.categoryId != null) {
      queryParameters['categoryId'] = params.categoryId;
    }
    if (params.stageId != null) {
      queryParameters['stageId'] = params.stageId;
    }
    if (params.hideSolved) {
      queryParameters['hideSolved'] = true;
    }

    final response = await _apiService.get(
      ApiConstants.problemsSearch,
      queryParameters: queryParameters,
    );

    final data = ApiEnvelope.map(response.data);
    final rawResults = data['Results'] ?? data['results'] ?? const [];
    final results = rawResults is List
        ? rawResults
            .whereType<Map>()
            .map(
              (item) => ProblemPreview.fromJson(
                Map<String, dynamic>.from(item),
                languageCode: languageCode,
              ),
            )
            .toList()
        : <ProblemPreview>[];

    return ProblemSearchResult(
      problems: results,
      total: _int(data['Total'] ?? data['total']),
      page: _int(data['Page'] ?? data['page'], fallback: params.page),
      totalPages: _int(
        data['TotalPages'] ?? data['totalPages'],
        fallback: 1,
      ),
    );
  }

  /// Loads a single localized problem.
  Future<Problem> getProblem(int problemId, String languageCode) async {
    final response = await _apiService.get(
      '${ApiConstants.problemDetail}/$problemId',
    );

    return Problem.fromJson(
      ApiEnvelope.map(response.data),
      languageCode: languageCode,
    );
  }

  /// Fetches the solution only after an explicit Premium request.
  /// Free learners are rejected by the server even if they call this route.
  Future<SolutionPreview> previewSolution(int problemId) async {
    final response = await _apiService.get(
      '${ApiConstants.problemDetail}/$problemId/solution-preview',
    );
    return SolutionPreview.fromJson(ApiEnvelope.map(response.data));
  }

  /// Submits one answer and parses the server-validated result.
  Future<AnswerResult> submitAnswer({
    required int problemId,
    int? practiceScopeId,
    String? practiceCycleVersion,
    required int selectedOptionId,
    required int timeSpentSeconds,
    required String languageCode,
  }) async {
    final response = await _apiService.post(
      ApiConstants.submitAnswer,
      data: {
        'ProblemId': problemId,
        if(practiceScopeId!=null)'PracticeScopeId':practiceScopeId,
        if(practiceCycleVersion!=null)'PracticeCycleVersion':practiceCycleVersion,
        'SelectedOptionId': selectedOptionId,
        'TimeSpentSeconds': timeSpentSeconds.clamp(1, 86400).toInt(),
      },
    );

    final result = AnswerResult.fromJson(
      ApiEnvelope.map(response.data),
      languageCode: languageCode,
    );

    return result.copyWith(
      selectedOptionId: result.selectedOptionId ?? selectedOptionId,
    );
  }

  /// Restart the active training cycle in one stage or one of its topics.
  /// The backend preserves favorites and immutable audit entries.
  Future<void> resetPractice({required int stageId, int? categoryId}) async {
    final response = await _apiService.post(
      '/users/practice/reset',
      data: {
        'StageId': stageId,
        if (categoryId != null) 'CategoryId': categoryId,
      },
    );
    final result=ApiEnvelope.map(response.data);
    if(result['PracticeCycleReset']!=true||result['StageId']!=stageId||
        result['TrackId']!=null||result['CategoryId']!=categoryId||
        ['ResetProblems','ResetSolved','PreservedFavorites'].any((key)=>result[key] is! int||(result[key] as int)<0)){
      throw const FormatException('Practice reset scope not confirmed');
    }
  }

  /// Loads all recorded attempts for one problem.
  Future<ProblemAttemptHistory> getAttemptHistory(int problemId) async {
    final response = await _apiService.get(
      '${ApiConstants.problemDetail}/$problemId/attempts',
    );

    return ProblemAttemptHistory.fromJson(
      ApiEnvelope.map(response.data),
    );
  }

  /// Loads the user's active or archived error-notebook problems.
  Future<List<ErrorNotebookProblem>> getErrorNotebook({
    required String languageCode,
    bool includeArchived = false,
  }) async {
    final response = await _apiService.get(
      ApiConstants.errorNotebook,
      queryParameters: {
        'includeArchived': includeArchived,
      },
    );

    return ApiEnvelope.list(response.data)
        .whereType<Map>()
        .map(
          (item) => ErrorNotebookProblem.fromJson(
            Map<String, dynamic>.from(item),
            languageCode: languageCode,
          ),
        )
        .toList();
  }

  Future<({List<ErrorNotebookProblem> items,int total,int dueCount})> getErrorNotebookPage({
    required String languageCode, required bool includeArchived,
    required int stageId, required bool dueOnly, required int page,
  }) async {
    final response=await _apiService.get(ApiConstants.errorNotebook,queryParameters:{
      'includeArchived':includeArchived,'includeAllUnsolved':!includeArchived,'stageId':stageId,'dueOnly':dueOnly,
      'page':page,'pageSize':AppConstants.pageSize,
    });
    final body=response.data;
    final meta=body is Map ? (body['Meta']??body['meta']) : null;
    final total=int.tryParse(response.headers.value('x-total-count')??'')??(meta is Map?int.tryParse('${meta['Total']??meta['total']}'):null);
    final due=int.tryParse(response.headers.value('x-due-count')??'')??(meta is Map?int.tryParse('${meta['DueCount']??meta['dueCount']}'):null);
    final items=ApiEnvelope.list(response.data).whereType<Map>().map(
      (x)=>ErrorNotebookProblem.fromJson(Map<String,dynamic>.from(x),languageCode:languageCode),
    ).toList();
    if(total==null||due==null||total<0||due<0||items.length>AppConstants.pageSize) {
      throw const FormatException('Invalid notebook pagination metadata');
    }
    return (items:items,total:total,dueCount:due);
  }

  /// Archives or restores one problem in the error notebook.
  Future<bool> setErrorNotebookArchive({
    required int problemId,
    required bool isArchived,
    int? notebookTrackId,
  }) async {
    final response = await _apiService.put(
      '${ApiConstants.errorNotebook}/$problemId/archive',
      data: {'IsArchived': isArchived, if(notebookTrackId!=null) 'NotebookTrackId':notebookTrackId},
    );

    final data = ApiEnvelope.map(response.data);
    final value = data['IsArchived'] ?? data['isArchived'];
    final id = data['ProblemId'] ?? data['problemId'];
    if(value is! bool || value!=isArchived || id!=problemId) {
      throw const FormatException('Archive confirmation did not match request');
    }
    return value;
  }

  /// Sets the requested favorite state on the backend.
  Future<bool> setFavorite({
    required int problemId,
    required bool isFavorite,
  }) async {
    final response = await _apiService.post(
      ApiConstants.toggleFavorite,
      data: {
        'ProblemId': problemId,
        'IsFavorite': isFavorite,
      },
    );

    final data = ApiEnvelope.data(response.data);
    if (data is Map) {
      final value = data['IsFavorite'] ?? data['isFavorite'];
      if (value is bool && value == isFavorite) {
        return value;
      }
    }

    throw const FormatException('Favorite state not confirmed');
  }

  /// Checks whether a problem is currently in the user's favorites.
  Future<bool> checkFavorite(int problemId) async {
    final response = await _apiService.get(
      '${ApiConstants.favoriteCheck}/$problemId',
    );

    final data = ApiEnvelope.data(response.data);
    if (data is Map) {
      final value = data['IsFavorite'] ?? data['isFavorite'];
      if (value is bool) {
        return value;
      }
    }

    return false;
  }

  Future<ProblemSearchResult> getUserProblemPage({
    required bool favorites, required String languageCode, required int page,
  }) async {
    final response = await _apiService.get(
      favorites ? ApiConstants.userFavorites : ApiConstants.userSolved,
      queryParameters: {'page':page,'pageSize':AppConstants.pageSize},
    );
    final total = int.tryParse(response.headers.value('x-total-count') ?? '');
    if (total == null || total < 0) {
      throw const FormatException('Missing paginated user-list count');
    }
    final items=ApiEnvelope.list(response.data).whereType<Map>().map(
      (item)=>ProblemPreview.fromJson(Map<String,dynamic>.from(item),languageCode:languageCode),
    ).toList();
    if(items.length>AppConstants.pageSize)throw const FormatException('Invalid user-list page');
    return ProblemSearchResult(problems:items,total:total,page:page,
      totalPages:(total+AppConstants.pageSize-1)~/AppConstants.pageSize);
  }

  Future<List<ProblemPreview>> getFavorites(String languageCode) {
    return _getUserList(ApiConstants.userFavorites, languageCode);
  }

  Future<List<ProblemPreview>> getSolved(String languageCode) {
    return _getUserList(ApiConstants.userSolved, languageCode);
  }

  Future<List<ProblemPreview>> _getUserList(
    String endpoint,
    String languageCode,
  ) async {
    final response = await _apiService.get(endpoint);
    final raw = ApiEnvelope.list(response.data);

    return raw
        .whereType<Map>()
        .map(
          (item) => ProblemPreview.fromJson(
            Map<String, dynamic>.from(item),
            languageCode: languageCode,
          ),
        )
        .toList();
  }
}

int _int(dynamic value, {int fallback = 0}) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}
