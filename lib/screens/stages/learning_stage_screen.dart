import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_routes.dart';
import '../../config/design_tokens.dart';
import '../../core/utils/error_message.dart';
import '../../providers/auth_provider.dart';
import '../../providers/stages_provider.dart';
import '../../providers/learning_tracks_provider.dart';
import '../../widgets/learning_track_workspace.dart';
import '../../widgets/mobile_section.dart';
import '../../widgets/app_states.dart';
import '../../widgets/math_background.dart';
import '../../widgets/stage_math_glyph.dart';
import '../../widgets/premium_button.dart';
import '../../widgets/curriculum_framework_note.dart';
import '../../utils/locale_text.dart';

/// First-login stage onboarding and later stage switching.
/// All progress stays assigned to the original question stage in the API.
class LearningStageScreen extends ConsumerStatefulWidget {
  const LearningStageScreen({super.key, this.onCreateAccount});

  /// Only initial registration provides this; stage changes use the account API.
  final Future<void> Function(int stageId)? onCreateAccount;

  @override
  ConsumerState<LearningStageScreen> createState() =>
      _LearningStageScreenState();
}

class _LearningStageScreenState extends ConsumerState<LearningStageScreen> {
  int? _selectedStageId;
  bool _saving = false;

  Future<void> _save(int id) async {
    if (_saving) return;
    if (widget.onCreateAccount != null) {
      setState(() => _saving = true);
      try {
        await widget.onCreateAccount!(id);
        if (!mounted) return;
        Navigator.pushNamedAndRemoveUntil(
          context, AppRoutes.home, (_) => false,
        );
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(localizedErrorMessage(error))),
          );
        }
      } finally {
        if (mounted) setState(() => _saving = false);
      }
      return;
    }
    final session = ref.read(authProvider);
    final actor = session.user;
    if (!session.isAuthenticated || actor == null || actor.role.toLowerCase() != 'student') return;
    setState(() => _saving = true);
    try {
      // Like Web, check the published catalog before changing the account.
      // A grade choice uses the existing validated track-selection mutation.
      // Back/cancel before selecting a grade must not change stage or progress.
      final catalog = await ref.read(publishedTracksProvider(id).future);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final current = ref.read(authProvider);
      if (!current.isAuthenticated || current.user?.id != actor.id) return;
      final mode = stageSelectionMode(catalog);
      if (mode == StageSelectionMode.publishedTracks) {
        await Navigator.push(context, MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            appBar: AppBar(),
            body: SafeArea(top:false, child: LearningTrackWorkspace(
              stageId:id, catalog:catalog, selectionOnly:true,
            )),
          ),
        ));
        return;
      }
      // Preserve the legacy stage-only flow when the catalog is unavailable
      // by design (disabled or 404); an actual request failure is not fallback.
      if (mode == StageSelectionMode.noPublishedTracks) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(
          pickLocaleText(Localizations.localeOf(context).languageCode,
            'لا توجد صفوف أو مستويات منشورة حالياً.',
            'No published grades or levels are available yet.',
            'Nog geen gepubliceerde leerjaren of niveaus beschikbaar.'),
        )));
        return;
      }
      if (actor.currentStageId != id) {
        await ref.read(authProvider.notifier).chooseLearningStage(id);
      }
      if (!mounted || ModalRoute.of(context)?.isCurrent != true ||
          ref.read(authProvider).user?.id != actor.id) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.home,
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localizedErrorMessage(error))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stages = ref.watch(stagesProvider);
    final user = ref.watch(authProvider).user;
    final effective = _selectedStageId ?? user?.currentStageId;
    final language = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(widget.onCreateAccount != null
          ? pickLocaleText(language, 'اختيار المرحلة', 'Choose a stage', 'Kies een niveau')
          : pickLocaleText(language, 'المرحلة والصف', 'Stage and grade', 'Niveau en leerjaar'))),
      body: MathBackground(
        showSymbols: false,
        child: SafeArea(
          child: stages.when(
            loading: () => const AppContentSkeleton(cards:true,count:4),
            error: (error, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(localizedErrorMessage(error)),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton(
                    onPressed: () => ref.invalidate(stagesProvider),
                    child: Text('retry'.tr()),
                  ),
                ],
              ),
            ),
            data: (items) => items.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.school_outlined, size: 48,
                            color: Theme.of(context).colorScheme.onSurfaceVariant),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            pickLocaleText(language,
                                'لا توجد مراحل تعليمية متاحة حالياً',
                                'No learning stages are available yet',
                                'Er zijn nog geen onderwijsniveaus beschikbaar'),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          FilledButton.icon(
                            onPressed: () => ref.invalidate(stagesProvider),
                            icon: const Icon(Icons.refresh),
                            label: Text('retry'.tr()),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                MobilePanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(pickLocaleText(language, 'مسار تعلم يناسب مستواك', 'A learning path for your level', 'Een leerpad voor jouw niveau'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: AppSpacing.sm),
                  Text(pickLocaleText(language,
                    'يمكنك تغيير المرحلة لاحقاً دون فقدان نقاطك أو حلولك القديمة.',
                    'You can switch stages later without losing earlier points or solutions.',
                    'Je kunt later van niveau wisselen zonder eerdere punten of oplossingen te verliezen.'),
                    style: Theme.of(context).textTheme.bodyMedium),
                ])),
                const SizedBox(height: AppSpacing.md),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                    final columns = scale > 1.3 ? 1 : constraints.maxWidth >= 740 ? 2 : 1;
                    final width = (constraints.maxWidth - (columns - 1) * AppSpacing.md) / columns;
                    return Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.md,
                      children: [
                        for (final stage in items)
                          SizedBox(width: width, child: Builder(builder: (context) {
                            final selected = effective == stage.id;
                            final accent = AppColors.stageForOrder(stage.order);
                            final scheme = Theme.of(context).colorScheme;
                            return Semantics(
                              selected: selected,
                              child: Material(
                                color: selected ? Color.alphaBlend(accent.withValues(alpha: .08), scheme.surface) : scheme.surface,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md),
                                  side: BorderSide(color: selected ? accent : scheme.outlineVariant, width: selected ? 2 : 1)),
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  leading: StageMathGlyph(stageOrder: stage.order, color: accent, size: 43),
                                  title: Text(stage.getName(language), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                                  subtitle: user?.currentStageId == stage.id
                                    ? Text(pickLocaleText(language, 'المرحلة الحالية', 'Current stage', 'Huidig niveau')) : null,
                                  trailing: Icon(selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked, color: selected ? accent : scheme.onSurfaceVariant),
                                  enabled: !_saving,
                                  onTap: _saving ? null : () => setState(() => _selectedStageId = stage.id),
                                ),
                              ),
                            );
                          })),
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                const CurriculumFrameworkNote(),
                const SizedBox(height: AppSpacing.lg),
                PremiumButton(
                  label: widget.onCreateAccount != null
                      ? pickLocaleText(language, 'إكمال إنشاء الحساب', 'Finish registration', 'Registratie voltooien')
                      : pickLocaleText(language, 'متابعة', 'Continue', 'Doorgaan'),
                  trailingIcon: Icons.arrow_forward_rounded,
                  onPressed: effective == null || _saving
                      ? null
                      : () => _save(effective),
                  isLoading: _saving,
                  expand: true,
                ),
                if (effective == null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      'select_stage_to_continue'.tr(),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
