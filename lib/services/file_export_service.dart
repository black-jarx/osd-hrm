import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import '../core/formatters.dart';
import 'file_export_io.dart'
    if (dart.library.html) 'file_export_web.dart';
import 'image_service.dart';

class FileExportService {
  /// حفظ/مشاركة ملف عبر النظام (مربع حوار الحفظ الأصلي على Windows 64-bit / مشاركة على الموبايل)
  static Future<void> saveAndShare({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final cleanName = safeFileName(fileName);
    await saveAndSharePlatform(
      fileName: cleanName,
      bytes: bytes,
      mimeType: mimeType,
    );
  }

  /// تصدير نص (JSON أو CSV)
  static Future<void> saveText({
    required String fileName,
    required String content,
    required String mimeType,
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(content));
    await saveAndShare(fileName: fileName, bytes: bytes, mimeType: mimeType);
  }

  /// قراءة ملف JSON للاستيراد (يدعم القراءة من المسار على سطح المكتب أو من الذاكرة)
  static Future<String?> pickJsonFile() async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: 'اختر ملف النسخة الاحتياطية (JSON)',
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final bytes = await readPickedPlatformFileBytes(result.files.first);
    if (bytes == null) return null;
    return utf8.decode(bytes);
  }

  /// ضغط عدة صور آلية داخل ملف ZIP واحد
  static Uint8List buildPhotosZip(List<String> dataUris) {
    final archive = Archive();
    var idx = 0;
    for (final uri in dataUris) {
      final bytes = ImageService.decodeDataUri(uri);
      if (bytes == null || bytes.isEmpty) continue;
      idx++;
      archive.addFile(ArchiveFile('photo_$idx.jpg', bytes.length, bytes));
    }
    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded ?? []);
  }
}
