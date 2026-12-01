import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/constants.dart';
import 'auth_provider.dart';

import '../models/problem.dart';
import '../repositories/problems_repository.dart';
import 'repositories_provider.dart';
import 'settings_provider.dart';

/// Loads the complete attempt history for a single problem.
final problemAttemptHistoryProvider = FutureProvider.autoDispose
    .family<ProblemAttemptHistory, int>((ref, problemId) async {
  return ref.watch(problemsRepositoryProvider).getAttemptHistory(problemId);
});

/// Stores error notebook data, archived visibility, and pending actions.
class ErrorNotebookState {
  final AsyncValue<List<ErrorNotebookProblem>> problems;
  final bool includeArchived;
  final bool dueOnly;
  final int page, total, dueCount;
  int get totalPages => (total+AppConstants.pageSize-1)~/AppConstants.pageSize;
  final Set<int> busyProblemIds;

  const ErrorNotebookState({
    required this.problems,
    this.includeArchived = false,
    this.dueOnly=false,this.page=1,this.total=0,this.dueCount=0,
    this.busyProblemIds = const {},
  });

  const ErrorNotebookState.loading()
      : this(problems: const AsyncValue.loading());

  ErrorNotebookState copyWith({
    AsyncValue<List<ErrorNotebookProblem>>? problems,
    bool? includeArchived,
    bool? dueOnly,int? page,int? total,int? dueCount,
    Set<int>? busyProblemIds,
  }) {
    return ErrorNotebookState(
      problems: problems ?? this.problems,
      includeArchived: includeArchived ?? this.includeArchived,
      dueOnly:dueOnly??this.dueOnly,page:page??this.page,total:total??this.total,dueCount:dueCount??this.dueCount,
      busyProblemIds: busyProblemIds ?? this.busyProblemIds,
    );
  }
}

final errorNotebookProvider = StateNotifierProvider.autoDispose<
    ErrorNotebookNotifier, ErrorNotebookState>((ref) {
  final languageCode = ref.watch(
    settingsProvider.select((settings) => settings.languageCode),
  );

  final account=ref.watch(authProvider.select((s)=>(id:s.user?.id,stage:s.user?.currentStageId,plan:s.user?.subscriptionType)));
  final notifier = ErrorNotebookNotifier(
    stageId:account.id==null?null:account.stage,
    repository: ref.watch(problemsRepositoryProvider),
    languageCode: languageCode,
  );
  // Retain successful private data only for its remaining short freshness
  // window. Account/plan/language changes and explicit invalidation dispose it.
  final lease = ref.keepAlive();
  Timer? expiry;
  ref.onCancel(() {
    expiry?.cancel();
    final remaining = notifier.remainingReuseTime;
    if (remaining <= Duration.zero) {
      lease.close();
    } else {
      expiry = Timer(remaining, lease.close);
    }
  });
  ref.onResume(() => expiry?.cancel());
  ref.onDispose(() => expiry?.cancel());
  return notifier;
});

/// Coordinates loading, filtering, archiving, and restoring notebook items.
class ErrorNotebookNotifier extends StateNotifier<ErrorNotebookState> {
  final ProblemsRepository _repository;
  final String _languageCode;
  final int? stageId;
  int _loadRevision = 0;
  Future<void>? _pendingLoad;
  ({bool archived,bool due,int page})? _pendingKey;
  // Cache only within this authenticated, stage/language-scoped notifier.
  final Map<({bool archived,bool due,int page}),({List<ErrorNotebookProblem> items,int total,int dueCount,DateTime at})> _pages = {};
  ({bool archived,bool due,int page}) get _key => (archived:state.includeArchived,due:state.dueOnly,page:state.page);

  static const _cacheLifetime = Duration(seconds: 30);

  Duration get remainingReuseTime {
    if (!mounted || _pendingLoad != null || !state.problems.hasValue) {
      return Duration.zero;
    }
    final page = _pages[_key];
    if (page == null) return Duration.zero;
    final remaining = _cacheLifetime - DateTime.now().difference(page.at);
    return remaining > Duration.zero ? remaining : Duration.zero;
  }

  ErrorNotebookNotifier({
    required ProblemsRepository repository,
    required String languageCode,
    this.stageId,
  })  : _repository = repository,
        _languageCode = languageCode,
        super(const ErrorNotebookState.loading()) {
    load();
  }

