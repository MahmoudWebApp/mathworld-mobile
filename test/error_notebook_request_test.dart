import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:mathworld_mobile/screens/dashboard/error_notebook_screen.dart';
import 'package:mathworld_mobile/models/problem.dart';
import 'package:mathworld_mobile/providers/learning_provider.dart';
import 'package:mathworld_mobile/repositories/problems_repository.dart';

typedef _Page = ({List<ErrorNotebookProblem> items, int total, int dueCount});

class _NotebookRepository implements ProblemsRepository {
  final requests = <Completer<_Page>>[];

  @override
  Future<_Page> getErrorNotebookPage({
    required String languageCode,
    required bool includeArchived,
    required int stageId,
    required bool dueOnly,
    required int page,
  }) {
    final request = Completer<_Page>();
    requests.add(request);
    return request.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _Page _empty = (items: <ErrorNotebookProblem>[], total: 0, dueCount: 0);

void main() {
  testWidgets('review filter stays usable with an unknown count and can clear', (tester) async {
    bool? choice;
    Widget render(bool selected,int? count)=>MaterialApp(home:Scaffold(body:NotebookReviewFilter(
      ar:false,selected:selected,dueCount:count,onSelected:(value)=>choice=value)));
    await tester.pumpWidget(render(false,null));
    expect(find.text('Due for review (—)'),findsOneWidget);
    await tester.tap(find.byType(FilterChip));
    expect(choice,isTrue);
    await tester.pumpWidget(render(true,null));
    expect(tester.widget<FilterChip>(find.byType(FilterChip)).selected,isTrue);
    await tester.tap(find.text('Clear filters'));
    expect(choice,isFalse);
    await tester.pumpWidget(render(false,2));
    expect(find.text('Due for review (2)'),findsOneWidget);
  });

  test('returning to all reviews reuses the successful scoped page', () async {
    final repository=_NotebookRepository();
    final notifier=ErrorNotebookNotifier(repository:repository,languageCode:'ar',stageId:2);
    addTearDown(notifier.dispose);
    final first=notifier.load();
    repository.requests.single.complete(_empty);
    await first;
    final filtered=notifier.setDueOnly(true);
    expect(repository.requests,hasLength(2));
    repository.requests.last.complete(_empty);
    await filtered;
    await notifier.setDueOnly(false);
    expect(repository.requests,hasLength(2));
  });

  test('concurrent reads of the same notebook page share one request', () async {
    final repository = _NotebookRepository();
    final notifier = ErrorNotebookNotifier(repository: repository,
        languageCode: 'ar', stageId: 2);
    addTearDown(notifier.dispose);

    final first = notifier.load();
    final second = notifier.load();
    expect(repository.requests, hasLength(1));
    expect(notifier.remainingReuseTime, Duration.zero);
    repository.requests.single.complete(_empty);
    await Future.wait([first, second]);
    expect(notifier.remainingReuseTime, greaterThan(Duration.zero));

    final refresh = notifier.load();
    expect(repository.requests, hasLength(2));
    repository.requests.last.complete(_empty);
    await refresh;
  });

  test('a new scope request does not coalesce with the previous filter', () async {
    final repository = _NotebookRepository();
    final notifier = ErrorNotebookNotifier(repository: repository,
        languageCode: 'ar', stageId: 2);
    addTearDown(notifier.dispose);

    final first = notifier.load();
    final filtered = notifier.setDueOnly(true);
    expect(repository.requests, hasLength(2));
    repository.requests.last.complete(_empty);
    await filtered;
    repository.requests.first.complete(_empty);
    await first;
  });

  test('late load on disposed notebook notifier does not start a request', () async {
    final repository = _NotebookRepository();
    final notifier = ErrorNotebookNotifier(repository: repository,
        languageCode: 'ar', stageId: 2);
    final first = notifier.load();
    notifier.dispose();
    await notifier.load();
    expect(repository.requests, hasLength(1));
    repository.requests.single.complete(_empty);
    await first;
  });
}
