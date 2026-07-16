import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

// Provides the Hive settings box
final settingsBoxProvider = Provider<Box>((ref) {
  return Hive.box('settings');
});

class LanguageNotifier extends StateNotifier<String> {
  final Box _settingsBox;

  LanguageNotifier(this._settingsBox) 
      : super(_settingsBox.get('language_code', defaultValue: 'en'));

  // Update selected language in memory and persist in local database
  void changeLanguage(String langCode) {
    _settingsBox.put('language_code', langCode);
    state = langCode;
  }
}

// Global provider for language state
final languageProvider = StateNotifierProvider<LanguageNotifier, String>((ref) {
  final box = ref.watch(settingsBoxProvider);
  return LanguageNotifier(box);
});

// Helper provider to check if onboarding is complete
final onboardingCompletedProvider = StateProvider<bool>((ref) {
  final box = ref.watch(settingsBoxProvider);
  return box.get('onboarding_completed', defaultValue: false);
});
