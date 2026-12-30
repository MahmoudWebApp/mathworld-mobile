import 'dart:async';
import '../../services/celebration_sound.dart';
import '../../providers/settings_provider.dart';
import 'dart:ui' as ui;
import '../../widgets/geometric_celebration_painter.dart';
import '../../widgets/premium_crown.dart';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../widgets/student_grid_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/design_tokens.dart';
import '../../core/utils/error_message.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/premium_analytics_provider.dart';
import '../../providers/premium_reports_provider.dart';
import '../../providers/premium_gift_provider.dart';
import '../../providers/stage_category_access_provider.dart';
import '../../services/premium_gift_service.dart';
import '../../widgets/atlas_plan_comparison.dart';
import '../../widgets/mobile_section.dart';
import '../premium/custom_exams_screen.dart';
import '../../utils/locale_text.dart';

class PremiumGiftRedeemScreen extends ConsumerStatefulWidget {
  const PremiumGiftRedeemScreen({super.key});

  @override
  ConsumerState<PremiumGiftRedeemScreen> createState() =>
      _PremiumGiftRedeemScreenState();
}

class _PremiumGiftRedeemScreenState
    extends ConsumerState<PremiumGiftRedeemScreen> {
  final _controller = TextEditingController();
  bool _submitting = false;
  String? _error;
  PremiumGiftRedemption? _result;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _redeem() async {
    if (_submitting) return;
    final session = ref.read(authProvider);
    final owner = session.user?.id;
    if (!session.isAuthenticated || owner == null || session.user?.role != 'Student') return;
    bool sameOwner() => mounted && ref.read(authProvider).isAuthenticated &&
        ref.read(authProvider).user?.id == owner;
    final code = _controller.text.trim();
    final lang = context.locale.languageCode;
    if (code.isEmpty || code.length > 100) {
      setState(() => _error = pickLocaleText(lang, 'أدخل كود هدية صحيحاً.',
          'Enter a valid gift code.', 'Voer een geldige cadeaucode in.'));
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
      _result = null;
    });
    try {
      final result = await ref.read(premiumGiftServiceProvider).redeem(code);
      if (!sameOwner()) return;
      // The verified server grant also refreshes in-memory account status.
      await ref.read(authProvider.notifier).confirmPremiumGiftRedeemed();
      if (!sameOwner()) return;
      // Refresh all subscription and inbox surfaces after server redemption.
      ref.invalidate(studentPremiumProvider);
      ref.invalidate(stageCategoryAccessProvider);
      ref.invalidate(currentGradeReportProvider);
      ref.invalidate(premiumAnalyticsProvider);
      ref.invalidate(notificationInboxProvider);
      ref.invalidate(dashboardProvider);
      _controller.clear();
      setState(() {
        _result = result;
        _submitting = false;
      });
      if (!sameOwner()) return;
      await _showCelebration(lang);
    } catch (error) {
      if (!sameOwner()) return;
      final localized = localizedErrorMessage(error);
      setState(() {
        _submitting = false;
        _error = localized.isNotEmpty ? localized : pickLocaleText(lang,
            'الكود غير متاح أو مستخدم أو منتهي الصلاحية.',
            'Code unavailable, already used or expired.',
            'Code niet beschikbaar, al gebruikt of verlopen.');
      });
    } finally {
      if (mounted && _submitting) setState(() => _submitting = false);
    }
  }

  Future<void> _showCelebration(String lang) async {
    final ar = lang == 'ar';
    final feedback = ref.read(settingsProvider);
    unawaited(CelebrationSound.play(enabled: feedback.celebrationSound, premium: true));
    unawaited(CelebrationSound.haptic(enabled: feedback.celebrationHaptics, premium: true));
    final examsEnabled=ref.read(customExamAvailabilityProvider).valueOrNull==true;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => MobileStudyDialog(
        title: pickLocaleText(lang, 'مبارك! تم تفعيل اشتراكك', 'Congratulations! Your subscription is active', 'Gefeliciteerd! Je abonnement is actief'),
        accent: AppColors.rewardGoldInk,
        content: Stack(children: [
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(child: SizedBox.square(dimension: 124, child: Stack(
              alignment: Alignment.center,
              children: [
                if (!MediaQuery.of(dialogContext).disableAnimations)
                  Positioned.fill(child: IgnorePointer(child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 3200),
                    builder: (_, progress, __) => CustomPaint(painter: GeometricCelebrationPainter(progress, premium: true)),
                  ))),
                const PremiumCrown(size:64),
              ],
            ))),
            const SizedBox(height:12),
            Text(pickLocaleText(lang, 'استمتع الآن بمزايا Premium.', 'Enjoy your Premium benefits.', 'Geniet van je Premium-voordelen.'), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            for (final feature in premiumPlanFeatures(examsEnabled:examsEnabled))
              Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
                const Icon(Icons.check_circle_outline, color: Colors.green, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(feature.label(ar, languageCode: lang))),
              ])),
          ]),

        ]),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(dialogContext), child: Text(pickLocaleText(lang, 'ابدأ الاستكشاف الآن', 'Start exploring', 'Begin met ontdekken'))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(pickLocaleText(lang, 'تفعيل كود خصم Premium بنسبة 100%', 'Redeem a 100% Premium code', '100% Premium-code inwisselen'))),
      body: SafeArea(
        top:false,
        child: ListView(
          padding: AppSpacing.studentPage,
          children: [
            StudentGridHeader(title:pickLocaleText(lang,'تفعيل كود Premium','Redeem Premium code','Premium-code inwisselen'),subtitle:pickLocaleText(lang,'أدخل كود الخصم 100% الصادر من الإدارة لتفعيل Premium دون دفع.','Redeem your 100% access code for Premium benefits without payment.','Wissel je 100% toegangscode in voor Premium zonder betaling.'),color:const Color(0xFF514018),accent:AppColors.rewardGold,icon:Icons.card_giftcard_rounded),
            const SizedBox(height:16),
            MobilePanel(borderColor:AppColors.rewardGoldInk.withValues(alpha:.4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _controller,
                    enabled: !_submitting,
                    maxLength: 100,
                    textCapitalization: TextCapitalization.characters,
                    textDirection: ui.TextDirection.ltr,
                    textAlign: TextAlign.left,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      labelText: pickLocaleText(lang, 'كود خصم 100%', '100% access code', '100% toegangscode'),
                      hintText: 'MW-XXXXXXXXXXXX-XXXXXXXXXXXX-XXXXXXXXXXXX',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    onPressed: _submitting ? null : _redeem,
                    icon: _submitting
                        ? const SizedBox(
                            width: 18, height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.verified_outlined),
                    label: Text(_submitting
                        ? pickLocaleText(lang, 'جارٍ التفعيل…', 'Activating…', 'Activeren…')
                        : pickLocaleText(lang, 'تفعيل Premium', 'Activate Premium', 'Premium activeren')),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(_error!, style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    )),
                  ],
                  if (_result != null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const Icon(Icons.check_circle_rounded,
                        color: Colors.green, size: 34),
                    Text(
                      pickLocaleText(lang, 'تم تفعيل Premium بنجاح!', 'Premium activated!', 'Premium geactiveerd!'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      pickLocaleText(lang,
                          'مدة الهدية: ${_result!.grantedDays} يوماً',
                          'Gift duration: ${_result!.grantedDays} days',
                          'Cadeauduur: ${_result!.grantedDays} dagen'),
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      '${pickLocaleText(lang, 'ينتهي', 'Expires', 'Verloopt')}: '
                      '${MaterialLocalizations.of(context).formatMediumDate(_result!.expiresAtUtc.toLocal())}',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              pickLocaleText(lang,
                  'أكواد خصم 100% تُستخدم مرة واحدة ولا تتطلب وسيلة دفع.',
                  '100% access codes are single-use and never require payment details.',
                  '100% toegangscodes zijn eenmalig te gebruiken en vereisen geen betaalgegevens.'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

