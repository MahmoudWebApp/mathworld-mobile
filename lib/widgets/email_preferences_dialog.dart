import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/api_envelope.dart';
import '../providers/auth_provider.dart';
import '../providers/repositories_provider.dart';
import '../utils/locale_text.dart';

class EmailPreferencesDialog extends ConsumerStatefulWidget {
  const EmailPreferencesDialog({super.key, required this.userId});
  final int userId;
  @override
  ConsumerState<EmailPreferencesDialog> createState() => _EmailPreferencesDialogState();
}

class _EmailPreferencesDialogState extends ConsumerState<EmailPreferencesDialog> {
  static const _route = '/users/email-preferences';
  static const _keys = ['EmailLearningUpdates', 'EmailSubscriptionUpdates', 'EmailImportantAnnouncements'];
  Map<String, dynamic>? _value;
  bool _busy = true, _failed = false, _saved = false, _queued = false;
  String? _verificationError;
  bool get _sameUser => ref.read(authProvider).user?.id == widget.userId;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    if (!mounted || !_sameUser) return;
    setState(() { _busy = true; _failed = false; _saved = false; _queued = false; _verificationError = null; });
    try {
      final response = await ref.read(apiClientProvider).get(_route);
      if (!mounted || !_sameUser) return;
      final data = ApiEnvelope.map(response.data);
      if (data['EmailVerified'] is! bool || data['OptionalDeliveryEnabled'] is! bool ||
          _keys.any((key) => data[key] is! bool) || !['ar','en'].contains(data['Locale'])) {
        throw const FormatException('Invalid preference response');
      }
      setState(() { _value = data; _busy = false; });
    } catch (_) {
      if (mounted) setState(() { _busy = false; _failed = true; });
    }
  }

  Future<void> _save() async {
    if (_busy || !_sameUser || _value == null) return;
    setState(() { _busy = true; _failed = false; _saved = false; });
    try {
      final response = await ref.read(apiClientProvider).put(_route, data: {
        for (final key in _keys) key: _value![key],
        'Locale': _value!['Locale'],
      });
      if (!mounted || !_sameUser) return;
      final data = ApiEnvelope.map(response.data);
      if (data['EmailVerified'] is! bool || data['OptionalDeliveryEnabled'] is! bool ||
          _keys.any((key) => data[key] is! bool) || !['ar','en'].contains(data['Locale'])) {
        throw const FormatException('Invalid preference response');
      }
      setState(() { _value = data; _busy = false; _saved = true; });
    } catch (_) {
      if (mounted) setState(() { _busy = false; _failed = true; });
    }
  }

  Future<void> _requestVerification(String lang) async {
    if (_busy || !_sameUser || _value?['EmailVerified'] == true ||
        _value?['VerificationAvailable'] != true) return;
    setState(() { _busy = true; _queued = false; _failed = false; _saved = false; _verificationError = null; });
    try {
      final response = await ref.read(apiClientProvider).post('/auth/email-verification/request',
          data: {'Language': lang == 'nl' ? 'nl' : (lang == 'ar' ? 'ar' : 'en')});
      if (!mounted || !_sameUser) return;
      final data = ApiEnvelope.map(response.data);
      if (data['AlreadyVerified'] == true) {
        await _load();
      } else if (data['Queued'] == true) {
        setState(() { _queued = true; _busy = false; });
      } else {
        throw const FormatException('Invalid verification response');
      }
    } catch (_) {
      if (mounted && _sameUser) {
        setState(() { _busy = false; _verificationError = pickLocaleText(lang,
            'تعذّر طلب رسالة التأكيد. انتظر قليلاً قبل إعادة المحاولة.',
            'Could not request verification. Wait before retrying.',
            'Kan verificatie niet aanvragen. Wacht even en probeer opnieuw.'); });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    final current = ref.watch(authProvider.select((state) => state.user?.id));
    final value = current == widget.userId ? _value : null;
    final labels = lang == 'ar'
        ? ['الشهادات والإنجازات التعليمية','تحديثات الاشتراك','الإشعارات المهمة']
        : lang == 'nl'
            ? ['Certificaten en leerprestaties','Abonnementsupdates','Belangrijke meldingen']
            : ['Certificates and learning achievements','Subscription updates','Important notices'];
    return AlertDialog(
      title: Text(pickLocaleText(lang, 'تفضيلات البريد الإلكتروني', 'Email preferences', 'E-mailvoorkeuren')),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(pickLocaleText(lang,
            'تظل إشعارات المنصة ورسائل الأمان مستقلة عن هذه الخيارات.',
            'In-app notifications and security messages are independent of these preferences.',
            'In-app meldingen en beveiligingsberichten staan los van deze voorkeuren.')),
        if (_busy) const LinearProgressIndicator(),
        if (value != null) ...[
          Text(value['EmailVerified'] == true
              ? pickLocaleText(lang, 'بريد الحساب مؤكّد.', 'Account email verified.', 'E-mailadres geverifieerd.')
              : pickLocaleText(lang, 'يلزم تأكيد بريد الحساب أولاً.', 'Verify your account email first.', 'Bevestig eerst je e-mailadres.')),
          if (value['EmailVerified'] != true && value['VerificationAvailable'] == true)
            OutlinedButton(
              onPressed: _busy ? null : () => _requestVerification(lang),
              child: Text(pickLocaleText(lang, 'إرسال رابط التأكيد', 'Send verification link', 'Verificatielink verzenden')),
            ),
          if (value['EmailVerified'] != true && value['VerificationAvailable'] != true)
            Text(pickLocaleText(lang, 'إرسال رابط التأكيد غير متاح حالياً.', 'Email verification is currently unavailable.', 'E-mailverificatie is momenteel niet beschikbaar.')),
          if (value['OptionalDeliveryEnabled'] != true) Text(pickLocaleText(lang, 'الإرسال الاختياري غير مفعّل حالياً.', 'Optional delivery is currently disabled.', 'Optionele e-mails zijn momenteel uitgeschakeld.')),
          for (var i = 0; i < _keys.length; i++)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(labels[i]),
              value: value[_keys[i]] == true,
              onChanged: _busy || (value['EmailVerified'] != true && value[_keys[i]] != true) ? null :
                  (checked) => setState(() { value[_keys[i]] = checked == true; _saved = false; }),
            ),
          Text(pickLocaleText(lang, 'لغة الرسائل', 'Email language', 'E-mailtaal')),
          DropdownButton<String>(
            value: value['Locale'] as String,
            items: const [DropdownMenuItem(value:'ar',child:Text('العربية')),DropdownMenuItem(value:'en',child:Text('English'))],
            onChanged: _busy ? null : (locale) => setState(() { value['Locale'] = locale; _saved = false; }),
          ),
        ],
        if (_failed) Text(pickLocaleText(lang, 'تعذّر تحميل أو حفظ التفضيلات.', 'Could not load or save preferences.', 'Kan voorkeuren niet laden of opslaan.'),style:TextStyle(color:Theme.of(context).colorScheme.error)),
        if (_saved) Text(pickLocaleText(lang, 'تم حفظ التفضيلات.', 'Preferences saved.', 'Voorkeuren opgeslagen.')),
        if (_queued) Text(pickLocaleText(lang,
            'أضيفت رسالة التأكيد إلى الطابور. افتح الرابط عند وصوله، ثم حدّث التفضيلات.',
            'Verification email queued. Open its link when received, then refresh preferences.',
            'Verificatie-e-mail in de wachtrij geplaatst. Open de link na ontvangst en vernieuw de voorkeuren.')),
        if (_verificationError != null)
          Text(_verificationError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child:Text(pickLocaleText(lang,'إغلاق','Close','Sluiten'))),
        if (!_busy && current == widget.userId)
          TextButton(onPressed:_load,child:Text(value == null ? pickLocaleText(lang,'إعادة المحاولة','Retry','Opnieuw proberen') : pickLocaleText(lang,'تحديث','Refresh','Vernieuwen'))),
        if (value != null)
          FilledButton(onPressed:_busy?null:_save,child:Text(pickLocaleText(lang,'حفظ','Save','Opslaan'))),
      ],
    );
  }
}
