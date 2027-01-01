import 'dart:async';

import 'package:flutter/material.dart';
import '../../config/design_tokens.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../config/constants.dart';
import '../../utils/locale_text.dart';

/// Server-demanded security verification for the native student app.
///
/// The challenge page is served by the API origin itself, so no frontend
/// hosting or SSO protection can stand between the WebView and the widget.
/// The dialog is shown ONLY when the backend answers CAPTCHA_REQUIRED or
/// CAPTCHA_INVALID: ordinary sign-in never opens it.
///
/// Security contract:
/// - Only the public challenge action and UI language enter the WebView;
///   no passwords, emails, session tokens or caller-controlled URLs.
/// - Main-frame navigation is restricted to the challenge origin; only
///   Cloudflare's challenge frames may load inside it.
/// - The returned token is length- and charset-checked before use.
const authCaptchaEnabled = bool.fromEnvironment('MATHWORLD_CAPTCHA_ENABLED');

/// Prevents duplicated challenge dialogs when taps race the submit handler.
bool _challengeDialogOpen = false;

/// Turnstile tokens are opaque; a strict charset keeps obvious garbage from
/// reaching the API while allowing the real token alphabet.
final RegExp _tokenPattern = RegExp(r'^[A-Za-z0-9\._\-]{20,2048}$');

/// The exact string the backend-hosted challenge page posts through the
/// MathWorldCaptcha channel when the widget token expired unused (v002).
/// It deliberately contains ':' so it can never pass the token charset check
/// and be submitted as if it were a real token.
const expiredCaptchaSignal = 'mw:expired';

/// Public so the token contract is testable without opening a WebView.
bool isValidCaptchaToken(String token) =>
    token.isNotEmpty && token.length <= 2048 && _tokenPattern.hasMatch(token);

/// Shows the challenge once and returns the verified token, or null when the
/// student cancels or the challenge cannot complete. Expired widgets reload
/// automatically (bounded); cancelled or exhausted challenges return null and
/// the caller surfaces the server message without another credential try.
Future<String?> requestAuthCaptcha(BuildContext context, String action, bool ar) {
  if (action != 'login' && action != 'register') return Future.value(null);
  if (_challengeDialogOpen) return Future.value(null);
  _challengeDialogOpen = true;
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _AuthCaptchaScreen(action: action, ar: ar),
  ).whenComplete(() => _challengeDialogOpen = false);
}

class _AuthCaptchaScreen extends StatefulWidget {
  const _AuthCaptchaScreen({required this.action, required this.ar});
  final String action;
  final bool ar;
  @override
  State<_AuthCaptchaScreen> createState() => _AuthCaptchaScreenState();
}

class _AuthCaptchaScreenState extends State<_AuthCaptchaScreen> {
  static const _loadDeadline = Duration(seconds: 40);
  static const _maxAutoLoads = 3;

  late final WebViewController _controller;
  late final Uri _url;
  bool _returned = false;
  bool _failed = false;
  bool _loading = true;
  int _loadAttempts = 0;
  Timer? _loadDeadlineTimer;

  void _startDeadline() {
    _loadDeadlineTimer?.cancel();
    _loadDeadlineTimer = Timer(_loadDeadline, () {
      if (mounted && !_returned && _loading) {
        setState(() { _failed = true; _loading = false; });
      }
    });
  }

  void _retry() {
    if (_returned || _loadAttempts >= _maxAutoLoads) return;
    _loadAttempts++;
    setState(() { _failed = false; _loading = true; });
    _startDeadline();
    // A fresh load regenerates the challenge; stale widget state is discarded.
    _controller.loadRequest(_url);
  }

  bool get _canRetry => _loadAttempts < _maxAutoLoads;

  /// v002: the challenge page posts expiredCaptchaSignal when the widget
  /// token expired unused. Reload the challenge automatically (bounded by
  /// the same load budget as manual retries) instead of letting a dead token
  /// be submitted to the API.
  void _handleExpiredSignal() {
    if (_returned || !mounted) return;
    if (_loadAttempts >= _maxAutoLoads) {
      setState(() { _failed = true; _loading = false; });
      return;
    }
    setState(() {
      _failed = false;
      _loading = true;
    });
    _loadAttempts++;
    _startDeadline();
    _controller.loadRequest(_url);
  }

  void _cancel() {
    if (_returned) return;
    _returned = true;
    _loadDeadlineTimer?.cancel();
    Navigator.of(context).pop();
  }

  /// Same-origin main frames only. The previous build compared the FULL URL
  /// string, which blocked harmless query normalization AND the Vercel SSO
  /// redirect, leaving a blank modal until the deadline fired.
  bool _isTrustedMainFrame(Uri uri) {
    final origin = ApiConstants.captchaChallengeUrl(widget.action, widget.ar ? 'ar' : 'en');
    final trusted = Uri(scheme: origin.scheme, host: origin.host, port: origin.hasPort ? origin.port : null, path: '/');
    return uri.scheme == trusted.scheme &&
        uri.host == trusted.host &&
        uri.port == trusted.port &&
        uri.userInfo.isEmpty;
  }

  bool _isTrustedSubFrame(String rawUrl) {
    if (rawUrl == 'about:blank' || rawUrl == 'about:srcdoc') return true;
    final uri = Uri.tryParse(rawUrl);
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host == 'challenges.cloudflare.com' &&
        uri.userInfo.isEmpty &&
        (uri.port == 443 || !uri.hasPort);
  }

