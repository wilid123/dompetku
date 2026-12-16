import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppState extends ChangeNotifier {
  AppState._();
  static final AppState instance = AppState._();

  int dataVersion = 0;
  ThemeMode themeMode = ThemeMode.light;
  String userName = 'Wildan';
  int? lastPaymentMethodId;
  int currentTab = 0;

  static const _kTheme = 'theme_mode';
  static const _kName = 'user_name';
  static const _kLastPm = 'last_pm_id';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final idx = prefs.getInt(_kTheme);
    themeMode = idx == null ? ThemeMode.light : ThemeMode.values[idx];
    userName = prefs.getString(_kName) ?? 'Wildan';
    lastPaymentMethodId = prefs.getInt(_kLastPm);
  }

  void dataChanged() {
    dataVersion++;
    notifyListeners();
  }

  void setTab(int index) {
    if (currentTab == index) return;
    currentTab = index;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kTheme, mode.index);
  }

  Future<void> setUserName(String name) async {
    userName = name.trim().isEmpty ? 'Wildan' : name.trim();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kName, userName);
  }

  Future<void> setLastPaymentMethod(int? id) async {
    if (id == null) return;
    lastPaymentMethodId = id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLastPm, id);
  }
}
