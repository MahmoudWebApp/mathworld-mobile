import '../../widgets/geometric_celebration_painter.dart';
import '../../services/celebration_sound.dart';
import '../../providers/settings_provider.dart';
import 'dart:ui' as ui;
import 'dart:async';
import 'dart:typed_data';
import 'package:share_plus/share_plus.dart';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../widgets/mathworld_feedback.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_routes.dart';
import '../../config/design_tokens.dart';
import '../../config/atlas_geometry_tokens.dart';
import '../../utils/layout_utils.dart';
import '../../utils/student_presentation.dart';
import '../../utils/locale_text.dart';
import '../../core/utils/error_message.dart';
import '../../models/problem.dart';
import '../../providers/auth_provider.dart';
import '../../providers/repositories_provider.dart';
import '../../providers/stage_category_access_provider.dart';
import '../../providers/problem_details_provider.dart';
import '../../providers/problem_prefetch_provider.dart';
import '../../providers/learning_tracks_provider.dart';
import '../../widgets/app_states.dart';
import '../../widgets/mathsuper_file_progress.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/mobile_section.dart';
import '../../widgets/math_background.dart';
import '../../widgets/premium_button.dart';
import '../../widgets/rich_math_text.dart';
import '../../widgets/geometry_diagram.dart';
import '../../widgets/original_problem_visual.dart';
import '../../widgets/premium_solution_panel.dart';
import '../../services/premium_api_service.dart';
import '../../services/geometry_api_service.dart';
import '../../services/api_service.dart';

/// Displays one problem with a simple New / Needs Review / Solved journey.
class ProblemDetailsScreen extends ConsumerStatefulWidget {
  const ProblemDetailsScreen({super.key});

  @override
  ConsumerState<ProblemDetailsScreen> createState() =>
      _ProblemDetailsScreenState();
}

class _ProblemDetailsScreenState extends ConsumerState<ProblemDetailsScreen> {
  bool _autoRetryTriggered = false;
  bool _challengeAdvancePaused = false;
  final _continuationGate=ProblemContinuationGate();
  final _resultGate=ProblemResultGate();
  Timer? _challengeAdvanceTimer;
  (ProblemPrefetch,int,int,int,bool)? _lastWarm;

  @override
  void dispose() {
    _challengeAdvanceTimer?.cancel();
    super.dispose();
  }

  void _continueChallenge(StudentReadScope owner,int problemId) {
    _challengeAdvanceTimer?.cancel();
    if(!mounted)return;
    final current=ref.read(problemDetailsProvider(problemId));
    if(!_continuationGate.tryStart(routeCurrent:ModalRoute.of(context)?.isCurrent==true,
      scopeCurrent:owner.id!=null&&owner.role=='student'&&ref.read(studentReadScopeProvider)==owner,
      ready:!current.isRetryMode&&current.answerResult?.isCorrect==true))return;
    Navigator.pop(context,true);
  }

  void _pauseChallengeAdvance() {
    _challengeAdvanceTimer?.cancel();
    if (mounted) setState(() => _challengeAdvancePaused = true);
  }

