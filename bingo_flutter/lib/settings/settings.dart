import 'package:shared_preferences/shared_preferences.dart';

class Settings {
  Settings(this._prefs);

  static const String _secondsKey = 'timer_seconds';
  static const String _languageKey = 'language_code';

  final SharedPreferences _prefs;

  static Future<Settings> load() async {
    return Settings(await SharedPreferences.getInstance());
  }

  int get seconds => (_prefs.getInt(_secondsKey) ?? 0).clamp(0, 60);

  Future<void> setSeconds(int value) async {
    await _prefs.setInt(_secondsKey, value.clamp(0, 60));
  }

  String get languageCode => _prefs.getString(_languageKey) ?? 'id';

  Future<void> setLanguageCode(String code) async {
    await _prefs.setString(_languageKey, code);
  }
}
