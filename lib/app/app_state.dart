import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show Uint8List, kIsWeb;
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppState extends ChangeNotifier {
  AppState._();
  static final AppState instance = AppState._();

  int dataVersion = 0;
  ThemeMode themeMode = ThemeMode.light;
  String userName = 'Wildan';
  String? avatarPath;
  int? lastPaymentMethodId;
  int currentTab = 0;

  static const _kTheme = 'theme_mode';
  static const _kName = 'user_name';
  static const _kAvatar = 'user_avatar';
  static const _kLastPm = 'last_pm_id';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final idx = prefs.getInt(_kTheme);
    themeMode = idx == null ? ThemeMode.light : ThemeMode.values[idx];
    userName = prefs.getString(_kName) ?? 'Wildan';
    avatarPath = prefs.getString(_kAvatar);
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

  Future<void> setAvatar(Uint8List png) async {
    final String saved;
    if (kIsWeb) {
      saved = 'data:image/png;base64,${base64Encode(png)}';
    } else {
      final base = await getApplicationDocumentsDirectory();
      saved = p.join(
          base.path, 'avatar_${DateTime.now().millisecondsSinceEpoch}.png');
      await File(saved).writeAsBytes(png);
    }
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_kAvatar, saved)) {
      throw StateError('Foto profil tidak dapat disimpan.');
    }
    final previous = avatarPath;
    avatarPath = saved;
    notifyListeners();
    if (previous != saved) await _deleteAvatarFile(previous);
  }

  Future<void> _deleteAvatarFile(String? path) async {
    if (kIsWeb || path == null || path.startsWith('data:')) return;
    try {
      await File(path).delete();
    } on FileSystemException {
      // Foto lama mungkin sudah tidak ada.
    }
  }

  Future<void> clearAvatar() async {
    await _deleteAvatarFile(avatarPath);
    avatarPath = null;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAvatar);
  }

  Future<void> setLastPaymentMethod(int? id) async {
    if (id == null) return;
    lastPaymentMethodId = id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLastPm, id);
  }
}