  ({int? problemId, bool retry, bool dailyChallenge, int? nextProblemId, int? trackId, int? categoryId}) _readArguments() {
    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is int) {
      return (problemId: arguments, retry: false, dailyChallenge: false, nextProblemId: null, trackId: null, categoryId: null);
    }
    if (arguments is Map) {
      final rawId = arguments['problemId'] ?? arguments['id'];
      final id = rawId is int ? rawId : int.tryParse('$rawId');
      return (
        problemId: id,
        retry: arguments['retry'] == true,
        dailyChallenge: arguments['dailyChallenge'] == true,
        nextProblemId: arguments['nextProblemId'] is int ? arguments['nextProblemId'] as int : null,
        trackId: arguments['trackId'] is int ? arguments['trackId'] as int : null,
        categoryId: arguments['categoryId'] is int ? arguments['categoryId'] as int : null,
      );
    }
    return (problemId: null, retry: false, dailyChallenge: false, nextProblemId: null, trackId: null, categoryId: null);
  }

  @override
  Widget build(BuildContext context) {
    final routeArguments = _readArguments();
    final problemId = routeArguments.problemId;
    if (problemId == null) {
      return Scaffold(
        body: AppErrorView(
          message: 'invalid_route_arguments'.tr(),
          onRetry: () => Navigator.maybePop(context),
        ),
      );
    }

    final loggedIn = ref.watch(authProvider.select((state) => state.user != null));
    if (!loggedIn) {
      final lang = context.locale.languageCode;
      return Scaffold(
        appBar: AppBar(title: Text('problem_details'.tr())),
        body: MathBackground(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.login_rounded, size: 42),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    pickLocaleText(lang, 'سجّل دخولك حتى تحل هذه المسألة', 'Sign in to solve this problem', 'Log in om deze opgave op te lossen'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    onPressed: () => Navigator.pushNamed(context, AppRoutes.login),
                    child: Text(pickLocaleText(lang, 'تسجيل الدخول', 'Sign in', 'Inloggen')),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final ownerScope=ref.watch(studentReadScopeProvider);
    final state = ref.watch(problemDetailsProvider(problemId));
    final notifier = ref.read(problemDetailsProvider(problemId).notifier);
    final loadedProblem = state.problem.valueOrNull;
    final explicitScope=routeArguments.trackId!=null&&routeArguments.categoryId!=null;
    final selection=!routeArguments.dailyChallenge&&!explicitScope&&loadedProblem!=null
        ?ref.watch(trackSelectionProvider):null;
    final selected=selection?.hasError==false&&selection?.isLoading==false?selection?.valueOrNull:null;
    final selectedTrackId=trackNumber(selected?['TrackId']);
    final trackId=explicitScope?routeArguments.trackId:
        loadedProblem!=null&&trackNumber(selected?['StageId'])==loadedProblem.stageId&&selectedTrackId>0?selectedTrackId:null;
    final categoryId=explicitScope?routeArguments.categoryId:loadedProblem?.categoryId;
    final rawArguments=ModalRoute.of(context)?.settings.arguments;
    final rawPresentation=rawArguments is Map?rawArguments['presentationSelection']:null;
    final displaySelection=explicitScope&&rawPresentation is Map?Map<String,dynamic>.from(rawPresentation):selected;
    final presentation=loadedProblem==null||routeArguments.dailyChallenge?StudentPresentation.standard:problemPresentation(selection:displaySelection,stageId:loadedProblem.stageId,practiceScopeId:loadedProblem.practiceScopeId,trackId:trackId);
    final validScope=trackId!=null&&categoryId!=null&&loadedProblem?.categoryId==categoryId&&!routeArguments.dailyChallenge;
    final nextTrack=validScope
        ?ref.watch(nextTrackProblemProvider((trackId:trackId,categoryId:categoryId,afterProblemId:problemId))):null;
    final candidate=nextTrack?.hasError==false&&!nextTrack!.isLoading?nextTrack.valueOrNull:null;
    if(validScope&&candidate!=null&&!candidate.retry){
      final cache=ref.watch(problemPrefetchProvider);
      final warmKey=(cache,candidate.id,categoryId,trackId,state.answerResult!=null);
      if(_lastWarm!=warmKey){
        _lastWarm=warmKey;
        WidgetsBinding.instance.addPostFrameCallback((_){
          if(mounted&&_lastWarm==warmKey)cache.warm(candidate.id,categoryId,trackId);
        });
      }
    }else if(!validScope||nextTrack?.hasError==true){
      _lastWarm=null;
    }
    final nextId=validScope?candidate?.id:
        selection?.isLoading==true||selection?.hasError==true||explicitScope?null:routeArguments.nextProblemId;

    if (routeArguments.retry &&
        loadedProblem?.isInErrorNotebook == true &&
        !_autoRetryTriggered &&
        loadedProblem?.hasAttempted == true &&
        loadedProblem?.canRetry == true) {
      _autoRetryTriggered = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          notifier.startRetry();
        }
      });
    }

    return Scaffold(
      appBar: AppBar(
        // An explicit physical back arrow avoids a second RTL flip.
        leading: Builder(
          builder: (appBarContext) => IconButton(
            tooltip: MaterialLocalizations.of(appBarContext).backButtonTooltip,
            onPressed: () => Navigator.maybePop(appBarContext),
            icon: Icon(
              LayoutUtils.backArrow(appBarContext),
              textDirection: ui.TextDirection.ltr,
            ),
          ),
        ),
        // Keep the destination title absent until its stage is known; never
        // flash the legacy generic title before the actual stage heading.
        title: loadedProblem == null ? null : Text(
          loadedProblem.stageName.isNotEmpty
              ? loadedProblem.stageName : 'problem_details'.tr(),
          style: TextStyle(
            color: AppColors.stageForIdentity(
              loadedProblem.stageId, loadedProblem.stageName),
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: state.problem.when(
          loading: () => Center(child: _ProblemLoading(context.locale.languageCode == 'ar')),
          error: (error, _) => ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              AppErrorView(
                message: localizedErrorMessage(error),
                onRetry: notifier.load,
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: () => Navigator.maybePop(context),
                icon: Icon(LayoutUtils.backArrow(context), textDirection: ui.TextDirection.ltr),
                label: Text('category_locked_continue_free'.tr()),
              ),
            ],
          ),
          data: (problem) => _ProblemContent(
            problem: problem,
            presentation: presentation,
            state: state,
            allowNotebookRetry: routeArguments.retry,
            onOptionChanged: notifier.selectOption,
            isDailyChallenge: routeArguments.dailyChallenge,
            challengeAdvancePaused: _challengeAdvancePaused,
            onPauseChallengeAdvance: _pauseChallengeAdvance,
            onContinueChallenge: () => _continueChallenge(ownerScope,problemId),
            nextTrackKey: validScope?(trackId:trackId,categoryId:categoryId,afterProblemId:problemId):null,
            onNextProblem: !validScope&&nextId==null ? null : () {
              if(!mounted)return;
              final freshState=validScope?ref.read(nextTrackProblemProvider((trackId:trackId,categoryId:categoryId,afterProblemId:problemId))):null;
              final fresh=freshState?.valueOrNull;
              final ready=validScope?freshState?.isLoading==false&&freshState?.hasError==false&&fresh!=null&&fresh.id!=problemId:nextId!=null&&nextId!=problemId;
              if(!_continuationGate.tryStart(routeCurrent:ModalRoute.of(context)?.isCurrent==true,scopeCurrent:ownerScope.id!=null&&ref.read(studentReadScopeProvider)==ownerScope,ready:ready))return;
              if(fresh!=null&&explicitScope){
                Navigator.pop(context,fresh);
              }else if(fresh!=null){
                Navigator.pushReplacementNamed(context,AppRoutes.problemDetails,arguments:{
                  'problemId':fresh.id,'retry':fresh.retry,
                });
              }else{
                Navigator.pop(context,'nextProblem');
              }
            },
            nextTrackLoading: selection?.isLoading==true||nextTrack?.isLoading==true,
            nextTrackError: selection?.hasError==true||nextTrack?.hasError==true,
            nextTrackExhausted: nextTrack?.hasValue==true&&nextTrack?.isLoading==false&&nextTrack?.hasError==false&&candidate==null,
            onRetryNext: selection?.hasError==true?()=>ref.invalidate(trackSelectionProvider):validScope?()=>ref.invalidate(nextTrackProblemProvider((trackId:trackId,categoryId:categoryId,afterProblemId:problemId))):null,
            onSubmit: () => _runAction(context, () async {
              final owner=ref.read(studentReadScopeProvider);
              final previous=ref.read(problemDetailsProvider(problemId)).answerResult;
              await notifier.submitAnswer();
              if (!mounted||ref.read(studentReadScopeProvider)!=owner) return;
              final confirmed=ref.read(problemDetailsProvider(problemId)).answerResult;
              // Revalidate after an actual confirmed attempt, not a no-op submit.
              // Keep the server authoritative for retry/next ordering.
              if(validScope&&confirmed!=null&&!identical(previous,confirmed))ref.invalidate(nextTrackProblemProvider((trackId:trackId,categoryId:categoryId,afterProblemId:problemId)));
            }),
            onResultClosed: () {
              if (!routeArguments.dailyChallenge || !mounted || _challengeAdvancePaused) return;
              if (ref.read(problemDetailsProvider(problemId)).answerResult?.isCorrect == true) {
                _challengeAdvanceTimer?.cancel();
                _challengeAdvanceTimer = Timer(const Duration(seconds:8),()=>_continueChallenge(ownerScope,problemId));
              }
            },
            onResultOpened: () {
              if(!mounted||!_resultGate.tryOpen(routeCurrent:ModalRoute.of(context)?.isCurrent==true,
                scopeCurrent:ownerScope.id!=null&&ref.read(studentReadScopeProvider)==ownerScope))return false;
              _challengeAdvanceTimer?.cancel();
              return true;
            },
            onResultFinished: _resultGate.close,
            onStartRetry: notifier.startRetry,
            onCancelRetry: notifier.cancelRetry,
            onToggleFavorite: () =>
                _runAction(context, notifier.toggleFavorite),
          ),
        ),
      ),
    );
  }

  Future<void> _runAction(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      showMathWorldNotice(context,localizedErrorMessage(error),kind:MathWorldNoticeKind.error);
    }
  }
}

class _ProblemContent extends ConsumerWidget {
  final Problem problem;
  final ProblemDetailsState state;
  final StudentPresentation presentation;
  final bool allowNotebookRetry;
  final bool isDailyChallenge;
  final bool challengeAdvancePaused;
  final VoidCallback onPauseChallengeAdvance;
  final VoidCallback onContinueChallenge;
  final VoidCallback? onNextProblem;
  final NextTrackProblemKey? nextTrackKey;
  final bool Function() onResultOpened;
  final VoidCallback onResultClosed,onResultFinished;
  final bool nextTrackLoading,nextTrackError,nextTrackExhausted;
  final VoidCallback? onRetryNext;
  final ValueChanged<int?> onOptionChanged;
  final Future<void> Function() onSubmit;
  final VoidCallback onStartRetry;
  final VoidCallback onCancelRetry;
  final VoidCallback onToggleFavorite;

