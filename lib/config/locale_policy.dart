import 'constants.dart';

/// Dutch is an explicit QA-only locale and never targets the production API.
class LocalePolicy {
  const LocalePolicy._();

  static bool allowsDutch({
    required bool qaBuild,
    required bool dutchFlag,
    required String apiUrl,
  }) {
    if (!qaBuild || !dutchFlag) return false;
    final uri = Uri.tryParse(apiUrl.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        const ['localhost', '127.0.0.1', '10.0.2.2'].contains(uri.host) &&
        (uri.path == '/api' || uri.path == '/api/') &&
        uri.userInfo.isEmpty &&
        !uri.hasQuery &&
        !uri.hasFragment;
  }

  static bool get dutchEnabled => allowsDutch(
    qaBuild: const bool.fromEnvironment('MATHWORLD_QA_BUILD'),
    dutchFlag: const bool.fromEnvironment('MATHWORLD_DUTCH_QA_ENABLED'),
    apiUrl: ApiConstants.baseUrl,
  );

  static String normalize(Object? value, {bool? allowDutch}) {
    if (value == 'en') return 'en';
    if (value == 'nl' && (allowDutch ?? dutchEnabled)) return 'nl';
    return 'ar';
  }
}
