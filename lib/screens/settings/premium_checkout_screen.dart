import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../../widgets/mathworld_feedback.dart';
import '../../widgets/mathworld_pagination.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_routes.dart';
import '../../config/design_tokens.dart';
import '../../core/utils/error_message.dart';
import '../../providers/premium_checkout_provider.dart';
import '../../services/premium_checkout_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/math_background.dart';
import '../../utils/locale_text.dart';

/// Price previews and order history never activate Premium or take payment.
class PremiumCheckoutScreen extends ConsumerStatefulWidget {
  const PremiumCheckoutScreen({super.key});

  @override
  ConsumerState<PremiumCheckoutScreen> createState() => _PremiumCheckoutScreenState();
}

class _PremiumCheckoutScreenState extends ConsumerState<PremiumCheckoutScreen> {
  final _code = TextEditingController();
  PremiumDiscountQuote? _quote;
  PremiumCheckoutHistory? _history;
  String? _quoteError;
  String? _historyError;
  bool _checking = false;
  bool _loading = false;
  bool _cancelling = false;
  int _page = 1;
  int _quoteGeneration = 0;
  int _historyGeneration = 0;

  String get _lang => context.locale.languageCode;
  bool get _ar => _lang == 'ar';
  String _usd(double number) => 'USD ' + number.toStringAsFixed(2);

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadOrders);
  }

  @override
  void dispose() {
    _quoteGeneration++;
    _historyGeneration++;
    _code.dispose();
    super.dispose();
  }

  Future<void> _preview() async {
    final code = _code.text.trim();
    if (code.isEmpty || _checking) return;
    final token = ++_quoteGeneration;
    setState(() {
      _checking = true;
      _quote = null;
      _quoteError = null;
    });
    try {
      final result = await ref.read(premiumCheckoutServiceProvider).quote(code);
      if (!mounted || token != _quoteGeneration) return;
      setState(() => _quote = result);
    } catch (error) {
      if (!mounted || token != _quoteGeneration) return;
      setState(() => _quoteError = localizedErrorMessage(error));
    } finally {
      if (mounted && token == _quoteGeneration) {
        setState(() => _checking = false);
      }
    }
  }

  Future<void> _loadOrders() async {
    if (!mounted) return;
    final token = ++_historyGeneration;
    setState(() {
      _loading = true;
      _historyError = null;
    });
    try {
      final result = await ref.read(premiumCheckoutServiceProvider).history(page: _page);
      if (!mounted || token != _historyGeneration) return;
      setState(() => _history = result);
    } catch (error) {
      if (!mounted || token != _historyGeneration) return;
      setState(() {
        _history = null;
        _historyError = localizedErrorMessage(error);
      });
    } finally {
      if (mounted && token == _historyGeneration) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _cancel(PremiumCheckoutOrder order) async {
    if (_cancelling) return;
    final lang = _lang;
    final confirm=await showMathWorldConfirmation(context,
      title:pickLocaleText(lang,'إلغاء طلب الاشتراك؟','Cancel checkout order?','Bestelling annuleren?'),
      message:pickLocaleText(lang,'يمكن إلغاء الطلب المبدئي غير المدفوع فقط.','Only unpaid checkout drafts can be cancelled.','Alleen onbetaalde conceptbestellingen kunnen worden geannuleerd.'),
      cancel:pickLocaleText(lang,'رجوع','Back','Terug'),confirm:pickLocaleText(lang,'تأكيد','Confirm','Bevestigen'));
    if (confirm != true || !mounted) return;
    setState(() => _cancelling = true);
    try {
      await ref.read(premiumCheckoutServiceProvider).cancelDraft(order.id);
      if (!mounted) return;
      await _loadOrders();
    } catch (error) {
      if (!mounted) return;
      showMathWorldNotice(context,localizedErrorMessage(error),kind:MathWorldNoticeKind.error);
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  String _status(String status) {
    final lang = _lang;
    switch (status) {
      case 'Pending': return pickLocaleText(lang, 'بانتظار الدفع', 'Pending payment', 'In afwachting van betaling');
      case 'Paid': return pickLocaleText(lang, 'مدفوع', 'Paid', 'Betaald');
      case 'Failed': return pickLocaleText(lang, 'فشل', 'Failed', 'Mislukt');
      case 'Cancelled': return pickLocaleText(lang, 'ملغى', 'Cancelled', 'Geannuleerd');
      case 'Refunded': return pickLocaleText(lang, 'مسترد', 'Refunded', 'Terugbetaald');
      default: return status;
    }
  }

  Widget _price(String title, double amount, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(title),
      Text(_usd(amount),
        style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    final lang = _lang;
    final ar = _ar;
    final pages = _history == null ? 1 : (_history!.total / 10).ceil().clamp(1, 1000000);
    return Scaffold(
      appBar: AppBar(title: Text(pickLocaleText(lang, 'Premium والخصومات', 'Premium & discounts', 'Premium en kortingen'))),
      body: MathBackground(
        showSymbols: false,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Center(child: Icon(Icons.workspace_premium_rounded,
                size: 40, color: AppColors.primary)),
              const SizedBox(height: 12),
              Text(pickLocaleText(lang, 'الاشتراك السنوي: 5 دولارات', 'Annual Premium: USD 5', 'Jaarlijks Premium: USD 5'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(pickLocaleText(lang,
                  'المجاني: فئتان بكل مرحلة وحل غير محدود. Premium: جميع الفئات والحلول المسبقة والإحصائيات.',
                  'Free: two categories per stage, unlimited practice. Premium: every category, solution previews and analytics.',
                  'Gratis: twee onderwerpen per niveau, onbeperkt oefenen. Premium: alle onderwerpen, uitwerkingen en analyses.')),
              const SizedBox(height: 16),
              TextField(
                controller: _code,
                maxLength: 60,
                textDirection: ui.TextDirection.ltr,
                textCapitalization: TextCapitalization.characters,
                autocorrect: false,
                enableSuggestions: false,
                onChanged: (_) {
                  _quoteGeneration++;
                  setState(() {
                    _checking = false;
                    _quote = null;
                    _quoteError = null;
                  });
                },
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  labelText: pickLocaleText(lang, 'كود خصم', 'Discount code', 'Kortingscode'),
                  hintText: 'MD-XXXXXXXXXXXX-XXXXXXXXXXXX-XXXXXXXXXXXX',
                ),
              ),
              FilledButton(
                onPressed: _checking || _code.text.trim().isEmpty ? null : _preview,
                child: Text(_checking ? pickLocaleText(lang, 'جارٍ التحقق…', 'Checking…', 'Controleren…')
                    : pickLocaleText(lang, 'معاينة الخصم', 'Preview discount', 'Korting bekijken')),
              ),
              if (_quoteError != null)
                Text(_quoteError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              if (_quote != null) ...[
                const SizedBox(height: 16),
                _price(pickLocaleText(lang, 'السعر الأصلي', 'Subtotal', 'Subtotaal'), _quote!.subtotalUsd),
                _price(pickLocaleText(lang, 'الخصم', 'Discount', 'Korting'), -_quote!.discountUsd),
                const Divider(),
                _price(pickLocaleText(lang, 'بعد الخصم', 'Total', 'Totaal'), _quote!.totalUsd, bold: true),
                Text(pickLocaleText(lang, 'ينتهي: ', 'Expires: ', 'Verloopt: ') +
                    MaterialLocalizations.of(context).formatMediumDate(_quote!.endsAtUtc.toLocal())),
              ],
              const SizedBox(height: 14),
              Text(pickLocaleText(lang,
                  'هذه معاينة فقط: الدفع الإلكتروني غير مفعّل، والسعر غير محجوز ولا يفعّل Premium.',
                  'Preview only: payment is not enabled; the price is not reserved and Premium is not activated.',
                  'Alleen voorbeeld: online betalen is niet ingeschakeld; de prijs wordt niet gereserveerd en Premium wordt niet geactiveerd.'),
                  style: Theme.of(context).textTheme.bodySmall),
              TextButton.icon(
                onPressed: () => Navigator.pushNamed(context, AppRoutes.premiumGiftRedeem),
                icon: const Icon(Icons.card_giftcard_outlined),
                label: Text(pickLocaleText(lang, 'تفعيل كود هدية', 'Redeem a Premium gift', 'Cadeaucode inwisselen')),
              ),
            ])),
            const SizedBox(height: AppSpacing.lg),
            GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text(pickLocaleText(lang, 'سجل الطلبات', 'Order history', 'Bestelgeschiedenis'),
                    style: Theme.of(context).textTheme.titleLarge)),
                IconButton(onPressed: _loading ? null : _loadOrders,
                    tooltip: pickLocaleText(lang, 'تحديث', 'Refresh', 'Vernieuwen'),
                    icon: const Icon(Icons.refresh_rounded)),
              ]),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_historyError != null)
                Text(_historyError!, style: TextStyle(color: Theme.of(context).colorScheme.error))
              else if (_history?.orders.isEmpty ?? true)
                Text(pickLocaleText(lang, 'لا توجد طلبات حتى الآن.', 'No orders yet.', 'Nog geen bestellingen.'))
              else ..._history!.orders.map((order) => Column(children: [
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(order.reference, textDirection: ui.TextDirection.ltr),
                  subtitle: Text(_status(order.status) + ' · ' +
                      MaterialLocalizations.of(context).formatMediumDate(order.createdAtUtc.toLocal()) +
                      '\n' + pickLocaleText(lang, 'الخصم: ', 'Discount: ', 'Korting: ') + _usd(order.discountUsd)),
                  trailing: Text(_usd(order.totalUsd),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                if (order.status == 'Pending')
                  Align(alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: _cancelling ? null : () => _cancel(order),
                      child: Text(pickLocaleText(lang, 'إلغاء الطلب', 'Cancel draft', 'Concept annuleren')),
                    )),
              ])),
              MathWorldPagination(page:_page,pageCount:pages,arabic:ar,disabled:_loading||_history==null,onChanged:(p){setState(()=>_page=p);_loadOrders();}),

            ])),
          ],
        ),
      ),
    );
  }
}
