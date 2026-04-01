import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_copy.dart';

class AppSettingsController extends ValueNotifier<Locale?> {
  AppSettingsController() : super(null);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('locale_code');
    if (code != null && code.isNotEmpty) {
      AppCopy.setLanguageCode(code);
      value = Locale(code);
    }
  }

  Future<void> setLocale(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('locale_code', code);
    AppCopy.setLanguageCode(code);
    value = Locale(code);
  }
}
