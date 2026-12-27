import 'dart:math';
import 'package:intl/intl.dart';
import 'constants.dart';

final NumberFormat _numFmt = NumberFormat('#,##0', 'en_US');
final Random _rng = Random();

/// تنسيق المبالغ بالدينار العراقي
String money(num? n) => '${_numFmt.format((n ?? 0).round())} د.ع';

String moneyPlain(num? n) => _numFmt.format((n ?? 0).round());

/// رقم مكوّن من خانتين
String p2(int n) => n.toString().padLeft(2, '0');

/// تحويل DateTime إلى yyyy-MM-dd
String dIso(DateTime d) => '${d.year}-${p2(d.month)}-${p2(d.day)}';

/// تاريخ اليوم yyyy-MM-dd
String todayIso() => dIso(DateTime.now());

/// تحويل yyyy-MM-dd إلى DateTime
DateTime dObj(String s) {
  final parts = s.split('-');
  if (parts.length == 3) {
    return DateTime(
      int.tryParse(parts[0]) ?? 2000,
      int.tryParse(parts[1]) ?? 1,
      int.tryParse(parts[2]) ?? 1,
    );
  }
  return DateTime.tryParse(s) ?? DateTime.now();
}

/// تحويل yyyy-MM-dd إلى dd-MMM (مثال: 29-Nov)
String dMon(String s) {
  final parts = s.split('-');
  if (parts.length != 3) return s;
  final m = int.tryParse(parts[1]) ?? 1;
  final d = int.tryParse(parts[2]) ?? 1;
  final mi = (m - 1).clamp(0, 11);
  return '${p2(d)}-${kMonthsEnShort[mi]}';
}

/// تحويل yyyy-MM-dd إلى d/M
String dLab(String s) {
  final parts = s.split('-');
  if (parts.length != 3) return s;
  return '${int.tryParse(parts[2]) ?? 0}/${int.tryParse(parts[1]) ?? 0}';
}

/// اسم اليوم بالعربية من DateTime (Dart weekday: 1=Mon..7=Sun)
String weekdayAr(DateTime d) => kWeekdaysAr[d.weekday % 7];

String weekdayShort(DateTime d) => kWeekdaysShort[d.weekday % 7];

/// عدد الأيام المتبقية حتى تاريخ معيّن
int? daysUntil(String? d) {
  if (d == null || d.trim().isEmpty) return null;
  final target = DateTime.tryParse(d.trim());
  if (target == null) return null;
  final now = DateTime.now();
  final diffMs = target.millisecondsSinceEpoch - now.millisecondsSinceEpoch;
  return (diffMs / 86400000.0).ceil();
}

/// حالة السنوية النصية
String regState(String? d) {
  final n = daysUntil(d);
  if (n == null) return '';
  if (n < 0) return 'منتهية';
  if (n <= 60) return 'قريبة الانتهاء';
  return 'سارية';
}

/// توليد معرّف فريد مطابق لمنطق الويب
String uid() {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final buf = StringBuffer();
  for (var i = 0; i < 8; i++) {
    buf.write(chars[_rng.nextInt(chars.length)]);
  }
  buf.write(DateTime.now().millisecondsSinceEpoch.toRadixString(36));
  return buf.toString();
}

/// تحويل رقم العمود (1-indexed) إلى حرف Excel (A..Z, AA..)
String colName(int n) {
  var s = '';
  var v = n;
  while (v > 0) {
    final m = (v - 1) % 26;
    s = String.fromCharCode(65 + m) + s;
    v = (v - 1) ~/ 26;
  }
  return s;
}

/// تحويل index (0-indexed) إلى حرف Excel
String colL(int index) => colName(index + 1);

/// تهريب محارف XML
String xmlEsc(dynamic s) {
  return (s ?? '')
      .toString()
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
}

/// تهريب محارف CSV
String csvEsc(dynamic v) {
  final s = (v ?? '').toString().replaceAll('"', '""');
  return '"$s"';
}

/// تنظيف اسم الملف من المحارف غير المسموح بها
String safeFileName(String s) {
  return s.replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ').trim();
}

/// الأحرف الأولى من الاسم للـ Avatar
String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (parts.isEmpty) return '؟';
  return parts.take(2).map((w) => w.substring(0, 1)).join();
}

/// التحقق من أن التاريخ بصيغة yyyy-MM-dd
bool isIsoDate(String? s) {
  if (s == null) return false;
  return RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s.trim());
}