  Future<void> load({bool retainVisible = false, bool allowCached = false,
      bool force = false}) {
    if (!mounted) return Future<void>.value();
    final key = _key;
    final active = _pendingLoad;
    if (!force && active != null && _pendingKey == key) return active;
    final future = _load(key, retainVisible: retainVisible, allowCached: allowCached);
    _pendingKey = key;
    _pendingLoad = future;
    return future.whenComplete(() {
      if (identical(_pendingLoad, future)) {
        _pendingLoad = null;
        _pendingKey = null;
      }
    });
  }

  Future<void> _load(({bool archived,bool due,int page}) key,
      {required bool retainVisible, required bool allowCached}) async {
    final revision = ++_loadRevision;
    final cached = _pages[key];
    if(allowCached && cached!=null && DateTime.now().difference(cached.at)<_cacheLifetime){
      state=state.copyWith(problems:AsyncValue.data(cached.items),total:cached.total,dueCount:cached.dueCount);
      return;
    }
    if (!retainVisible || !state.problems.hasValue) {
      state = state.copyWith(problems: const AsyncValue.loading());
    }

    try {
      if(stageId==null||stageId!<=0){
        if(mounted&&revision==_loadRevision)state=state.copyWith(problems:const AsyncValue.data([]),total:0,dueCount:0);
        return;
      }
      final result=await _repository.getErrorNotebookPage(
        languageCode:_languageCode,includeArchived:state.includeArchived,
        stageId:stageId!,dueOnly:state.dueOnly,page:state.page,
      );
      if(!mounted||revision!=_loadRevision)return;
      final last=((result.total+AppConstants.pageSize-1)~/AppConstants.pageSize).clamp(1,10000).toInt();
      if(state.page>last){state=state.copyWith(page:last);await load();return;}
      if(_pages.length>=12)_pages.remove(_pages.keys.first);
      _pages[key]=(items:result.items,total:result.total,dueCount:result.dueCount,at:DateTime.now());
      state=state.copyWith(problems:AsyncValue.data(result.items),total:result.total,dueCount:result.dueCount);
    } catch (error, stackTrace) {
      if (!mounted || revision != _loadRevision) return;
      state = state.copyWith(
        problems: AsyncValue.error(error, stackTrace),
      );
    }
  }

  Future<void> setIncludeArchived(bool value) async {
    if (state.includeArchived == value) {
      return;
    }

    state = state.copyWith(includeArchived: value,dueOnly:false,page:1);
    await load(allowCached:true);
  }

  Future<void> setDueOnly(bool value) async {
    if(state.dueOnly==value)return;
    state=state.copyWith(dueOnly:value,page:1);
    await load(allowCached:true);
  }
  Future<void> setPage(int page) async {
    if(page==state.page||page<1||page>state.totalPages)return;
    state=state.copyWith(page:page);
    await load(allowCached:true);
  }

  Future<void> setArchived({
    required int problemId,
    required bool isArchived,
    int? notebookTrackId,
  }) async {
    if (state.busyProblemIds.contains(problemId)) {
      return;
    }

    state = state.copyWith(
      busyProblemIds: {...state.busyProblemIds, problemId},
    );

    try {
      final confirmed=await _repository.setErrorNotebookArchive(
        problemId: problemId,
        isArchived: isArchived,
        notebookTrackId: notebookTrackId,
      );
      if(confirmed!=isArchived)throw const FormatException('Archive state not confirmed');

      if (!mounted) return;
      _pages.clear();
      // Hide the moved row immediately; the authoritative reload refreshes
      // the list and totals without replacing the entire page with skeletons.
      final current = state.problems.valueOrNull;
      if (state.includeArchived != isArchived && current != null && current.any((item) => item.id == problemId)) {
        final moved=current.firstWhere((item)=>item.id==problemId);
        final wasDue=!state.includeArchived&&moved.nextReviewAt!=null&&!moved.nextReviewAt!.isAfter(DateTime.now());
        state = state.copyWith(
          problems: AsyncValue.data(current.where((item) => item.id != problemId).toList()),
          total:(state.total-1).clamp(0,state.total).toInt(),
          dueCount:wasDue?(state.dueCount-1).clamp(0,state.dueCount).toInt():state.dueCount,
        );
      }
      await load(retainVisible: true, force: true);
    } finally {
      if (mounted) {
        final nextBusy = {...state.busyProblemIds}..remove(problemId);
        state = state.copyWith(busyProblemIds: nextBusy);
      }
    }
  }
}
