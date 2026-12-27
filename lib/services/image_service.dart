import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'file_export_io.dart'
    if (dart.library.html) 'file_export_web.dart';

/// صورة مضغوطة جاهزة للتضمين في Word / Excel / PDF
class EncodedImage {
  final Uint8List bytes;
  final String base64Data;
  final int width;
  final int height;

  const EncodedImage({
    required this.bytes,
    required this.base64Data,
    required this.width,
    required this.height,
  });
}

class ImageService {
  static final ImagePicker _picker = ImagePicker();

  /// اختيار صورة واحدة من الجهاز (مع بديل file_picker لأنظمة سطح المكتب Windows)
  static Future<Uint8List?> pickSingle({
    ImageSource source = ImageSource.gallery,
    int maxWidth = 1100,
    int quality = 75,
  }) async {
    try {
      final file = await _picker.pickImage(source: source);
      if (file == null) return null;
      final raw = await file.readAsBytes();
      return shrinkToJpeg(raw, maxSide: maxWidth, quality: quality);
    } catch (_) {
      final res = await FilePicker.platform.pickFiles(
        dialogTitle: 'اختر صورة',
        type: FileType.image,
        withData: true,
      );
      if (res == null || res.files.isEmpty) return null;
      final raw = await readPickedPlatformFileBytes(res.files.first);
      if (raw == null) return null;
      return shrinkToJpeg(raw, maxSide: maxWidth, quality: quality);
    }
  }

  /// اختيار عدة صور من الجهاز (مع بديل file_picker لأنظمة سطح المكتب Windows)
  static Future<List<Uint8List>> pickMultiple({
    int maxSide = 1100,
    int quality = 75,
  }) async {
    try {
      final files = await _picker.pickMultiImage();
      final out = <Uint8List>[];
      for (final f in files) {
        final raw = await f.readAsBytes();
        out.add(shrinkToJpeg(raw, maxSide: maxSide, quality: quality));
      }
      return out;
    } catch (_) {
      final res = await FilePicker.platform.pickFiles(
        dialogTitle: 'اختر الصور',
        type: FileType.image,
        allowMultiple: true,
        withData: true,
      );
      if (res == null || res.files.isEmpty) return const [];
      final out = <Uint8List>[];
      for (final f in res.files) {
        final raw = await readPickedPlatformFileBytes(f);
        if (raw != null) {
          out.add(shrinkToJpeg(raw, maxSide: maxSide, quality: quality));
        }
      }
      return out;
    }
  }

  /// تصغير وضغط الصورة إلى JPEG مطابق لدالة shrink() في نسخة الويب
  static Uint8List shrinkToJpeg(
    Uint8List input, {
    int maxSide = 1100,
    int quality = 75,
  }) {
    try {
      final decoded = img.decodeImage(input);
      if (decoded == null) return input;
      img.Image resized = decoded;
      final longest =
          decoded.width > decoded.height ? decoded.width : decoded.height;
      if (longest > maxSide) {
        if (decoded.width >= decoded.height) {
          resized = img.copyResize(decoded, width: maxSide);
        } else {
          resized = img.copyResize(decoded, height: maxSide);
        }
      }
      return Uint8List.fromList(img.encodeJpg(resized, quality: quality));
    } catch (_) {
      return input;
    }
  }

  /// تحويل بايتات الصورة إلى Data URI مطابق لـ FileReader.readAsDataURL
  static String toDataUri(Uint8List bytes, {String mime = 'image/jpeg'}) {
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  /// استخراج بايتات الصورة من Data URI
  static Uint8List? decodeDataUri(String? dataUri) {
    if (dataUri == null || dataUri.isEmpty) return null;
    try {
      final commaIdx = dataUri.indexOf(',');
      final b64 = commaIdx >= 0 ? dataUri.substring(commaIdx + 1) : dataUri;
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }

  /// تحضير صورة مضغوطة لتصدير Word / Excel
  static EncodedImage? prepareForExport(String? dataUri, {int maxSide = 1400}) {
    final raw = decodeDataUri(dataUri);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = img.decodeImage(raw);
      if (decoded == null) return null;
      img.Image outImg = decoded;
      final longest =
          decoded.width > decoded.height ? decoded.width : decoded.height;
      if (longest > maxSide) {
        if (decoded.width >= decoded.height) {
          outImg = img.copyResize(decoded, width: maxSide);
        } else {
          outImg = img.copyResize(decoded, height: maxSide);
        }
      }
      final jpg = Uint8List.fromList(img.encodeJpg(outImg, quality: 85));
      return EncodedImage(
        bytes: jpg,
        base64Data: base64Encode(jpg),
        width: outImg.width,
        height: outImg.height,
      );
    } catch (_) {
      return null;
    }
  }
}