  const _ProblemContent({
    required this.problem,
    required this.state,
    required this.presentation,
    required this.allowNotebookRetry,
    required this.isDailyChallenge,
    required this.challengeAdvancePaused,
    required this.onPauseChallengeAdvance,
    required this.onContinueChallenge,
    required this.onNextProblem,
    required this.nextTrackKey,
    required this.onResultOpened,
    required this.onResultClosed,
    required this.onResultFinished,
    required this.nextTrackLoading,
    required this.nextTrackError,
    required this.nextTrackExhausted,
    required this.onRetryNext,
    required this.onOptionChanged,
    required this.onSubmit,
    required this.onStartRetry,
    required this.onCancelRetry,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = context.locale.languageCode;
    final isArabic = lang == 'ar';
    final early=presentation==StudentPresentation.early;
    final canSelect = state.answerResult == null &&
        (!problem.hasAttempted || state.isRetryMode);
    final solved=state.answerResult?.isCorrect ?? problem.isSolved;
    Future<void> openResult({bool celebrate=false}) async {
      if(!context.mounted||!onResultOpened())return;
      final owner=ref.read(studentReadScopeProvider);
      try {
      final confirmedResult = ref.read(problemDetailsProvider(problem.id)).answerResult;
      final freshSuccess = celebrate && confirmedResult?.isCorrect == true;
      if (freshSuccess) {
        final feedback = ref.read(settingsProvider);
        unawaited(CelebrationSound.play(enabled: feedback.celebrationSound));
        unawaited(CelebrationSound.haptic(enabled: feedback.celebrationHaptics));
      }
      if(freshSuccess && !MediaQuery.of(context).disableAnimations){
        await showDialog<void>(context:context,barrierDismissible:false,builder:(celebrationContext)=>_CorrectAnswerCelebration(points:confirmedResult?.pointsEarned??0));
        if(!context.mounted||ref.read(studentReadScopeProvider)!=owner)return;
      }
      
      final action=await showDialog<String>(context:context,builder:(dialogContext)=>Consumer(
        builder:(dialogContext,dialogRef,_) {
          final activeState=dialogRef.watch(problemDetailsProvider(problem.id));
          final activeProblem=activeState.problem.valueOrNull;
          if(activeProblem==null||activeState.answerResult==null||activeState.isRetryMode){
            return AlertDialog(content:Text(pickLocaleText(lang,'النتيجة غير متاحة','Result unavailable','Resultaat niet beschikbaar')));
          }
    final solution = _solutionText(activeProblem, activeState);
    final structure = !activeState.isRetryMode&&(activeState.answerResult?.isCorrect??activeProblem.isSolved)?activeState.answerResult?.solutionStructure??activeProblem.solutionStructure:null;
    final solved=activeState.answerResult?.isCorrect ?? activeProblem.isSolved;
    final videoUrl = solved && !activeState.isRetryMode
        ? activeState.answerResult?.youtubeSolutionUrl ?? activeProblem.youtubeSolutionUrl
        : null;


          final next=nextTrackKey==null?null:dialogRef.watch(nextTrackProblemProvider(nextTrackKey!));
          final nextLoading=next?.isLoading??nextTrackLoading;
          final nextError=next?.hasError??nextTrackError;
          final hasNext=nextTrackKey==null?onNextProblem!=null:next?.valueOrNull!=null&&!nextLoading&&!nextError;
          return MobileStudyDialog(
            stackActions: true,
            title: solved ? pickLocaleText(lang,'أحسنت!','Well done!','Goed gedaan!') : pickLocaleText(lang,'حاول مرة أخرى','Try again','Probeer opnieuw'),
            accent: solved ? AppColors.success : AppColors.error,
            content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              _AnswerResultCard(result:activeState.answerResult!),
              if(solved)...[
                _ProblemDocumentActions(problemId:activeProblem.id,isArabic:isArabic),
                const SizedBox(height:16),
                Text(pickLocaleText(lang,'السؤال','Question','Opgave'),style:Theme.of(dialogContext).textTheme.titleMedium),
                RichMathText(text:activeProblem.questionText,isArabic:isArabic),
                OriginalProblemVisual(visual:activeProblem.questionVisual,problemId:activeProblem.id,scope:'question',isArabic:isArabic),
                if(solved && !activeState.isRetryMode) OriginalProblemVisual(visual:activeState.answerResult?.solutionVisual,problemId:activeProblem.id,scope:'solution',isArabic:isArabic),
        if (solution.isNotEmpty || structure != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Card(shape:RoundedRectangleBorder(borderRadius:AtlasGeometryTokens.surfaceRadius.resolve(Directionality.of(dialogContext))),child:ExpansionTile(
            key:ValueKey(('solution',activeProblem.id,solved)),
            initiallyExpanded:true,
            leading:Icon(Icons.menu_book_outlined,color:Theme.of(context).colorScheme.primary),
            title:Text('detailed_solution'.tr(),style:Theme.of(context).textTheme.titleMedium),
            childrenPadding:const EdgeInsets.fromLTRB(16,0,16,16),
            expandedCrossAxisAlignment:CrossAxisAlignment.stretch,
            children:[solution.trim().isNotEmpty ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final paragraph in solution.split(RegExp(r'\n\s*\n')).where((part) => part.trim().isNotEmpty))
                  Padding(padding: const EdgeInsets.only(bottom: 12), child: RichMathText(
                    text: paragraph.trim(), isArabic: isArabic,
                    style: Theme.of(context).textTheme.bodyLarge,
                  )),
              ],
            ) : structure==null ? const SizedBox.shrink() : Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(pickLocaleText(lang,'الفكرة والقانون','Idea and formula','Idee en formule'),style:Theme.of(context).textTheme.titleMedium),
              RichMathText(text:structure.idea,isArabic:isArabic),
              RichMathText(text:structure.formulaLatex,isArabic:isArabic,inline:true,assumeMath:true),
              const SizedBox(height:12),
              Text(pickLocaleText(lang,'خطوات الحل','Solution steps','Stappen van de oplossing'),style:Theme.of(context).textTheme.titleMedium),
              for(var i=0;i<structure.steps.length;i++) Padding(padding:const EdgeInsets.only(top:6),child:RichMathText(text:'${i+1}. ${structure.steps[i]}',isArabic:isArabic)),
              for(final entry in <(String,String)>[(pickLocaleText(lang,'التعويض','Substitution','Substitutie'),structure.substitution),(pickLocaleText(lang,'النتيجة والوحدة','Result and unit','Uitkomst en eenheid'),'${structure.result} ${structure.unit}'),(pickLocaleText(lang,'التحقق','Verification','Controle'),structure.verification),(pickLocaleText(lang,'الخطأ الشائع','Common error','Veelgemaakte fout'),structure.commonError)])...[
                const SizedBox(height:12),Text(entry.$1,style:Theme.of(context).textTheme.titleMedium),
                RichMathText(text:entry.$2,isArabic:isArabic),
              ],
            ])],
          )),
        ],
        if (videoUrl?.trim().isNotEmpty == true && !activeState.isRetryMode) ...[
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: () => _openVideo(context, videoUrl!),
            icon: const Icon(Icons.play_circle_outline_rounded),
            label: Text('video_solution'.tr()),
          ),
        ],

                if(solution.isEmpty&&structure==null)Text(pickLocaleText(lang,'الحل التفصيلي غير متوفر.','Detailed solution unavailable.','Uitgewerkte oplossing niet beschikbaar.')),
              ]else ...[
                const SizedBox(height:12),
                DeferredProblemHintSection(key:ValueKey((activeProblem.id,activeProblem.practiceScopeId,activeProblem.practiceCycleVersion)),problemId:activeProblem.id,practiceScopeId:activeProblem.practiceScopeId,practiceCycleVersion:activeProblem.practiceCycleVersion,isArabic:isArabic),
              ],
              if(!isDailyChallenge)...[
                if(nextError && !nextLoading)OutlinedButton(onPressed:onRetryNext,child:Text(pickLocaleText(lang,'إعادة تحميل المسألة التالية','Retry loading the next problem','Volgende opgave opnieuw laden'))),
                if(!nextError&&!nextLoading&&!hasNext&&(nextTrackKey!=null||nextTrackExhausted))Text(pickLocaleText(lang,'لا توجد مسائل أخرى غير محلولة ومتاحة في هذه الفئة.','No other available unsolved problems in this topic.','Geen andere onopgeloste opgaven in dit onderwerp.')),
              ],
              if(solved&&isDailyChallenge&&!challengeAdvancePaused)OutlinedButton(onPressed:(){onPauseChallengeAdvance();Navigator.pop(dialogContext,'review');},child:Text(pickLocaleText(lang,'إيقاف الانتقال التلقائي','Pause auto-advance','Automatisch doorgaan pauzeren'))),
            ]),
            actions:[
              if(!isDailyChallenge)TextButton.icon(onPressed:()=>Navigator.pop(dialogContext,'back'),icon:const Icon(Icons.list_alt_rounded),label:Text('back_to_problems'.tr()),style:TextButton.styleFrom(minimumSize:const Size(0,44))),
              if(!solved&&activeProblem.canRetry)FilledButton(onPressed:()=>Navigator.pop(dialogContext,'retry'),child:Text(pickLocaleText(lang,'إعادة المحاولة','Try again','Opnieuw proberen'))),
              if(isDailyChallenge&&canContinueAfterResult(solved:solved,daily:isDailyChallenge))FilledButton(onPressed:()=>Navigator.pop(dialogContext,'challenge'),child:Text(pickLocaleText(lang,'متابعة التحدي','Continue challenge','Ga verder met uitdaging'))),
              if(!isDailyChallenge)FilledButton.icon(style:FilledButton.styleFrom(minimumSize:const Size(0,48),shape:RoundedRectangleBorder(borderRadius:AtlasGeometryTokens.actionRadius.resolve(Directionality.of(dialogContext)))),onPressed: hasNext || (nextLoading && nextTrackKey != null) ? () => Navigator.pop(dialogContext,'next') : null,
                icon:LayoutUtils.forwardIcon(dialogContext),label:Text(pickLocaleText(lang,'المسألة التالية','Next problem','Volgende opgave'))),
            ],
          );
        },
      ));
      if(!context.mounted||ref.read(studentReadScopeProvider)!=owner||ModalRoute.of(context)?.isCurrent!=true)return;
      if(action=='retry')onStartRetry();
      else if(action=='next'){
        if(nextTrackKey!=null){
          final ready=await showGeneralDialog<bool>(
            context:context, transitionDuration:Duration.zero,
            pageBuilder:(page,_,__)=>Consumer(builder:(ctx,r,child){
              final same=r.watch(studentReadScopeProvider)==owner;
              final state=r.watch(nextTrackProblemProvider(nextTrackKey!));
              if(!same || !state.isLoading){
                WidgetsBinding.instance.addPostFrameCallback((_){
                  if(page.mounted && ModalRoute.of(page)?.isCurrent==true){
                    Navigator.pop(page,same && !state.hasError && state.valueOrNull!=null);
                  }
                });
              }
              return Scaffold(body:SafeArea(child:Center(child:_ProblemLoading(isArabic))));
            }),
          );
          if(!context.mounted||ref.read(studentReadScopeProvider)!=owner)return;
          if(ready!=true){onResultClosed();return;}
        }
        onNextProblem?.call();
      }
      else if(action=='challenge')onContinueChallenge();
      else if(action=='back')Navigator.maybePop(context);
      else if(action!='review')onResultClosed();
      } finally {
        onResultFinished();
      }
    }

    return ListView(
      padding: AppSpacing.studentPage,
      children: [
        Semantics(header:true,child:Text(pickLocaleText(lang,'حل المسألة','Solve the problem','Los de opgave op'),style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800))),
        const SizedBox(height:AppSpacing.sm),
        _ProblemHeader(
          problem: problem,
          isFavoriteBusy: state.isFavoriteBusy,
          onToggleFavorite: onToggleFavorite,
        ),
        if (problem.hasAttempted) ...[
          const SizedBox(height: AppSpacing.lg),
          _LearningSummaryCard(problem: problem),
        ],
        if (state.isRetryMode) ...[
          const SizedBox(height: AppSpacing.lg),
          _RetryModeBanner(onCancel: onCancelRetry),
        ],
        const SizedBox(height: AppSpacing.lg),
        MobilePanel(
          borderColor: AppColors.stageForIdentity(problem.stageId,problem.stageName),
          child: RichMathText(
            text: problem.questionText,
            isArabic: isArabic,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontSize: early?20:17,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
        OriginalProblemVisual(visual:problem.questionVisual,problemId:problem.id,scope:'question',isArabic:isArabic),
        if (problem.hasDiagram != false)
          _OptionalProblemDiagram(problemId: problem.id, isArabic: isArabic),
        const SizedBox(height: AppSpacing.xl),
        Text(
          'choose_answer'.tr(),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.md),
        RadioGroup<int>(
          groupValue: state.selectedOptionId,
          onChanged: canSelect && !state.isSubmitting ? onOptionChanged : (_) {},
          child: Column(
            children: [
              for (var index = 0; index < problem.options.length; index++) ...[
                _AnswerOptionCard(
                  option: problem.options[index],
                  early: early,
                  isArabic: isArabic,
                  isSelected:
                      state.selectedOptionId == problem.options[index].id,
                  isCorrect: _isCorrectOption(problem.options[index], state),
                  isWrong: _isWrongOption(problem.options[index], state),
                  enabled: canSelect && !state.isSubmitting,
                ),
                if (index < problem.options.length - 1)
                  const SizedBox(height: AppSpacing.md),
              ],
            ],
          ),
        ),
        if (canSelect) ...[
          if(!problem.isSolved&&!solved&&!state.isSubmitting)...[
            const SizedBox(height:AppSpacing.md),
            DeferredProblemHintSection(key:ValueKey(('solve-hints',problem.id,problem.practiceScopeId,problem.practiceCycleVersion)),problemId:problem.id,practiceScopeId:problem.practiceScopeId,practiceCycleVersion:problem.practiceCycleVersion,isArabic:isArabic),
          ],
          const SizedBox(height: AppSpacing.xl),
          PremiumButton(
            onPressed: state.selectedOptionId == null ||
                    state.isSubmitting
                ? null
                : () async {
                    await onSubmit();
                    if(!context.mounted)return;
                    final confirmed = ref.read(problemDetailsProvider(problem.id));
                    if (confirmed.answerResult != null) {
                      await openResult(celebrate: !confirmed.recoveredAnswer);
                    }
                  },
            label: state.isRetryMode
                ? 'submit_training_answer'.tr()
                : early?pickLocaleText(lang,'تحقق من إجابتي','Check my answer','Controleer mijn antwoord'):'submit_answer'.tr(),
            // A checkmark denotes submitting an answer in both RTL and LTR.
            // A paper-plane/send arrow misleadingly points the wrong way in Arabic.
            trailingIcon: Icons.check_circle_outline_rounded,
            isLoading: state.isSubmitting,
            expand: true,
          ),
        ],
        if (state.answerResult != null && !state.isRetryMode) ...[
          const SizedBox(height:AppSpacing.lg),
          OutlinedButton.icon(onPressed:openResult,icon:Icon(solved?Icons.check_circle_outline:Icons.lightbulb_outline),label:Text(solved?pickLocaleText(lang,'عرض الحل والنتيجة','View result and solution','Resultaat en oplossing bekijken'):pickLocaleText(lang,'التلميحات وإعادة المحاولة','Hints and retry','Hints en opnieuw proberen'))),
          if(canContinueAfterResult(solved:solved,daily:isDailyChallenge))ProblemContinuationActions(ar:isArabic,daily:isDailyChallenge,loading:nextTrackLoading,error:nextTrackError,exhausted:nextTrackExhausted,onNext:onNextProblem,onRetry:onRetryNext,onChallenge:onContinueChallenge),
        ],
        if ((allowNotebookRetry || !isDailyChallenge || state.answerResult?.isCorrect == false) && problem.hasAttempted &&
            problem.isInErrorNotebook && problem.canRetry &&
            !state.isRetryMode &&
            !state.isSubmitting) ...[
          const SizedBox(height: AppSpacing.lg),
          PremiumButton(
            onPressed: onStartRetry,
            label: 'train_again'.tr(),
            leadingIcon: Icons.model_training_rounded,
            expand: true,
          ),
        ],
        if (state.answerResult == null) ...[
          const SizedBox(height: AppSpacing.lg),
          TextButton.icon(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.list_alt_rounded),
            label: Text('back_to_problems'.tr()),
          ),
        ],
      ],
    );
  }

  bool _isCorrectOption(Option option, ProblemDetailsState state) {
    final result = state.answerResult;
    if (result == null) {
      return false;
    }
    if (result.correctOptionId != null) {
      return result.correctOptionId == option.id;
    }

    final correctText = result.correctOptionText;
    if (correctText != null && correctText.trim().isNotEmpty) {
      return _normalizeMathText(correctText) ==
          _normalizeMathText(option.latexCode);
    }

    return result.isCorrect && state.selectedOptionId == option.id;
  }

  String _normalizeMathText(String value) {
    return value
        .trim()
        .replaceAll(RegExp(r'^\$+|\$+$'), '')
        .replaceAll(RegExp(r'\s+'), '');
  }

  bool _isWrongOption(Option option, ProblemDetailsState state) {
    final result = state.answerResult;
    return result != null &&
        !result.isCorrect &&
        state.selectedOptionId == option.id;
  }

  String _solutionText(Problem problem, ProblemDetailsState state) {
    if (state.isRetryMode && state.answerResult == null) {
      return '';
    }
    if(!(state.answerResult?.isCorrect??problem.isSolved))return '';
    final resultSolution = state.answerResult?.detailedSolution.trim() ?? '';
    if (resultSolution.isNotEmpty) {
      return resultSolution;
    }
    if (problem.isSolved) {
      return problem.detailedSolution?.trim() ?? '';
    }
    return '';
  }

  Future<void> _openVideo(BuildContext context, String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    final isSupportedScheme =
        uri != null && (uri.scheme == 'https' || uri.scheme == 'http');

    var opened = false;
    if (isSupportedScheme) {
      try {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        opened = false;
      }
    }

    if (!opened && context.mounted) {
      showMathWorldNotice(context,'unable_to_open_link'.tr(),kind:MathWorldNoticeKind.error);
    }
  }
}


