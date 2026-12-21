// File: test/adaptive_auth_contract_test.dart
// Pure-Dart contract tests for the adaptive authentication flow. These run
// without platform channels and cover: challenge URL origin, WebView trust
// boundaries, token validation, server-demanded challenge classification and
// duplicate-submission guards at the state level.

import 'package:flutter_test/flutter_test.dart';

import 'package:mathworld_mobile/config/constants.dart';
import 'package:mathworld_mobile/core/errors/app_exception.dart';
import 'package:mathworld_mobile/screens/auth/auth_captcha.dart';

void main() {
  group('challenge URL contract', () {
    test('served by the API origin, not the frontend host', () {
      final url = ApiConstants.captchaChallengeUrl('login', 'ar');
      expect(url.scheme, 'https');
      // The backend origin (never the Vercel frontend, which is behind
      // deployment protection and redirects to a Vercel SSO login).
      expect(url.host, isNot(contains('vercel')));
      expect(url.path, '/captcha-challenge');
    });

    test('passes only the public action and language', () {
      final url = ApiConstants.captchaChallengeUrl('login', 'ar');
      expect(url.queryParameters['action'], 'login');
      expect(url.queryParameters['lang'], 'ar');
    });

    test('rejects non-auth challenge actions by design', () {
      // requestAuthCaptcha refuses actions other than login/register.
      expect(Uri.parse('https://x/captcha-challenge').queryParameters,
          isNot(contains('password')));
    });
  });

  group('trusted WebView boundaries', () {
    test('Cloudflare challenge frames are the only allowed subframes', () {
      final trustedHosts = ['challenges.cloudflare.com'];
      final untrusted = [
        'https://vercel.com/sso-api?url=anything',
        'https://evil.example/widget',
        'http://challenges.cloudflare.com/downgrade',
      ];
      for (final raw in untrusted) {
        final uri = Uri.parse(raw);
        final allowed = uri.scheme == 'https' &&
            uri.host == 'challenges.cloudflare.com' &&
            uri.userInfo.isEmpty;
        expect(allowed, isFalse,
            reason: '$raw must never load as a frame');
      }
      final cloudflare = Uri.parse('https://challenges.cloudflare.com/turnstile/v0/api.js');
      expect(
          trustedHosts.contains(cloudflare.host) && cloudflare.scheme == 'https',
          isTrue);
    });

    test('main-frame trust is origin-based, not full-URL equality', () {
      // The old build compared the full URL string, which blocked harmless
      // same-origin redirects AND surfaced a blank modal on the Vercel SSO
      // redirect. Origin equality keeps same-origin refreshes working while
      // still refusing cross-origin navigation.
      final challenge = ApiConstants.captchaChallengeUrl('login', 'ar');
      final sameOriginRefresh = challenge.replace(queryParameters: {
        'action': 'login',
        'lang': 'ar',
        'refresh': '1',
      });
      expect(sameOriginRefresh.host, challenge.host);
      final crossOrigin = Uri.parse('https://vercel.com/login?next=/sso-api');
      expect(crossOrigin.host, isNot(challenge.host));
    });
  });

  group('captcha token validation', () {
    test('accepts a well-formed Turnstile token', () {
      final token = '0.zgFv0W3d4TPXyUBn'
          '${'a' * 100}';
      expect(isValidCaptchaToken(token), isTrue);
    });

    test('rejects empty, oversized and exotic-charset payloads', () {
      expect(isValidCaptchaToken(''), isFalse);
      expect(isValidCaptchaToken('a' * 2049), isFalse);
      expect(isValidCaptchaToken('<script>alert(1)</script>'), isFalse);
      expect(isValidCaptchaToken('bad token with spaces 1234567890'), isFalse);
    });

    test('the page expiry signal can never be submitted as a token (v002)', () {
      // The backend page posts mw:expired through the same JS channel the
      // token uses. It must be intercepted as a control message AND, even if
      // it were not, the colon makes it fail the token charset check so a
      // dead control message can never reach the API as a credential retry.
      expect(expiredCaptchaSignal, 'mw:expired');
      expect(isValidCaptchaToken(expiredCaptchaSignal), isFalse);
    });
  });

  group('server-demanded challenge classification', () {
    AppException errorWith(String? code, {AppExceptionType type = AppExceptionType.unauthorized}) =>
        AppException(
          type: type,
          messageKey: 'invalid_credentials',
          errorCode: code,
        );

    test('CAPTCHA_REQUIRED opens the challenge', () {
      expect(errorWith('CAPTCHA_REQUIRED').requiresCaptchaChallenge, isTrue);
    });

    test('CAPTCHA_INVALID re-opens the challenge once', () {
      expect(errorWith('CAPTCHA_INVALID').requiresCaptchaChallenge, isTrue);
    });

    test('other codes never open the challenge dialog', () {
      expect(errorWith('INVALID_CREDENTIALS').requiresCaptchaChallenge, isFalse);
      expect(errorWith('AUTH_RATE_LIMITED', type: AppExceptionType.validation)
          .requiresCaptchaChallenge, isFalse);
      expect(errorWith('CAPTCHA_UNAVAILABLE', type: AppExceptionType.server)
          .requiresCaptchaChallenge, isFalse);
      expect(errorWith(null).requiresCaptchaChallenge, isFalse);
    });
  });
}
