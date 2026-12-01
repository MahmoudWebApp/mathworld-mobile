import 'dart:ui' as ui;
import 'dart:math' as math;
import '../../widgets/premium_crown.dart';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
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
import '../../widgets/atlas_home_panel.dart';
import '../../widgets/math_background.dart';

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
    final ar = context.locale.languageCode == 'ar';
    if (code.isEmpty || code.length > 100) {
      setState(() => _error = ar ? 'أدخل كود هدية صحيحاً.'
          : 'Enter a valid gift code.');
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
      await _showCelebration(ar);
    } catch (error) {
      if (!sameOwner()) return;
      final localized = localizedErrorMessage(error);
      setState(() {
        _submitting = false;
        _error = localized.isNotEmpty ? localized : (ar
            ? 'الكود غير متاح أو مستخدم أو منتهي الصلاحية.'
            : 'Code unavailable, already used or expired.');
      });
    } finally {
      if (mounted && _submitting) setState(() => _submitting = false);
    }
  }

  Future<void> _showCelebration(bool ar) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Column(children: [
          const PremiumCrown(size: 48),
          const SizedBox(height: 12),
          Text(ar ? 'مبارك! تم تفعيل اشتراكك' : 'Congratulations! Your subscription is active', textAlign: TextAlign.center),
        ]),
        content: Stack(children: [
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(ar ? 'استمتع الآن بمزايا Premium.' : 'Enjoy your Premium benefits.', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            for (final feature in (ar
              ? ['جميع الفئات والمسائل', 'الامتحانات المخصصة والشهادات', 'التقارير المتقدمة', 'التلميحات وملفات الحل']
              : ['All topics and problems', 'Custom exams and certificates', 'Advanced reports', 'Hints and solution files']))
              Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
                const Icon(Icons.check_circle_outline, color: Colors.green, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(feature)),
              ])),
          ]),
          if (!MediaQuery.of(dialogContext).disableAnimations)
            Positioned.fill(child: IgnorePointer(child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0), duration: const Duration(milliseconds: 2200),
              builder: (_, progress, __) => CustomPaint(painter: _CelebrationPainter(progress)),
            ))),
        ]),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(dialogContext), child: Text(ar ? 'ابدأ الاستكشاف الآن' : 'Start exploring')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.locale.languageCode == 'ar';
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'تفعيل كود خصم Premium بنسبة 100%' : 'Redeem a 100% Premium code')),
      body: MathBackground(
        showSymbols: false,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const SizedBox(height: AppSpacing.lg),
            AtlasHomePanel(accent:AppColors.pointsGold(context),index:'14 / ∞',showConstruction:false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: Icon(Icons.card_giftcard_rounded,
                        color: AppColors.primary, size: 50),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    ar ? 'عندك كود خصم 100%؟' : 'Have a 100% discount code?',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    ar
                        ? 'أدخل كود الخصم 100% الصادر من الإدارة لتفعيل خطة Premium كاملة دون دفع.'
                        : 'Enter your 100% Premium access code issued by MathSuper to activate the full plan without payment.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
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
                      labelText: ar ? 'كود خصم 100%' : '100% access code',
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
                        ? (ar ? 'جارٍ التفعيل…' : 'Activating…')
                        : (ar ? 'تفعيل Premium' : 'Activate Premium')),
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
                      ar ? 'تم تفعيل Premium بنجاح!' : 'Premium activated!',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      ar
                          ? 'مدة الهدية: ${_result!.grantedDays} يوماً'
                          : 'Gift duration: ${_result!.grantedDays} days',
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      '${ar ? 'ينتهي' : 'Expires'}: '
                      '${MaterialLocalizations.of(context).formatMediumDate(_result!.expiresAtUtc.toLocal())}',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              ar
                  ? 'أكواد خصم 100% تُستخدم مرة واحدة ولا تتطلب وسيلة دفع.'
                  : '100% access codes are single-use and never require payment details.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _CelebrationPainter extends CustomPainter {
  final double progress;
  _CelebrationPainter(this.progress);
  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(7);
    final colors = [AppColors.primary, const Color(0xFFFF2399), const Color(0xFFEAB308)];
    for (var i = 0; i < 32; i++) {
      final x = random.nextDouble() * size.width;
      final speed = .65 + random.nextDouble() * .7;
      final y = (progress * speed * 1.5 - .25) * size.height;
      final paint = Paint()..color = colors[i % colors.length].withValues(alpha: (1 - progress).clamp(0.0, 1.0).toDouble());
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(progress * 7 + i);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-2, -4, 4, 8), const Radius.circular(1)), paint);
      canvas.restore();
    }
  }
  @override
  bool shouldRepaint(covariant _CelebrationPainter oldDelegate) => oldDelegate.progress != progress;
}