  void _deliverToken(String token) {
    if (_returned || !mounted) return;
    if (!isValidCaptchaToken(token)) return;
    _returned = true;
    _loadDeadlineTimer?.cancel();
    Navigator.of(context).pop(token);
  }

  @override
  void dispose() {
    _loadDeadlineTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _url = ApiConstants.captchaChallengeUrl(widget.action, widget.ar ? 'ar' : 'en');
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (request) {
          if (request.isMainFrame) {
            // The first navigation IS the challenge URL; later same-origin
            // navigations (query normalization, refresh) stay trusted while
            // any cross-origin redirect is refused immediately.
            return _isTrustedMainFrame(Uri.tryParse(request.url) ?? Uri())
                ? NavigationDecision.navigate
                : NavigationDecision.prevent;
          }
          // Turnstile uses blank/srcdoc subframes during verification.
          // Never allow these or third-party domains as the top-level page.
          return _isTrustedSubFrame(request.url)
              ? NavigationDecision.navigate
              : NavigationDecision.prevent;
        },
        onPageFinished: (url) {
          if (!mounted || _returned) return;
          final uri = Uri.tryParse(url) ?? Uri();
          if (!_isTrustedMainFrame(uri)) return;
          _loadDeadlineTimer?.cancel();
          if (_loading) setState(() => _loading = false);
        },
        onWebResourceError: (error) {
          if (mounted && !_returned && error.isForMainFrame == true) {
            _loadDeadlineTimer?.cancel();
            setState(() { _failed = true; _loading = false; });
          }
        },
      ))
      ..addJavaScriptChannel('MathWorldCaptcha', onMessageReceived: (message) async {
        if (_returned || !mounted) return;
        final messageText = message.message;
        if (messageText.isEmpty || messageText.length > 2048) return;
        // v002: the expiry signal arrives before token validation — it is a
        // page control message, not a token, and must never be submitted.
        if (messageText == expiredCaptchaSignal) {
          _handleExpiredSignal();
          return;
        }
        final current = await _controller.currentUrl();
        if (!mounted || _returned) return;
        final uri = Uri.tryParse(current ?? '') ?? Uri();
        if (!_isTrustedMainFrame(uri)) return;
        _deliverToken(messageText);
      })
      ..loadRequest(_url);
    _loadAttempts = 1;
    _startDeadline();
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440, maxHeight: 480),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(Icons.verified_user_outlined,
                color: Theme.of(context).colorScheme.primary,
                semanticLabel: pickLocaleText(Localizations.maybeLocaleOf(context)?.languageCode ?? (widget.ar ? 'ar' : 'en'), 'التحقق الأمني', 'Security verification', 'Beveiligingsverificatie'),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(
                pickLocaleText(Localizations.maybeLocaleOf(context)?.languageCode ?? (widget.ar ? 'ar' : 'en'), 'التحقق الأمني', 'Security verification', 'Beveiligingsverificatie'),
                style: Theme.of(context).textTheme.titleMedium,
              )),
              IconButton(
                onPressed: _cancel,
                tooltip: pickLocaleText(Localizations.maybeLocaleOf(context)?.languageCode ?? (widget.ar ? 'ar' : 'en'), 'إلغاء', 'Cancel', 'Annuleren'),
                icon: const Icon(Icons.close_rounded),
              ),
            ]),
            if (_loading) const LinearProgressIndicator(minHeight: 2),
            Flexible(
              child: SizedBox(
                height: 320,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    WebViewWidget(controller: _controller),
                    if (_failed || _loading)
                      ColoredBox(
                        color: Theme.of(context).colorScheme.surface,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_loading)
                                  const CircularProgressIndicator(
                                    color: AppColors.brandPurple,
                                  ),
                                const SizedBox(height: 12),
                                Text(
                                  _failed
                                    ? pickLocaleText(Localizations.maybeLocaleOf(context)?.languageCode ?? (widget.ar ? 'ar' : 'en'), 'تعذّر تحميل التحقق الأمني', 'Could not load verification', 'Kan verificatie niet laden')
                                    : pickLocaleText(Localizations.maybeLocaleOf(context)?.languageCode ?? (widget.ar ? 'ar' : 'en'), 'جارٍ تجهيز التحقق…', 'Preparing verification…', 'Verificatie voorbereiden…'),
                                  textAlign: TextAlign.center,
                                ),
                                if (_failed && _canRetry)
                                  TextButton(
                                    onPressed: _retry,
                                    child: Text(pickLocaleText(Localizations.maybeLocaleOf(context)?.languageCode ?? (widget.ar ? 'ar' : 'en'), 'إعادة المحاولة', 'Retry', 'Opnieuw proberen')),
                                  ),
                                if (_failed && !_canRetry)
                                  Text(
                                    pickLocaleText(Localizations.maybeLocaleOf(context)?.languageCode ?? (widget.ar ? 'ar' : 'en'),
                                      'أغلق النافذة وأعد تسجيل الدخول لاحقاً.',
                                      'Close this dialog and try signing in again later.',
                                      'Sluit dit venster en probeer later opnieuw in te loggen.'),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: (_loading || !_canRetry) ? null : _retry,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(pickLocaleText(Localizations.maybeLocaleOf(context)?.languageCode ?? (widget.ar ? 'ar' : 'en'), 'إعادة تحميل التحقق', 'Reload verification', 'Verificatie opnieuw laden')),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
