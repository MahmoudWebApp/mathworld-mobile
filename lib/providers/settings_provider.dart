import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/hive_service.dart';
import '../config/locale_policy.dart';

class AppSettings {
  final ThemeMode themeMode;
  final String languageCode;
  final bool celebrationSound;
  final bool celebrationHaptics;

  const AppSettings({
    required this.themeMode,
    required this.languageCode,
    this.celebrationSound = true,
    this.celebrationHaptics = false,
  });

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? languageCode,
    bool? celebrationSound,
    bool? celebrationHaptics,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      languageCode: languageCode ?? this.languageCode,
      celebrationSound: celebrationSound ?? this.celebrationSound,
      celebrationHaptics: celebrationHaptics ?? this.celebrationHaptics,
    );
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  return SettingsNotifier();
});

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier()
      : super(
          AppSettings(
            themeMode: _themeModeFromStorage(HiveService.getThemeMode()),
            languageCode: _languageFromStorage(HiveService.getLanguage()),
            celebrationSound: HiveService.getCelebrationSound(),
            celebrationHaptics: HiveService.getCelebrationHaptics(),
          ),
        );

  static String _languageFromStorage(String value) {
    return LocalePolicy.normalize(value);
  }

  static ThemeMode _themeModeFromStorage(String value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static String _themeModeToStorage(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await HiveService.saveThemeMode(_themeModeToStorage(mode));
  }

  Future<void> setCelebrationSound(bool enabled) async {
    state = state.copyWith(celebrationSound: enabled);
    await HiveService.saveCelebrationSound(enabled);
  }

  Future<void> setCelebrationHaptics(bool enabled) async {
    state = state.copyWith(celebrationHaptics: enabled);
    await HiveService.saveCelebrationHaptics(enabled);
  }

  Future<void> setLanguage(String code) async {
    final normalized = _languageFromStorage(code);
    await HiveService.saveLanguage(normalized);
    state = state.copyWith(languageCode: normalized);
  }
}
