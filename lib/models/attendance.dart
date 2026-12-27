import '../core/constants.dart';
import '../core/formatters.dart';
import 'employee.dart';

/// سجل حضور يومي لموظف
class AttRecord {
  final String st;
  final num amt;
  final String note;

  const AttRecord({
    this.st = '',
    this.amt = 0,
    this.note = '',
  });

  bool get isEmpty => st.isEmpty && note.isEmpty;

  factory AttRecord.fromJson(Map<String, dynamic> json) {
    return AttRecord(
      st: (json['st'] ?? '').toString(),
      amt: num.tryParse('${json['amt'] ?? 0}') ?? 0,
      note: (json['note'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'st': st,
        'amt': amt,
        'note': note,
      };
}

/// سجل اضافي الشهر السابق لدورة معينة
class BonusRecord {
  final num amt;
  final String note;

  const BonusRecord({
    this.amt = 0,
    this.note = '',
  });

  bool get isEmpty => amt <= 0 && note.trim().isEmpty;

  factory BonusRecord.fromJson(Map<String, dynamic> json) {
    return BonusRecord(
      amt: num.tryParse('${json['amt'] ?? 0}') ?? 0,
      note: (json['note'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'amt': amt,
        'note': note,
      };
}

/// دورة الحضور (من 29 الشهر السابق إلى 28 الشهر الحالي)
class AttPeriod {
  /// السنة
  final int y;

  /// الشهر (0-indexed مطابق لـ JavaScript: 0=كانون الثاني .. 11=كانون الأول)
  final int m;

  const AttPeriod({required this.y, required this.m});

  /// الدورة الحالية بناءً على تاريخ اليوم
  factory AttPeriod.current() {
    final t = DateTime.now();
    var y = t.year;
    var m = t.month - 1; // 0-indexed
    if (t.day > 28) {
      m++;
      if (m > 11) {
        m = 0;
        y++;
      }
    }
    return AttPeriod(y: y, m: m);
  }

  AttPeriod shift(int delta) {
    var nm = m + delta;
    var ny = y;
    while (nm > 11) {
      nm -= 12;
      ny++;
    }
    while (nm < 0) {
      nm += 12;
      ny--;
    }
    return AttPeriod(y: ny, m: nm);
  }

  /// مفتاح التخزين في JSON (مثال: 2026-12)
  String get key => '$y-${p2(m + 1)}';

  /// جميع أيام الدورة بصيغة yyyy-MM-dd
  /// مطابق لمنطق JS: new Date(p.y, p.m - 1, 29) .. new Date(p.y, p.m, 28)
  List<String> get days {
    final start = DateTime(y, m, 29); // في Dart الشهر 1-indexed لذا m == JS (m-1)
    final end = DateTime(y, m + 1, 28);
    final out = <String>[];
    for (var d = start; !d.isAfter(end); d = DateTime(d.year, d.month, d.day + 1)) {
      out.add(dIso(d));
    }
    return out;
  }

  String get name => '${kMonthsAr[m]} $y';

  String get range {
    final start = DateTime(y, m, 29);
    final end = DateTime(y, m + 1, 28);
    String fmt(DateTime d) => '${p2(d.day)}/${p2(d.month)}/${d.year}';
    return 'من ${fmt(start)} إلى ${fmt(end)}';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is AttPeriod && other.y == y && other.m == m);

  @override
  int get hashCode => Object.hash(y, m);
}

/// إحصائيات حضور واستقطاعات موظف لدورة معينة
class AttStat {
  final Map<String, int> counts;
  final num ded;
  final num zmanDed;
  final int pres;
  final num bonus;
  final num ss;
  final num net;

  const AttStat({
    required this.counts,
    required this.ded,
    required this.zmanDed,
    required this.pres,
    required this.bonus,
    required this.ss,
    required this.net,
  });

  int countOf(String status) => counts[status] ?? 0;
}

/// خلية يوم داخل كشف الرواتب (53 عموداً)
class PayrollDayCell {
  final String d;
  final String ch;
  final String st;
  final String bgHex;
  final String fgHex;

  const PayrollDayCell({
    required this.d,
    required this.ch,
    required this.st,
    required this.bgHex,
    required this.fgHex,
  });
}

/// صف كامل لموظف داخل كشف الرواتب (53 عموداً)
class EmpPayRow {
  final Employee emp;
  final AttStat stat;
  final List<PayrollDayCell> cells;
  final int abs;
  final int pres;
  final int zman;
  final int late;
  final int paidL;
  final int unpaidL;
  final num nom;
  final num allow;
  final num tot;
  final num daily;
  final num pen;
  final num ded;
  final num bonus;
  final num preSS;
  final num ss;
  final num net;
  final String note;

  const EmpPayRow({
    required this.emp,
    required this.stat,
    required this.cells,
    required this.abs,
    required this.pres,
    required this.zman,
    required this.late,
    required this.paidL,
    required this.unpaidL,
    required this.nom,
    required this.allow,
    required this.tot,
    required this.daily,
    required this.pen,
    required this.ded,
    required this.bonus,
    required this.preSS,
    required this.ss,
    required this.net,
    required this.note,
  });
}
