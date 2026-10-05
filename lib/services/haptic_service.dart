import 'package:flutter/services.dart';

import 'app_preferences_service.dart';

class HapticService {
  HapticService._();

  static final HapticService instance = HapticService._();

  AppPreferencesService get preferences =>
      AppPreferencesService.instance;

  Future<void> selectionClick() async {
    if (!preferences.hapticFeedback) return;

    await HapticFeedback.selectionClick();
  }

  Future<void> lightImpact() async {
    if (!preferences.hapticFeedback) return;

    await HapticFeedback.lightImpact();
  }

  Future<void> mediumImpact() async {
    if (!preferences.hapticFeedback) return;

    await HapticFeedback.mediumImpact();
  }

  Future<void> heavyImpact() async {
    if (!preferences.hapticFeedback) return;

    await HapticFeedback.heavyImpact();
  }

  Future<void> vibrate() async {
    if (!preferences.hapticFeedback) return;

    await HapticFeedback.vibrate();
  }
}