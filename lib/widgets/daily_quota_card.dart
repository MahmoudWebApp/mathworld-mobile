import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/design_tokens.dart';
import '../providers/stage_category_access_provider.dart';
import 'glass_card.dart';
import '../utils/locale_text.dart';

/// Compatibility widget kept for existing imports.
/// Free learners have unlimited attempts within two stage categories.
/// Never fetch or enforce the legacy 10-questions-per-day counter.
class DailyQuotaCard extends ConsumerWidget {
  final int stageId;
  final bool compact;

  const DailyQuotaCard({
    super.key,
    required this.stageId,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (stageId <= 0) return const SizedBox.shrink();
    final lang = context.locale.languageCode;
    final premium = ref.watch(studentPremiumProvider);
    final isPremium = premium.valueOrNull == true;

    return GlassCard(
      padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isPremium ? Icons.workspace_premium_rounded : Icons.all_inclusive,
            size: 26,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pickLocaleText(lang, 'تدرّب بلا حدود', 'Unlimited practice', 'Onbeperkt oefenen'),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  premium.isLoading
                      ? pickLocaleText(lang, 'جارٍ التحقق من الاشتراك…', 'Checking membership…', 'Lidmaatschap controleren…')
                      : premium.hasError
                          ? pickLocaleText(lang,
                              'حل بلا حدود ضمن الفئات المفتوحة بحسابك.',
                              'Unlimited practice in your unlocked categories.',
                              'Onbeperkt oefenen in je ontgrendelde onderwerpen.')
                          : isPremium
                          ? pickLocaleText(lang,
                              'Premium: كل الفئات مفتوحة، والمسائل غير محدودة.',
                              'Premium: all categories unlocked, unlimited questions.',
                              'Premium: alle onderwerpen ontgrendeld, onbeperkt opgaven.')
                          : pickLocaleText(lang,
                              'Free: حل بلا حدود ضمن الفئتين المفتوحتين من كل مرحلة.',
                              'Free: unlimited questions in two unlocked categories per stage.',
                              'Gratis: onbeperkt opgaven in twee ontgrendelde onderwerpen per niveau.'),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