/// One successful navigation per mounted problem, even if a timer and a tap
/// arrive together. A failed readiness check must not consume the action.
/// One result presentation per route at a time, including celebration.
class ProblemResultGate {
  bool _open=false;
  bool tryOpen({required bool routeCurrent,required bool scopeCurrent}){
    if(_open||!routeCurrent||!scopeCurrent)return false;
    _open=true;
    return true;
  }
  void close()=>_open=false;
}

class ProblemContinuationGate {
  bool _started=false;
  bool tryStart({required bool routeCurrent,required bool scopeCurrent,required bool ready}){
    if(_started||!routeCurrent||!scopeCurrent||!ready)return false;
    _started=true;
    return true;
  }
}

// Ordinary practice allows moving on after any confirmed attempt; the daily
// challenge still requires a correct answer to continue.
bool canContinueAfterResult({required bool solved,required bool daily}) => solved || !daily;

/// Keep continuation available after dismissing the result dialog.
class ProblemContinuationActions extends StatelessWidget {
  const ProblemContinuationActions({super.key,required this.ar,required this.daily,
    required this.loading,required this.error,required this.exhausted,
    this.onNext,this.onRetry,this.onChallenge});
  final bool ar,daily,loading,error,exhausted;
  final VoidCallback? onNext,onRetry,onChallenge;
  @override Widget build(BuildContext context){
    final lang = ar ? 'ar' : (Localizations.maybeLocaleOf(context)?.languageCode == 'nl' ? 'nl' : 'en');
    final style=FilledButton.styleFrom(minimumSize:const Size(0,48),shape:const RoundedRectangleBorder());
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      const SizedBox(height:12),
      if(daily)FilledButton(style:style,onPressed:onChallenge,child:Text(pickLocaleText(lang,'متابعة التحدي','Continue challenge','Ga verder met uitdaging')))
      else ...[
        if(!loading && error)OutlinedButton(onPressed:onRetry,child:Text(pickLocaleText(lang,'إعادة تحميل المسألة التالية','Retry loading the next problem','Volgende opgave opnieuw laden')))
        else if(exhausted)Text(pickLocaleText(lang,'لا توجد مسائل أخرى غير محلولة ومتاحة في هذه الفئة.','No other available unsolved problems in this topic.','Geen andere onopgeloste opgaven in dit onderwerp.')),
        FilledButton.icon(key:const ValueKey('problem-next-inline'),style:style,
          onPressed:loading||error||exhausted?null:onNext,icon:LayoutUtils.forwardIcon(context),
          label:Text(pickLocaleText(lang,'المسألة التالية','Next problem','Volgende opgave'))),
      ],
    ]);
  }
}

