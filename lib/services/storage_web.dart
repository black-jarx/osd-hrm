import 'package:shared_preferences/shared_preferences.dart';

const String _kWebDataKey = 'sfm_v2';

Future<String?> readJsonString() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kWebDataKey);
  } catch (_) {
    return null;
  }
}

Future<bool> writeJsonString(String raw) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return await prefs.setString(_kWebDataKey, raw);
  } catch (_) {
    return false;
  }
}
