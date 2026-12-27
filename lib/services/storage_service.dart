import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme.dart';
import '../models/app_data.dart';
import 'storage_io.dart' if (dart.library.html) 'storage_web.dart' as platform_store;

class StorageService {
  static const String _kLastBackup = 'sfm_lastbackup';
  static const String _kTheme = 'sfm_theme';
  static const String _kNav = 'sfm_nav';
  static const String _kDensity = 'sfm_density';
  static const String _kWidth = 'sfm_width';
  static const String _kFont = 'sfm_font';
  static const String _kSharp = 'sfm_sharp';
  static const String _kStriped = 'sfm_striped';
  static const String _kShadow = 'sfm_shadow';
  static const String _kAccent = 'sfm_accent';
  static const String _kSbc = 'sfm_sbc';

  Future<AppData?> loadData() async {
    final raw = await platform_store.readJsonString();
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return AppData.fromJson(decoded);
    }
    if (decoded is Map) {
      return AppData.fromJson(Map<String, dynamic>.from(decoded));
    }
    return null;
  }

  Future<bool> saveData(AppData data) async {
    final raw = jsonEncode(data.toJson());
    return platform_store.writeJsonString(raw);
  }

  Future<int> loadLastBackup() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kLastBackup) ?? 0;
  }

  Future<void> saveLastBackup(int timestampMs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLastBackup, timestampMs);
  }

  Future<UiPrefs> loadUiPrefs({required bool systemDark}) async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString(_kTheme);
    final nav = prefs.getString(_kNav) ?? 'match';
    final sbc = prefs.getBool(_kSbc) ?? (nav == 'slim');
    return UiPrefs(
      theme: UiPrefs.normalizeTheme(savedTheme ?? (systemDark ? 'dark' : 'light')),
      nav: nav,
      density: prefs.getString(_kDensity) ?? 'comfortable',
      width: prefs.getString(_kWidth) ?? 'wide',
      font: prefs.getString(_kFont) ?? 'cairo',
      sharp: prefs.getBool(_kSharp) ?? false,
      striped: prefs.getBool(_kStriped) ?? true,
      shadow: prefs.getBool(_kShadow) ?? true,
      accentHex: prefs.getString(_kAccent) ?? '',
      sidebarCollapsed: sbc,
    );
  }

  Future<void> saveUiPrefs(UiPrefs ui) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTheme, ui.theme);
    await prefs.setString(_kNav, ui.nav);
    await prefs.setString(_kDensity, ui.density);
    await prefs.setString(_kWidth, ui.width);
    await prefs.setString(_kFont, ui.font);
    await prefs.setBool(_kSharp, ui.sharp);
    await prefs.setBool(_kStriped, ui.striped);
    await prefs.setBool(_kShadow, ui.shadow);
    if (ui.accentHex.isEmpty) {
      await prefs.remove(_kAccent);
    } else {
      await prefs.setString(_kAccent, ui.accentHex);
    }
    await prefs.setBool(_kSbc, ui.sidebarCollapsed);
  }

  Future<void> resetUiPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in [
      _kTheme,
      _kNav,
      _kDensity,
      _kWidth,
      _kFont,
      _kSharp,
      _kStriped,
      _kShadow,
      _kAccent,
      _kSbc,
    ]) {
      await prefs.remove(k);
    }
  }
}