/// Mount only inside a correct result dialog. The server rechecks Premium
/// and correct current-scope progress every time a document is requested.
class _ProblemDocumentActions extends ConsumerStatefulWidget {
  final int problemId;
  final bool isArabic;
  const _ProblemDocumentActions({required this.problemId,required this.isArabic});
  @override ConsumerState<_ProblemDocumentActions> createState()=>_ProblemDocumentActionsState();
}
class _ProblemDocumentActionsState extends ConsumerState<_ProblemDocumentActions>{
  bool _busy=false,_failed=false;
  Future<void> _download(String format) async {
    if(_busy||ref.read(studentPremiumProvider).valueOrNull!=true)return;
    final owner=ref.read(authProvider).user?.id;
    if(owner==null)return;
    setState((){_busy=true;_failed=false;});
    final lang = widget.isArabic ? 'ar' : (Localizations.maybeLocaleOf(context)?.languageCode == 'nl' ? 'nl' : 'en');
    try{
      final bytes=await prepareMathSuperFile(context,
        message:pickLocaleText(lang,'جارٍ تجهيز الملف…','Preparing file…','Bestand voorbereiden…'),
        prepare:()=>ref.read(apiClientProvider).getBinary('/problems/${widget.problemId}/export',queryParameters:{'format':format,'language':lang}),
      );
      if(!mounted||ref.read(authProvider).user?.id!=owner||ref.read(studentPremiumProvider).valueOrNull!=true)return;
      final valid=format=='pdf'
        ?bytes.length>100&&bytes[0]==37&&bytes[1]==80&&bytes[2]==68&&bytes[3]==70
        :bytes.length>100&&bytes[0]==80&&bytes[1]==75&&bytes[2]==3&&bytes[3]==4;
      if(!valid)throw const FormatException('Invalid export file');
      final mime=format=='pdf'?'application/pdf':'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      final name='MathSuper-question-${widget.problemId}-$lang.$format';
      final box=context.findRenderObject();
      final origin=box is RenderBox&&box.hasSize?box.localToGlobal(Offset.zero)&box.size:null;
      await SharePlus.instance.share(ShareParams(files:[XFile.fromData(Uint8List.fromList(bytes),mimeType:mime,name:name)],fileNameOverrides:[name],sharePositionOrigin:origin));
    }catch(_){if(mounted)setState(()=>_failed=true);}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  @override Widget build(BuildContext context){
    final premium=ref.watch(studentPremiumProvider).valueOrNull==true;
    if(!premium)return const SizedBox.shrink();
    final lang = widget.isArabic ? 'ar' : (Localizations.maybeLocaleOf(context)?.languageCode == 'nl' ? 'nl' : 'en');
    return Padding(padding:const EdgeInsets.only(top:16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(pickLocaleText(lang,'تحميل السؤال والحل','Download question and solution','Opgave en uitwerking downloaden'),style:Theme.of(context).textTheme.titleSmall),
      const SizedBox(height:8),
      Wrap(spacing:8,runSpacing:8,children:[
        FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:const Color(0xFFB91C1C),foregroundColor:Colors.white,minimumSize:const Size(48,48),padding:const EdgeInsets.symmetric(horizontal:14,vertical:10),shape:RoundedRectangleBorder(borderRadius:AtlasGeometryTokens.actionRadius.resolve(Directionality.of(context)))),onPressed:_busy?null:()=>_download('pdf'),icon:const Icon(Icons.picture_as_pdf_outlined,size:18),label:const Text('PDF')),
        FilledButton.icon(style:FilledButton.styleFrom(backgroundColor:const Color(0xFF2563EB),foregroundColor:Colors.white,minimumSize:const Size(48,48),padding:const EdgeInsets.symmetric(horizontal:14,vertical:10),shape:RoundedRectangleBorder(borderRadius:AtlasGeometryTokens.actionRadius.resolve(Directionality.of(context)))),onPressed:_busy?null:()=>_download('docx'),icon:const Icon(Icons.description_outlined,size:18),label:const Text('Word')),
      ]),
      if(_failed)Text(pickLocaleText(lang,'تعذّر تجهيز الملف. تحقق من الاشتراك والاتصال وحاول مجدداً.','Could not prepare the document. Check access and connection, then retry.','Kan het document niet voorbereiden. Controleer toegang en verbinding en probeer opnieuw.'),style:TextStyle(color:Theme.of(context).colorScheme.error)),
    ]));
  }
}

