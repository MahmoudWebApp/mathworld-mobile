import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';

/// Central API endpoint and environment configuration.
class ApiConstants {
  const ApiConstants._();

  static String get baseUrl {
    final configured = _readEnvironmentValue('API_BASE_URL')?.trim();
    final value = configured == null || configured.isEmpty
        ? 'https://mathwordbackend.onrender.com/api'
        : configured;
    return value.replaceFirst(RegExp(r'/$'), '');
  }

  /// Root origin of the API (scheme://host[:port]) with any /api suffix removed.
  static Uri get apiOrigin {
    final base = Uri.parse(baseUrl);
    return Uri(
      scheme: base.scheme,
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: '/',
    );
  }

  /// The security challenge page served by the API origin itself. Hosting it
  /// on the backend removes any dependency on frontend hosting: Vercel
  /// deployment protection redirected the previous frontend-hosted page to a
  /// Vercel SSO login, which the app correctly refused to follow. Only the
  /// public action and UI language are passed; no credentials ever enter
  /// this WebView.
  static Uri captchaChallengeUrl(String action, String language) {
    final configured = _readEnvironmentValue('CAPTCHA_CHALLENGE_URL')?.trim();
    if (configured != null && configured.isNotEmpty) {
      return Uri.parse(configured).replace(queryParameters: {
        'action': action,
        'lang': language,
      });
    }
    return apiOrigin.resolve('/captcha-challenge').replace(queryParameters: {
      'action': action,
      'lang': language,
    });
  }

  /// Selects the backend search engine used by the unified search endpoint.
  /// Supported values are `meilisearch` and `postgresql`.
  /// PostgreSQL is the safe default until MeiliSearch is explicitly enabled.
  static String get searchEngine {
    final configured =
        _readEnvironmentValue('SEARCH_ENGINE')?.trim().toLowerCase();
    return configured == 'meilisearch' ? 'meilisearch' : 'postgresql';
  }

  static const String login = '/auth/login';
  static const String changePassword = '/auth/change-password';
  static const String platformBrand = '/platform/brand';
  static const String register = '/auth/register';
  static const String socialGoogle = '/auth/social/google';
  static const String socialLinkGoogle = '/auth/social/link/google';
  static const String stages = '/stages';
  static const String categories = '/categories';
  static const String problemsSearch = '/problems/search';
  static const String problemDetail = '/problems';
  static const String submitAnswer = '/problems/submit';
  static const String userProfile = '/users/profile';
  static const String userLearningStage = '/users/learning-stage';
  static const String userJourney = '/users/journey';
  static const String userDailyChallenge = '/users/daily-challenge';
  static const String userDailyQuota = '/users/daily-quota';
  static const String userLeaderboard = '/users/leaderboard';
  static const String notifications = '/notifications';
  static const String userDashboard = '/users/dashboard';
  static const String userFavorites = '/users/favorites';
  static const String userSolved = '/users/solved';
  static const String toggleFavorite = '/users/favorite/toggle';
  static const String favoriteCheck = '/users/favorite/check';
  static const String errorNotebook = '/users/error-notebook';
  static const String stats = '/stats';

  static String? _readEnvironmentValue(String key) {
    try {
      return dotenv.env[key];
    } catch (_) {
      return null;
    }
  }
}

/// Build-time feature flags for optional native social sign-in.
/// No provider credentials are baked into the default release APK.
class SocialAuthConfig {
  const SocialAuthConfig._();

  static const bool enabled = bool.fromEnvironment(
    'MATHWORLD_SOCIAL_LOGIN_ENABLED',
    defaultValue: false,
  );

  static const String googleServerClientId = String.fromEnvironment(
    'MATHWORLD_GOOGLE_SERVER_CLIENT_ID',
  );

  static const String googleIosClientId = String.fromEnvironment(
    'MATHWORLD_GOOGLE_IOS_CLIENT_ID',
  );

  // iOS also requires its reversed client ID registered as a native URL
  // scheme in Info.plist. Never show a broken sign-in button without it.
  static const bool googleIosUrlSchemeConfigured = bool.fromEnvironment(
    'MATHWORLD_GOOGLE_IOS_URL_SCHEME_CONFIGURED',
    defaultValue: false,
  );

  /// Guard against placeholder IDs, unsupported platforms, and iOS builds
  /// without a configured native OAuth application. OAuth client IDs are not
  /// secrets; backend validation still checks the actual ID token audience.
  static bool isValidGoogleClientId(String value) => RegExp(
    r'^\d+-[a-z0-9_-]+\.apps\.googleusercontent\.com$',
    caseSensitive: false,
  ).hasMatch(value.trim());

  static bool get googleAvailable {
    if (!enabled || kIsWeb || !isValidGoogleClientId(googleServerClientId)) {
      return false;
    }
    if (defaultTargetPlatform == TargetPlatform.android) return true;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return googleIosUrlSchemeConfigured &&
          isValidGoogleClientId(googleIosClientId);
    }
    return false;
  }
}

/// Application-wide configuration values.
class AppConstants {
  const AppConstants._();

  static const String appName = 'MathSuper';
  static const String officialWebsite = 'https://math-world-frontend.vercel.app';
  static Uri passwordRecoveryUrl(String language) =>
      Uri.parse('$officialWebsite/${language == 'en' || language == 'nl' ? 'en' : 'ar'}/forgot-password');
  static const String appVersion = '1.3.0';
  static const String defaultLanguage = 'ar';
  static const String tokenKey = 'auth_token';
  static const int pageSize = 5;
  static const Duration contentCacheDuration = Duration(days: 7);
}

/// Hive box names used by the application.
class HiveBoxes {
  const HiveBoxes._();

  static const String authBox = 'auth_box';
  static const String cacheBox = 'cache_box';
  static const String settingsBox = 'settings_box';
}

/// Cache keys used by repositories.
class CacheKeys {
  const CacheKeys._();

  static const String stages = 'stages';
  static const String categories = 'categories';
}
