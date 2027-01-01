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
import '../../utils/locale_text.dart';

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
    final lang = context.locale.languageCode;
    final ar = lang == 'ar';
    final premium = ref.watch(authProvider.select(
      (state) => state.user?.subscriptionType.toLowerCase() == 'premium',
    ));
    final theme = Theme.of(context);
    final examsEnabled=ref.watch(customExamAvailabilityProvider).valueOrNull==true;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
          top: false,
          child: ListView(
            padding: AppSpacing.studentPage,
            children: [
              StudentGridHeader(title:premium?pickLocaleText(lang,'مميزات حسابي','My account benefits','Mijn voordelen'):pickLocaleText(lang,'ترقية الحساب','Upgrade account','Account upgraden'),subtitle:pickLocaleText(lang,'مقارنة Free وPremium','Free vs Premium','Gratis vs. Premium'),color:const Color(0xFF514018),accent:AppColors.rewardGold,icon:Icons.workspace_premium_outlined),
              const SizedBox(height:AppSpacing.md),
              AtlasPlanComparison(arabic:ar,languageCode:lang,premium:premium,examsEnabled:examsEnabled),
              const SizedBox(height:AppSpacing.lg),
              if (!premium) ...[
              Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(pickLocaleText(lang, 'الشراء الإلكتروني غير متاح حالياً داخل التطبيق.', 'Online purchases are currently unavailable in the app.', 'Online aankopen zijn momenteel niet beschikbaar in de app.'), textAlign: TextAlign.center)),
                FilledButton.icon(
                  onPressed: () => Navigator.pushNamed(
                    context, AppRoutes.premiumGiftRedeem,
                  ),
                  icon: const Icon(Icons.redeem_rounded),
                  label: Text(pickLocaleText(lang,
                      'تفعيل Premium بكود',
                      'Redeem Premium code',
                      'Premium-code inwisselen')),
                ),

              ] else ...[
                FilledButton.icon(
                  onPressed: () => Navigator.pushNamed(
                    context, AppRoutes.premiumReport,
                  ),
                  icon: const Icon(Icons.route_outlined),
                  label: Text(pickLocaleText(lang, 'تقدم رحلتك', 'Your journey progress', 'Voortgang van je leerpad')),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  pickLocaleText(lang, 'خطة Premium مفعّلة على حسابك.', 'Premium is active on your account.', 'Premium is actief op je account.'),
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