/// Defer entitlement and hint reads until the learner actually expands hints.
class DeferredProblemHintSection extends StatefulWidget{
  final int problemId;
  final int? practiceScopeId;
  final String? practiceCycleVersion;
  final bool isArabic;
  const DeferredProblemHintSection({super.key,required this.problemId,this.practiceScopeId,this.practiceCycleVersion,required this.isArabic,this.panelBuilder});
  // Injectable only for widget tests; the default always uses the existing Premium API.
  final WidgetBuilder? panelBuilder;
  @override State<DeferredProblemHintSection> createState()=>DeferredProblemHintSectionState();
}
class DeferredProblemHintSectionState extends State<DeferredProblemHintSection>{
  bool _opened=false;
  @override Widget build(BuildContext context){
    final lang = widget.isArabic ? 'ar' : (Localizations.maybeLocaleOf(context)?.languageCode == 'nl' ? 'nl' : 'en');
    return Card(child:ExpansionTile(
      leading:const Icon(Icons.lightbulb_outline_rounded,color:AppColors.rewardGold),
      title:Text(pickLocaleText(lang,'التلميحات','Hints','Hints')),
      maintainState:_opened,
      onExpansionChanged:(open){if(open&&!_opened)setState(()=>_opened=true);},
      children:[if(_opened)widget.panelBuilder?.call(context)??PremiumHintPanel(problemId:widget.problemId,practiceScopeId:widget.practiceScopeId,practiceCycleVersion:widget.practiceCycleVersion,service:PremiumApiService(ApiService()),isArabic:widget.isArabic)],
    ));
  }
}

class _LearningSummaryCard extends StatelessWidget {
  final Problem problem;
  const _LearningSummaryCard({required this.problem});

  @override
  Widget build(BuildContext context) {
    final solved = problem.isSolved;
    final needsReview = !solved && problem.hasAttempted;
    final color = solved ? AppColors.success :
        needsReview ? AppColors.error : AppColors.brandPurple;
    final lang = context.locale.languageCode;
    return GlassCard(
      child: Row(children: [
        Icon(solved ? Icons.check_circle_outline_rounded :
          needsReview ? Icons.error_outline_rounded : Icons.circle_outlined,
          color: color),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(
          solved ? pickLocaleText(lang,'محلولة بنجاح','Solved successfully','Goed opgelost') :
          needsReview ? pickLocaleText(lang,'تحتاج مراجعة','Needs review','Opnieuw bekijken') :
          pickLocaleText(lang,'جديدة','New','Nieuw'),
          style: Theme.of(context).textTheme.titleMedium,
        )),
      ]),
    );
  }
}

