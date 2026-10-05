import 'package:flutter/material.dart';

class ThemeProvider extends ChangeNotifier {
  final bool _isDark = true;

  bool get isDark => _isDark;

  ThemeMode get themeMode => ThemeMode.dark;

  Future<void> loadTheme() async {
    // Dark theme only
  }

  Future<void> updateTheme(bool value) async {
    notifyListeners();
  }
}