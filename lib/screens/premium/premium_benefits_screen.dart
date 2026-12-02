import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../widgets/student_grid_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_routes.dart';
import '../../config/design_tokens.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/atlas_plan_comparison.dart';
import 'custom_exams_screen.dart';

/// The single membership entry point for Free and Premium learners.
/// Payment is deliberately not offered until a verified payment flow exists.
class PremiumBenefitsScreen extends ConsumerStatefulWidget {
  const PremiumBenefitsScreen({super.key});

  @override
  ConsumerState<PremiumBenefitsScreen> createState() =>
      _PremiumBenefitsScreenState();
}

class _PremiumBenefitsScreenState
    extends ConsumerState<PremiumBenefitsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(ref.read(authProvider.notifier).refreshProfile());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.locale.languageCode == 'ar';
    final premium = ref.watch(authProvider.select(
      (state) => state.user?.subscriptionType.toLowerCase() == 'premium',
    ));
    final theme = Theme.of(context);
    final examsEnabled=ref.watch(customExamAvailabilityProvider).valueOrNull==true;

    return Scaffold(
      appBar: AppBar(title: Text(
        premium
            ? (ar ? 'مميزات حسابي' : 'My account benefits')
            : (ar ? 'ترقية الحساب' : 'Upgrade account'),
      )),
      body: SafeArea(
          top: false,
          child: ListView(
            padding: AppSpacing.studentPage,
            children: [
              StudentGridHeader(title:premium?(ar?'مميزات حسابي':'My account benefits'):(ar?'ترقية الحساب':'Upgrade account'),subtitle:ar?'مقارنة Free وPremium':'Free vs Premium',color:const Color(0xFF514018),accent:AppColors.rewardGold,icon:Icons.workspace_premium_outlined),
              const SizedBox(height:AppSpacing.md),
              AtlasPlanComparison(arabic:ar,premium:premium,examsEnabled:examsEnabled),
              const SizedBox(height:AppSpacing.lg),
              if (!premium) ...[
                FilledButton.icon(
                  onPressed: () => Navigator.pushNamed(
                    context, AppRoutes.premiumGiftRedeem,
                  ),
                  icon: const Icon(Icons.redeem_rounded),
                  label: Text(ar
                      ? 'تفعيل Premium بكود'
                      : 'Redeem Premium code'),
                ),

              ] else ...[
                FilledButton.icon(
                  onPressed: () => Navigator.pushNamed(
                    context, AppRoutes.premiumReport,
                  ),
                  icon: const Icon(Icons.analytics_outlined),
                  label: Text(ar ? 'تقدم رحلتك' : 'Your journey progress'),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  ar ? 'خطة Premium مفعّلة على حسابك.' : 'Premium is active on your account.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
      ),
    );
  }

}
