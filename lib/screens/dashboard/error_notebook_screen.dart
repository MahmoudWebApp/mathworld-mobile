import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_routes.dart';
import '../../config/design_tokens.dart';
import '../../core/utils/error_message.dart';
import '../../models/problem.dart';
import '../../providers/learning_provider.dart';
import '../../widgets/mathworld_pagination.dart';
import '../../widgets/app_states.dart';
import '../../widgets/mobile_section.dart';
import '../../widgets/student_grid_header.dart';
import '../../widgets/rich_math_text.dart';

/// Displays active problems from the student's error notebook.
class ErrorNotebookScreen extends ConsumerStatefulWidget {
  const ErrorNotebookScreen({super.key});

  @override
  ConsumerState<ErrorNotebookScreen> createState() =>
      _ErrorNotebookScreenState();
}

class _ErrorNotebookScreenState extends ConsumerState<ErrorNotebookScreen> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(errorNotebookProvider);
    final notifier = ref.read(errorNotebookProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text('error_notebook'.tr())),
      body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: state.problems.when(
                  skipLoadingOnRefresh:false,skipLoadingOnReload:false,
                  loading: () => const AppContentSkeleton(count:5,layout:AppSkeletonLayout.notebook),
                  error: (error, _) => AppErrorView(
                    message: localizedErrorMessage(error),
                    onRetry: notifier.load,
                  ),
                  data: (problems) {
                    final dueCount=state.dueCount;
                    final visible=problems;
                    final hasFilter=state.dueOnly;

                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md,
                          ),
                          child: MobilePanel(padding:const EdgeInsets.all(8),
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                FilterChip(
                                  selected: state.dueOnly,
                                  onSelected: notifier.setDueOnly,
                                  label: Text(context.locale.languageCode == 'ar'
                                      ? 'المراجعة المستحقة ($dueCount)'
                                      : 'Due for review ($dueCount)'),
                                  avatar: const Icon(Icons.event_repeat_rounded,
                                      size: 17),
                                ),
                                if (hasFilter)
                                  TextButton(
                                    onPressed: () => notifier.setDueOnly(false),
                                    child: Text(context.locale.languageCode == 'ar'
                                        ? 'إلغاء التصفية' : 'Clear filters'),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(child: _buildNotebookList(
                          context, visible, hasFilter, notifier,
                          state.page,state.totalPages,
                        )),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
      ),
    );
  }

  Widget _buildNotebookList(
    BuildContext context,
    List<ErrorNotebookProblem> problems,
    bool hasFilter,
    ErrorNotebookNotifier notifier,
    int page,int totalPages,
  ) {
    if (problems.isEmpty) {
      return RefreshIndicator(
                        onRefresh: () => notifier.load(retainVisible: true),
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: AppSpacing.studentPage,
                          children: [
                            StudentGridHeader(title:'error_notebook'.tr(),color:const Color(0xFF78350F),accent:const Color(0xFFFED7AA),icon:Icons.auto_stories_outlined),
                            const SizedBox(height:16),
                            AppEmptyView(
                              icon: Icons.auto_stories_outlined,
                              title: 'error_notebook_empty'.tr(),
                              subtitle: hasFilter
                                  ? (context.locale.languageCode == 'ar'
                                      ? 'لا توجد مسائل مطابقة لهذه التصفية.'
                                      : 'No problems match these filters.')
                                  : ('error_notebook_empty_desc'.tr()),

                            ),
                          ],
                        ),
                      );
    }

                    return RefreshIndicator(
                      onRefresh: () => notifier.load(retainVisible: true),
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          0,
                          AppSpacing.lg,
                          AppSpacing.xl,
                        ),
                        itemCount: problems.length+2,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, index) {
                          if(index==0)return StudentGridHeader(title:'error_notebook'.tr(),color:const Color(0xFF78350F),accent:const Color(0xFFFED7AA),icon:Icons.auto_stories_outlined);
                          if(index==problems.length+1&&totalPages<=1)return const SizedBox.shrink();
                          if(index==problems.length+1)return MathWorldPagination(page:page,pageCount:totalPages,arabic:context.locale.languageCode=='ar',onChanged:notifier.setPage);
                          final problem = problems[index-1];
                          return _ErrorNotebookCard(
                            problem: problem,
                            onOpen: () {
                              Navigator.pushNamed(
                                context,
                                AppRoutes.problemDetails,
                                arguments: {
                                  'problemId': problem.id,
                                  'retry': true,
                                },
                              );
                              // Confirmed answers already invalidate the notebook.
                              // A simple return must not reload a disposed notifier.
                            },
                          );
                        },
                      ),
                    );
  }
}

class _ErrorNotebookCard extends StatelessWidget {
  final ErrorNotebookProblem problem;
  final VoidCallback onOpen;

  const _ErrorNotebookCard({
    required this.problem,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final masteryColor = _masteryColor(problem.masteryStatus);

    return MobilePanel(padding:const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: masteryColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(
                  Icons.menu_book_outlined,
                  color: masteryColor,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: RichMathText(
                  text: problem.title,
                  isArabic: context.locale.languageCode == 'ar',
                  inline: true,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        height:
                            context.locale.languageCode == 'ar' ? 1.65 : 1.4,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _NotebookPill(
                icon: Icons.school_outlined,
                label: problem.stageName,
                color: AppColors.primary,
              ),
              _NotebookPill(
                icon: Icons.category_outlined,
                label: problem.categoryName,
                color: AppColors.cyan,
              ),
              _NotebookPill(
                icon: Icons.replay_rounded,
                label: 'attempts_value'.tr(
                  namedArgs: {'count': '${problem.attemptCount}'},
                ),
                color: AppColors.warning,
              ),
              _NotebookPill(
                icon: _masteryIcon(problem.masteryStatus),
                label: _masteryLabel(problem.masteryStatus),
                color: masteryColor,
              ),
            ],
          ),
          if (problem.nextReviewAt != null) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                const Icon(
                  Icons.event_repeat_rounded,
                  size: 19,
                  color: AppColors.warning,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'next_review_value'.tr(
                      namedArgs: {
                        'date': DateFormat.yMMMd(
                          context.locale.toString(),
                        ).format(problem.nextReviewAt!),
                      },
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: onOpen,
              icon: const Icon(Icons.model_training_rounded),
              label: Text('train_again'.tr()),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotebookPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _NotebookPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 230),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

String _masteryLabel(String status) {
  switch (status.toLowerCase()) {
    case 'needsreview':
      return 'mastery_needs_review'.tr();
    case 'practicing':
      return 'mastery_practicing'.tr();
    case 'mastered':
      return 'mastery_mastered'.tr();
    default:
      return 'mastery_new'.tr();
  }
}

Color _masteryColor(String status) {
  switch (status.toLowerCase()) {
    case 'needsreview':
      return AppColors.error;
    case 'practicing':
      return AppColors.warning;
    case 'mastered':
      return AppColors.success;
    default:
      return AppColors.cyan;
  }
}

IconData _masteryIcon(String status) {
  switch (status.toLowerCase()) {
    case 'needsreview':
      return Icons.error_outline_rounded;
    case 'practicing':
      return Icons.model_training_rounded;
    case 'mastered':
      return Icons.workspace_premium_rounded;
    default:
      return Icons.fiber_new_rounded;
  }
}
