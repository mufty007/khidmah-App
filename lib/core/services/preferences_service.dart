import 'package:shared_preferences/shared_preferences.dart';

/// Flags stored on this phone. Takes an already loaded [SharedPreferences] so
/// the router can read them synchronously when it picks the first screen.
class PreferencesService {
  PreferencesService(this._prefs);

  static const _welcomeCompleteKey = 'app_welcome_onboarding_complete';
  static const _introCompleteKey = 'volunteer_intro_complete';

  final SharedPreferences _prefs;

  bool get isWelcomeOnboardingComplete =>
      _prefs.getBool(_welcomeCompleteKey) ?? false;

  Future<void> setWelcomeOnboardingComplete() =>
      _prefs.setBool(_welcomeCompleteKey, true);

  bool get isVolunteerIntroComplete =>
      _prefs.getBool(_introCompleteKey) ?? false;

  Future<void> setVolunteerIntroComplete() =>
      _prefs.setBool(_introCompleteKey, true);
}