class _RetryModeBanner extends StatelessWidget {
  final VoidCallback onCancel;

  const _RetryModeBanner({required this.onCancel});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      color: AppColors.brandPurple.withValues(alpha: 0.08),
      border: BorderSide(
        color: AppColors.brandPurple.withValues(alpha: 0.28),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.model_training_rounded,
            color: AppColors.brandViolet,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'training_mode'.tr(),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text('training_mode_desc'.tr()),
              ],
            ),
          ),
          TextButton(onPressed: onCancel, child: Text('cancel'.tr())),
        ],
      ),
    );
  }
}

class _ProblemHeader extends StatelessWidget {
  final Problem problem;
  final bool isFavoriteBusy;
  final VoidCallback onToggleFavorite;

  const _ProblemHeader({
    required this.problem,
    required this.isFavoriteBusy,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
          Expanded(child:Wrap(spacing:AppSpacing.sm,runSpacing:AppSpacing.sm,crossAxisAlignment:WrapCrossAlignment.center,children:[
            _InfoPill(icon:Icons.category_outlined,label:problem.categoryName,color:AppColors.stageForIdentity(problem.stageId,problem.stageName)),
            Semantics(
              label: 'points_value'.tr(namedArgs: {'count': '${problem.points}'}),
              excludeSemantics: true,
              child: _InfoPill(icon: Icons.star_rounded, label: '${problem.points}', color: AppColors.pointsGold(context)),
            ),
          ])),
          const SizedBox(width:AppSpacing.sm),
            IconButton.filledTonal(
              iconSize: 28,
              style: IconButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: AppColors.error.withValues(alpha: 0.08),
                side: const BorderSide(color: AppColors.error),
              ),
              onPressed: isFavoriteBusy ? null : onToggleFavorite,
              tooltip: problem.isFavorite
                  ? 'remove_from_favorites'.tr()
                  : 'add_to_favorites'.tr(),
              icon: isFavoriteBusy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: AppInlineLoader(size:18),
                    )
                  : Icon(
                      problem.isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: AppColors.error,
                    ),
            ),
        ]),
      ],
    );
  }
}

class _AnswerOptionCard extends StatelessWidget {
  final bool early;
  final Option option;
  final bool isArabic;
  final bool isSelected;
  final bool isCorrect;
  final bool isWrong;
  final bool enabled;

  const _AnswerOptionCard({
    required this.option,
    required this.early,
    required this.isArabic,
    required this.isSelected,
    required this.isCorrect,
    required this.isWrong,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final stateColor = isCorrect
        ? AppColors.success
        : isWrong
            ? AppColors.error
            : isSelected
                ? scheme.primary
                : scheme.outline;

    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          stateColor.withValues(alpha: isCorrect || isWrong || isSelected ? 0.09 : 0),
          scheme.surface,
        ),
        border: BorderDirectional(
          start: BorderSide(color: stateColor,width: 3),
          top: BorderSide(color: scheme.outlineVariant),
          bottom: BorderSide(color: scheme.outlineVariant),
          end: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: RadioListTile<int>(
        value: option.id,
        enabled: enabled,
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: early?10:4,
        ),
        controlAffinity: ListTileControlAffinity.leading,
        secondary: isCorrect
            ? const Icon(Icons.check_circle_rounded, color: AppColors.success)
            : isWrong
                ? const Icon(Icons.cancel_rounded, color: AppColors.error)
                : null,
        title: Semantics(
          value: isCorrect
              ? pickLocaleText(isArabic ? 'ar' : (Localizations.maybeLocaleOf(context)?.languageCode == 'nl' ? 'nl' : 'en'), 'إجابة صحيحة', 'Correct answer', 'Goed antwoord')
              : isWrong
                  ? pickLocaleText(isArabic ? 'ar' : (Localizations.maybeLocaleOf(context)?.languageCode == 'nl' ? 'nl' : 'en'), 'إجابة خاطئة', 'Incorrect answer', 'Fout antwoord')
                  : isSelected
                      ? pickLocaleText(isArabic ? 'ar' : (Localizations.maybeLocaleOf(context)?.languageCode == 'nl' ? 'nl' : 'en'), 'الإجابة المختارة', 'Selected answer', 'Gekozen antwoord')
                      : null,
          child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            RichMathText(
              text: option.latexCode,
              isArabic: isArabic,
              inline: true,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700,fontSize:early?20:null),
            ),
          ]),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _InfoPill({required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      padding: icon == Icons.star_rounded ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: icon == Icons.star_rounded ? null : BoxDecoration(
        color: effectiveColor.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: effectiveColor.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: effectiveColor),
          const SizedBox(width: 5),
          Flexible(child:Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: effectiveColor,
                  shadows:icon==Icons.star_rounded&&Theme.of(context).brightness==Brightness.light?AppColors.rewardKeyline:null,
                ),
          )),
        ],
      ),
    );
  }
}

class _CorrectAnswerCelebration extends StatelessWidget {
  const _CorrectAnswerCelebration({required this.points});
  final int points;
  @override
  Widget build(BuildContext context) {
    final lang=context.locale.languageCode;
    final earned=NumberFormat.decimalPattern(intlLocaleFor(lang)).format(points);
    return Center(child:Material(type:MaterialType.transparency,child:Semantics(
      label:pickLocaleText(lang,'إجابة صحيحة','Correct answer','Goed antwoord'),
      child:TweenAnimationBuilder<double>(
        tween:Tween(begin:0.0,end:1.0),duration:const Duration(milliseconds:1400),
        onEnd:(){if(context.mounted&&ModalRoute.of(context)?.isCurrent==true)Navigator.pop(context);},
        builder:(context,value,child)=>Column(mainAxisSize:MainAxisSize.min,children:[
          SizedBox(width:240,height:240,child:Stack(alignment:Alignment.center,children:[
            Positioned.fill(child:CustomPaint(painter:GeometricCelebrationPainter(value))),
            Transform.scale(scale:.6+.4*Curves.easeOutBack.transform(value.clamp(0.0,1.0).toDouble()),child:const Icon(Icons.check_rounded,color:Colors.white,size:40)),
          ])),
          Text(pickLocaleText(lang,'أحسنت!','Well done!','Goed gedaan!'),style:Theme.of(context).textTheme.headlineSmall?.copyWith(color:Colors.white,fontWeight:FontWeight.w800)),
          if(points>0)...[
            const SizedBox(height:8),
            Text('points_earned_value'.tr(namedArgs:{'count':earned}),style:Theme.of(context).textTheme.titleLarge?.copyWith(color:const Color(0xFFFFE5A3),fontWeight:FontWeight.w800)),
          ],
        ]),
      ),
    )));
  }
}

