import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferencesService extends ChangeNotifier {
  AppPreferencesService._();

  static final AppPreferencesService instance =
      AppPreferencesService._();

  SharedPreferences? _prefs;

  bool _darkMode = true;
  bool _hapticFeedback = true;
  bool _compactMode = false;

  bool get darkMode => _darkMode;
  bool get hapticFeedback => _hapticFeedback;
  bool get compactMode => _compactMode;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();

    _darkMode = _prefs!.getBool('darkMode') ?? true;
    _hapticFeedback =
        _prefs!.getBool('hapticFeedback') ?? true;
    _compactMode =
        _prefs!.getBool('compactMode') ?? false;

    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
    await _prefs?.setBool('darkMode', value);
    notifyListeners();
  }

  Future<void> setHapticFeedback(bool value) async {
    _hapticFeedback = value;
    await _prefs?.setBool('hapticFeedback', value);
    notifyListeners();
  }

  Future<void> setCompactMode(bool value) async {
    _compactMode = value;
    await _prefs?.setBool('compactMode', value);
    notifyListeners();
  }

  Future<void> resetToDefaults() async {
    _darkMode = true;
    _hapticFeedback = true;
    _compactMode = false;

    await _prefs?.setBool('darkMode', true);
    await _prefs?.setBool('hapticFeedback', true);
    await _prefs?.setBool('compactMode', false);

    notifyListeners();
  }

  Future<void> clearPreferences() async {
    await _prefs?.remove('darkMode');
    await _prefs?.remove('hapticFeedback');
    await _prefs?.remove('compactMode');

    _darkMode = true;
    _hapticFeedback = true;
    _compactMode = false;

    notifyListeners();
  }
}