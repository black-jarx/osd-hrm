import 'app_config.dart';
import 'attendance.dart';
import 'employee.dart';
import 'vehicle.dart';

/// الحاوية الكاملة لبيانات التطبيق — متوافقة 1:1 مع صيغة JSON في نسخة الويب
class AppData {
  Map<String, Employee> emp;
  Map<String, Vehicle> veh;
  Map<String, String> img; // id -> data URI (data:image/jpeg;base64,...)
  Map<String, Map<String, AttRecord>> att; // yyyy-MM-dd -> empId -> AttRecord
  Map<String, Map<String, BonusRecord>> bonus; // yyyy-MM -> empId -> BonusRecord
  AppConfig cfg;
  int at;
  int seedPdfV1;
  int seedVehV1;

  AppData({
    Map<String, Employee>? emp,
    Map<String, Vehicle>? veh,
    Map<String, String>? img,
    Map<String, Map<String, AttRecord>>? att,
    Map<String, Map<String, BonusRecord>>? bonus,
    this.cfg = const AppConfig(),
    this.at = 0,
    this.seedPdfV1 = 0,
    this.seedVehV1 = 0,
  })  : emp = emp ?? {},
        veh = veh ?? {},
        img = img ?? {},
        att = att ?? {},
        bonus = bonus ?? {};

  factory AppData.blank() => AppData();

  factory AppData.fromJson(Map<String, dynamic> json) {
    final empMap = <String, Employee>{};
    if (json['emp'] is Map) {
      (json['emp'] as Map).forEach((k, v) {
        if (v is Map) {
          empMap[k.toString()] =
              Employee.fromJson(k.toString(), Map<String, dynamic>.from(v));
        }
      });
    }

    final vehMap = <String, Vehicle>{};
    if (json['veh'] is Map) {
      (json['veh'] as Map).forEach((k, v) {
        if (v is Map) {
          vehMap[k.toString()] =
              Vehicle.fromJson(k.toString(), Map<String, dynamic>.from(v));
        }
      });
    }

    final imgMap = <String, String>{};
    if (json['img'] is Map) {
      (json['img'] as Map).forEach((k, v) {
        if (v != null && v.toString().isNotEmpty) {
          imgMap[k.toString()] = v.toString();
        }
      });
    }

    final attMap = <String, Map<String, AttRecord>>{};
    if (json['att'] is Map) {
      (json['att'] as Map).forEach((day, dayVal) {
        if (dayVal is Map) {
          final inner = <String, AttRecord>{};
          dayVal.forEach((empId, recVal) {
            if (recVal is Map) {
              inner[empId.toString()] =
                  AttRecord.fromJson(Map<String, dynamic>.from(recVal));
            }
          });
          if (inner.isNotEmpty) attMap[day.toString()] = inner;
        }
      });
    }

    final bonusMap = <String, Map<String, BonusRecord>>{};
    if (json['bonus'] is Map) {
      (json['bonus'] as Map).forEach((pk, pkVal) {
        if (pkVal is Map) {
          final inner = <String, BonusRecord>{};
          pkVal.forEach((empId, recVal) {
            if (recVal is Map) {
              inner[empId.toString()] =
                  BonusRecord.fromJson(Map<String, dynamic>.from(recVal));
            }
          });
          if (inner.isNotEmpty) bonusMap[pk.toString()] = inner;
        }
      });
    }

    final cfgMap = json['cfg'] is Map
        ? Map<String, dynamic>.from(json['cfg'] as Map)
        : null;

    return AppData(
      emp: empMap,
      veh: vehMap,
      img: imgMap,
      att: attMap,
      bonus: bonusMap,
      cfg: AppConfig.fromJson(cfgMap),
      at: (json['at'] is num) ? (json['at'] as num).toInt() : 0,
      seedPdfV1: (json['seed_pdf_v1'] is num) ? (json['seed_pdf_v1'] as num).toInt() : 0,
      seedVehV1: (json['seed_veh_v1'] is num) ? (json['seed_veh_v1'] as num).toInt() : 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'emp': emp.map((k, v) => MapEntry(k, v.toJson())),
        'veh': veh.map((k, v) => MapEntry(k, v.toJson())),
        'img': img,
        'att': att.map((d, m) => MapEntry(d, m.map((id, r) => MapEntry(id, r.toJson())))),
        'bonus': bonus.map((pk, m) => MapEntry(pk, m.map((id, r) => MapEntry(id, r.toJson())))),
        'cfg': cfg.toJson(),
        'at': at,
        if (seedPdfV1 > 0) 'seed_pdf_v1': seedPdfV1,
        if (seedVehV1 > 0) 'seed_veh_v1': seedVehV1,
      };
}
