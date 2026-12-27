import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

Future<File> _dataFile() async {
  final docs = await getApplicationDocumentsDirectory();
  final sep = Platform.pathSeparator;
  final appDir = Directory('${docs.path}${sep}HRApp');
  if (!await appDir.exists()) {
    await appDir.create(recursive: true);
  }
  return File('${appDir.path}${sep}hr_app_data.json');
}

Future<String?> readJsonString() async {
  try {
    final file = await _dataFile();
    if (!await file.exists()) return null;
    return await file.readAsString(encoding: utf8);
  } catch (_) {
    return null;
  }
}

Future<bool> writeJsonString(String raw) async {
  try {
    final file = await _dataFile();
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(raw, encoding: utf8, flush: true);
    if (await file.exists()) {
      await file.delete();
    }
    await tmp.rename(file.path);
    return true;
  } catch (_) {
    try {
      final file = await _dataFile();
      await file.writeAsString(raw, encoding: utf8, flush: true);
      return true;
    } catch (_) {
      return false;
    }
  }
}
