/// Small trilingual helpers (ar / en / nl) for inline UI text, API DTO fallback,
/// and locale tags without disturbing math formulas or existing AR/EN behavior.
String pickLocaleText(
  String languageCode,
  String ar,
  String en,
  String nl,
) {
  if (languageCode == 'ar') return ar;
  if (languageCode == 'nl') return nl;
  return en;
}

/// Picks the best localized API value:
/// - nl: nl -> en fallback -> ar
/// - en: en -> ar
/// - ar: ar -> en
String pickLocalizedField(
  String languageCode, {
  String? ar,
  String? en,
  String? nl,
}) {
  final nlText = nl?.trim() ?? '';
  final enText = en?.trim() ?? '';
  final arText = ar?.trim() ?? '';

  if (languageCode == 'nl') {
    if (nlText.isNotEmpty) return nlText;
    if (enText.isNotEmpty) return enText;
    return arText;
  }
  if (languageCode == 'en') {
    if (enText.isNotEmpty) return enText;
    return arText;
  }
  if (arText.isNotEmpty) return arText;
  return enText;
}

String intlLocaleFor(String languageCode) {
  if (languageCode == 'nl') return 'nl_NL';
  if (languageCode == 'en') return 'en_US';
  return 'ar_SA';
}