class _AnswerResultCard extends StatelessWidget {
  final AnswerResult result;

  const _AnswerResultCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final resultColor = result.isCorrect ? AppColors.success : AppColors.error;
    final lang=context.locale.languageCode;
    final seconds=result.attemptTimeSeconds;
    final number=NumberFormat.decimalPattern(intlLocaleFor(lang));
    final duration=seconds<60?'${number.format(seconds)} ${pickLocaleText(lang,'ث','s','s')}':'${number.format(seconds~/60)} ${pickLocaleText(lang,'د','min','min')} ${number.format(seconds%60)} ${pickLocaleText(lang,'ث','s','s')}';
    return GlassCard(
      color: resultColor.withValues(alpha: 0.08),
      border: BorderSide(color: resultColor.withValues(alpha: 0.30)),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: resultColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              result.isCorrect ? Icons.check_rounded : Icons.close_rounded,
              color: resultColor,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.isCorrect
                      ? 'correct_answer'.tr()
                      : 'wrong_answer'.tr(),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: resultColor,
                      ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  result.isCorrect
                      ? pickLocaleText(lang,
                          'انتقلت المسألة إلى المحلولة بنجاح.',
                          'This problem is now solved successfully.',
                          'Deze opgave is nu succesvol opgelost.')
                      : pickLocaleText(lang,
                          'المسألة الآن في دفتر الأخطاء. يمكنك مراجعتها وحلها من هناك.',
                          'This problem is in your error notebook. Review and solve it there.',
                          'Deze opgave staat in je foutenschrift. Bekijk en los haar daar opnieuw op.'),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(spacing:12,runSpacing:6,crossAxisAlignment:WrapCrossAlignment.center,children:[
                  if(seconds>=0)Text('${pickLocaleText(lang,'وقت الحل','Time','Tijd')}: $duration',style:Theme.of(context).textTheme.bodySmall),
                  if(result.pointsEarned>0)Row(mainAxisSize:MainAxisSize.min,children:[
                    Icon(Icons.star_rounded,size:18,color:AppColors.pointsGold(context)),
                    const SizedBox(width:4),
                    Flexible(child:Text('points_earned_value'.tr(namedArgs:{'count':number.format(result.pointsEarned)}),style:TextStyle(fontWeight:FontWeight.w800,color:AppColors.pointsGold(context),shadows:Theme.of(context).brightness==Brightness.light?AppColors.rewardKeyline:null))),
                  ]),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Diagram is loaded separately so older problem payloads remain compatible.
class _OptionalProblemDiagram extends StatefulWidget {
  const _OptionalProblemDiagram({required this.problemId, required this.isArabic});
  final int problemId;
  final bool isArabic;

  @override
  State<_OptionalProblemDiagram> createState() => _OptionalProblemDiagramState();
}

class _OptionalProblemDiagramState extends State<_OptionalProblemDiagram> {
  late Future<Map<String, dynamic>?> _diagram;

  @override
  void initState() {
    super.initState();
    _diagram = GeometryApiService(ApiService()).getDiagram(widget.problemId);
  }

  @override
  void didUpdateWidget(covariant _OptionalProblemDiagram oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.problemId != widget.problemId) {
      _diagram = GeometryApiService(ApiService()).getDiagram(widget.problemId);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
    future: _diagram,
    builder: (context, snapshot) {
      final scene = snapshot.data;
      if (scene == null) return const SizedBox.shrink();
      // GeometryDiagram supplies the same bordered figure and caption as the web.
      // Avoid nesting an additional glass card around it on small screens.
      return GeometryDiagram(scene: scene, isArabic: widget.isArabic);
    },
  );
}

class _ProblemLoading extends StatefulWidget {
  const _ProblemLoading(this.ar);
  final bool ar;
  @override
  State<_ProblemLoading> createState()=>_LoaderState();
}

class _LoaderState extends State<_ProblemLoading> with SingleTickerProviderStateMixin {
  late final AnimationController spin=AnimationController(vsync:this,duration:const Duration(milliseconds:1800));
  @override
  void didChangeDependencies(){
    super.didChangeDependencies();
    if(MediaQuery.disableAnimationsOf(context)){
      spin.stop();
    }else if(!spin.isAnimating){
      spin.repeat();
    }
  }
  @override
  void dispose(){spin.dispose();super.dispose();}
  @override
  Widget build(BuildContext context){
    final lang=widget.ar?'ar':(Localizations.maybeLocaleOf(context)?.languageCode=='nl'?'nl':'en');
    return SingleChildScrollView(child:Semantics(liveRegion:true,child:Column(mainAxisSize:MainAxisSize.min,children:[
      RepaintBoundary(child:CustomPaint(size:const Size.square(184),painter:_OrbitPainter(spin))),
      const SizedBox(height:16),
      Text(pickLocaleText(lang,'قدّها! كمّل التحدّي','Keep the momentum!','Ga zo door!'),style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800)),
      const SizedBox(height:8),
      Text(pickLocaleText(lang,'جارٍ تجهيز المسألة…','Preparing your problem…','Je opgave voorbereiden…')),
    ])));
  }
}

class _OrbitPainter extends CustomPainter {
  _OrbitPainter(this.spin):super(repaint:spin);
  final Animation<double> spin;
  @override
  void paint(Canvas canvas,Size size){
    canvas.translate(size.width/2,size.height/2);
    const violet=Color(0xff7844ff),pink=Color(0xffef299f);
    final t=spin.value*6.283185307;
    canvas.drawCircle(Offset.zero,92,Paint()..shader=const RadialGradient(colors:[Color(0x407844ff),Color(0x007844ff)]).createShader(const Rect.fromLTWH(-92,-92,184,184)));
    for(var i=0;i<3;i++){
      canvas.save();
      canvas.rotate(i*1.04719755+t*.5);
      final orbit=Path()..addOval(const Rect.fromLTWH(-78,-34,156,68));
      canvas.drawPath(orbit,Paint()..style=PaintingStyle.stroke..strokeWidth=1.6..color=const Color(0x807844ff));
      final metric=orbit.computeMetrics().first;
      for(var j=0;j<9;j++){
        final pos=metric.getTangentForOffset(metric.length*((spin.value+i/3-j*.012)%1));
        if(pos!=null)canvas.drawCircle(pos.position,5-j*.5,Paint()..color=i==1?pink:violet);
      }
      canvas.restore();
    }
    canvas.drawCircle(Offset.zero,26,Paint()..shader=const LinearGradient(colors:[Color(0xff4021bd),violet,pink],begin:Alignment.topLeft,end:Alignment.bottomRight).createShader(const Rect.fromLTWH(-26,-26,52,52)));
    canvas.drawPath(Path()..moveTo(4,-18)..lineTo(-12,3)..lineTo(-1,3)..lineTo(-4,18)..lineTo(12,-3)..lineTo(1,-3)..close(),Paint()..color=Colors.white);
  }
  @override
  bool shouldRepaint(_OrbitPainter oldDelegate)=>oldDelegate.spin!=spin;
}
