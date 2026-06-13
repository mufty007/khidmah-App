import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  static const _welcomeCompleteKey = 'app_welcome_onboarding_complete';
  static const _introCompleteKey = 'volunteer_intro_complete';

  Future<bool> isWelcomeOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_welcomeCompleteKey) ?? false;
  }

  Future<void> setWelcomeOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_welcomeCompleteKey, true);
  }

  Future<bool> isVolunteerIntroComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_introCompleteKey) ?? false;
  }

  Future<void> setVolunteerIntroComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_introCompleteKey, true);
  }
}
