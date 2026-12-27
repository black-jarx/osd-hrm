import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

Future<void> saveAndSharePlatform({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
}) async {
  final isDesktop = Platform.isWindows || Platform.isLinux || Platform.isMacOS;
  if (isDesktop) {
    final ext = fileName.contains('.') ? fileName.split('.').last : '';
    final path = await FilePicker.platform.saveFile(
      dialogTitle: 'حفظ الملف',
      fileName: fileName,
      type: ext.isNotEmpty ? FileType.custom : FileType.any,
      allowedExtensions: ext.isNotEmpty ? [ext] : null,
      bytes: bytes,
    );
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      await file.writeAsBytes(bytes, flush: true);
    }
    return;
  }

  try {
    final xFile = XFile.fromData(
      bytes,
      name: fileName,
      mimeType: mimeType,
    );
    await Share.shareXFiles([xFile], text: fileName);
  } catch (_) {
    final path = await FilePicker.platform.saveFile(
      fileName: fileName,
      bytes: bytes,
    );
    if (path != null && path.isNotEmpty) {
      await File(path).writeAsBytes(bytes, flush: true);
    }
  }
}

Future<Uint8List?> readPickedPlatformFileBytes(PlatformFile f) async {
  if (f.bytes != null) return f.bytes;
  if (f.path != null && f.path!.isNotEmpty) {
    final file = File(f.path!);
    if (await file.exists()) {
      return file.readAsBytes();
    }
  }
  return null;
}
