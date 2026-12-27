import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

Future<void> saveAndSharePlatform({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
}) async {
  try {
    final xFile = XFile.fromData(
      bytes,
      name: fileName,
      mimeType: mimeType,
    );
    await Share.shareXFiles([xFile], text: fileName);
  } catch (_) {
    await FilePicker.platform.saveFile(
      fileName: fileName,
      bytes: bytes,
    );
  }
}

Future<Uint8List?> readPickedPlatformFileBytes(PlatformFile f) async => f.bytes;
