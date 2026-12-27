import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../core/seed_data.dart';
import '../core/theme.dart';
import '../models/app_config.dart';
import '../models/app_data.dart';
import '../models/attendance.dart';
import '../models/employee.dart';
import '../models/vehicle.dart';
import 'image_service.dart';
import 'storage_service.dart';
import 'xlsx_builder.dart';

class AppController extends ChangeNotifier {
  final StorageService _storage = StorageService();
  AppData data = AppData.blank();
  UiPrefs ui = const UiPrefs();

  bool loading = true;
  bool persistFailed = false;
  int lastBackupMs = 0;
  Timer? _persistTimer;

  // Navigation & filter state
  String tab = 'home'; // home, emp, veh, att, ded, exp, set
  String vehSubTab = 'veh'; // veh, gen, doc
  String searchQuery = '';
  String filterPill = '';
  bool selectMode = false;
  final Set<String> selectedIds = {};
  String docVehicleId = '';

  // Sorting state
  String empSortKey = 'ord';
  int empSortDir = 1;
  String vehSortKey = 'ord';
  int vehSortDir = 1;

  // Attendance view state
  String attView = 'day'; // day, grid, sum
  String attQuery = '';
  String attStatusFilter = '';
  String attCcFilter = '';
  String attDeptFilter = '';
  String attDay = todayIso();
  AttPeriod attPeriod = AttPeriod.current();

  // Deductions search
  String dedQuery = '';

  // Export hub state
  String exKind = 'emp'; // emp, veh
  String exQuery = '';
  AttPeriod exPeriod = AttPeriod.current();
  String exTpl = 'payroll';
  final Set<String> exSelEmp = {};
  final Set<String> exSelVeh = {};
  bool _exInited = false;
  final Map<String, bool> exSecEmp = {
    'basic': true,
    'salary': true,
    'bonus': true,
    'att': true,
    'ss': true,
    'notes': true,
    'photos': false,
  };
  final Map<String, bool> exSecVeh = {
    'vbasic': true,
    'vreg': true,
    'vnotes': true,
    'vphotos': false,
  };

  AppPalette get palette => AppPalette.fromPrefs(ui);
  AppConfig get cfg => data.cfg;

  List<Employee> get employees {
    final list = data.emp.values.toList();
    list.sort((a, b) {
      final c = a.ord.compareTo(b.ord);
      return c != 0 ? c : a.name.compareTo(b.name);
    });
    return list;
  }

  List<Vehicle> get vehicles {
    final list = data.veh.values.toList();
    list.sort((a, b) {
      final c = a.ord.compareTo(b.ord);
      return c != 0 ? c : a.plate.compareTo(b.plate);
    });
    return list;
  }

  List<Vehicle> vehByKind(String kind) =>
      vehicles.where((v) => v.isGen == (kind == 'gen')).toList();

  String imgUri(String id) => data.img[id] ?? '';

  Uint8List? imgBytes(String id) => ImageService.decodeDataUri(imgUri(id));

  /// حالة النسخ الاحتياطي والحفظ
  String get syncStatusText {
    final hasData = data.emp.isNotEmpty || data.veh.isNotEmpty;
    final stale = hasData &&
        (DateTime.now().millisecondsSinceEpoch - lastBackupMs > 14 * 86400000);
    if (persistFailed) return 'تعذّر الحفظ التلقائي — صدّر نسخة الآن';
    if (stale) {
      return lastBackupMs > 0
          ? 'مرّ وقت على آخر نسخة احتياطية'
          : 'خذ نسخة احتياطية من بياناتك';
    }
    return '✓ محفوظ على جهازك';
  }

  bool get syncNeedsAttention {
    final hasData = data.emp.isNotEmpty || data.veh.isNotEmpty;
    final stale = hasData &&
        (DateTime.now().millisecondsSinceEpoch - lastBackupMs > 14 * 86400000);
    return persistFailed || stale;
  }

  Future<void> init({required bool systemDark}) async {
    ui = await _storage.loadUiPrefs(systemDark: systemDark);
    lastBackupMs = await _storage.loadLastBackup();
    try {
      final loaded = await _storage.loadData();
      if (loaded != null) {
        data = loaded;
      }
    } catch (_) {
      persistFailed = true;
    }

    var shouldSave = false;
    if (data.seedPdfV1 == 0) {
      _seedEmployees();
      shouldSave = true;
    }
    if (!persistFailed && data.seedVehV1 == 0) {
      _seedVehicles();
      shouldSave = true;
    }
    if (shouldSave) {
      await _storage.saveData(data);
    }

    ensureAttDayInPeriod();
    if (vehicles.isNotEmpty && docVehicleId.isEmpty) {
      docVehicleId = vehicles.first.id;
    }
    loading = false;
    notifyListeners();
  }

  void _seedEmployees() {
    final existingFp = data.emp.values
        .map((e) => e.fp.trim().toUpperCase())
        .where((s) => s.isNotEmpty)
        .toSet();
    final existingNames = data.emp.values
        .map((e) => e.name.trim())
        .where((s) => s.isNotEmpty)
        .toSet();
    final baseCt = DateTime.now().millisecondsSinceEpoch;
    for (final raw in kSeedEmp) {
      final fp = (raw['fp'] ?? '').toString().trim();
      final fpKey = fp.toUpperCase();
      final name = (raw['name'] ?? '').toString().trim();
      if ((fpKey.isNotEmpty && existingFp.contains(fpKey)) ||
          existingNames.contains(name)) {
        continue;
      }
      final ord = (raw['ord'] as num).toInt();
      final id = 'emp_${p2(ord)}_${fpKey.toLowerCase()}';
      data.emp[id] = Employee(
        id: id,
        ord: ord,
        name: name,
        fp: fp,
        phone: '',
        cc: (raw['cc'] ?? 'مشترك').toString(),
        dept: (raw['dept'] ?? 'الادارة').toString(),
        spec: (raw['spec'] ?? '').toString(),
        start: (raw['start'] ?? '').toString(),
        shift: (raw['shift'] ?? 'صباحي').toString(),
        nom: (raw['nom'] as num?) ?? 0,
        allow: (raw['allow'] as num?) ?? 0,
        allowDate: (raw['allowDate'] ?? '').toString(),
        ss: false,
        notes: '',
        photo: '',
        photos: const [],
        ct: baseCt + ord,
      );
    }
    data.seedPdfV1 = 1;
    data.at = DateTime.now().millisecondsSinceEpoch;
  }

  void _seedVehicles() {
    final hasChassis = data.veh.values
        .map((v) => v.chassis.trim().toUpperCase())
        .where((s) => s.isNotEmpty)
        .toSet();
    final baseCt = DateTime.now().millisecondsSinceEpoch;
    for (final raw in kSeedVeh) {
      final chassis = (raw['chassis'] ?? '').toString().trim();
      if (hasChassis.contains(chassis.toUpperCase())) continue;
      final ord = (raw['ord'] as num).toInt();
      final id = 'hd_$ord';
      data.veh[id] = Vehicle.fromJson(id, {
        ...raw,
        'photos': <String>[],
        'ct': baseCt + ord,
      });
    }
    data.seedVehV1 = 1;
    data.at = DateTime.now().millisecondsSinceEpoch;
  }

  void _changed() {
    data.at = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 250), () async {
      final ok = await _storage.saveData(data);
      persistFailed = !ok;
      notifyListeners();
    });
  }

  // ---- Navigation ----
  void goTab(String newTab) {
    tab = newTab;
    searchQuery = '';
    filterPill = '';
    selectMode = false;
    selectedIds.clear();
    if (newTab == 'exp') initExportSelection();
    notifyListeners();
  }

  void setVehSubTab(String k) {
    vehSubTab = k;
    searchQuery = '';
    filterPill = '';
    selectMode = false;
    selectedIds.clear();
    vehSortKey = 'ord';
    vehSortDir = 1;
    notifyListeners();
  }

  void setSearchQuery(String q) {
    searchQuery = q;
    notifyListeners();
  }

  void setFilterPill(String f) {
    filterPill = f;
    notifyListeners();
  }

  void setEmpSort(String keyDir) {
    final parts = keyDir.split(':');
    if (parts.length == 2) {
      empSortKey = parts[0];
      empSortDir = int.tryParse(parts[1]) ?? 1;
      notifyListeners();
    }
  }

  void toggleEmpSort(String key) {
    if (empSortKey == key) {
      empSortDir = -empSortDir;
    } else {
      empSortKey = key;
      empSortDir = 1;
    }
    notifyListeners();
  }

  void toggleVehSort(String key) {
    if (vehSortKey == key) {
      vehSortDir = -vehSortDir;
    } else {
      vehSortKey = key;
      vehSortDir = 1;
    }
    notifyListeners();
  }

  void toggleSelectMode() {
    selectMode = !selectMode;
    selectedIds.clear();
    notifyListeners();
  }

  void toggleSelected(String id) {
    if (selectedIds.contains(id)) {
      selectedIds.remove(id);
    } else {
      selectedIds.add(id);
    }
    notifyListeners();
  }

  void selectAllVisible(List<String> ids) {
    final allSelected = ids.isNotEmpty && ids.every(selectedIds.contains);
    if (allSelected) {
      selectedIds.removeAll(ids);
    } else {
      selectedIds.addAll(ids);
    }
    notifyListeners();
  }

  // ---- UI Preferences ----
  Future<void> updateUi(UiPrefs Function(UiPrefs cur) updater) async {
    ui = updater(ui);
    notifyListeners();
    await _storage.saveUiPrefs(ui);
  }

  Future<void> resetUi({required bool systemDark}) async {
    await _storage.resetUiPrefs();
    ui = UiPrefs(theme: systemDark ? 'dark' : 'light');
    notifyListeners();
  }

  void toggleSidebarCollapsed() {
    updateUi((cur) => cur.copyWith(sidebarCollapsed: !cur.sidebarCollapsed));
  }

  // ---- Image Assets ----
  String addImageBytes(Uint8List bytes) {
    final id = uid();
    data.img[id] = ImageService.toDataUri(bytes);
    _changed();
    return id;
  }

  void deleteImageAsset(String id) {
    if (id.isEmpty) return;
    if (data.img.remove(id) != null) {
      _changed();
    }
  }

  // ---- Filtered & Sorted Lists ----
  List<Employee> get filteredEmployees {
    final q = searchQuery.trim().toLowerCase();
    final curP = AttPeriod.current();
    var list = employees;
    if (filterPill.isNotEmpty) {
      list = list.where((e) => e.cc == filterPill).toList();
    }
    if (q.isNotEmpty) {
      list = list.where((e) {
        return [e.name, e.fp, e.phone, e.dept, e.spec]
            .any((v) => v.toLowerCase().contains(q));
      }).toList();
    }
    list = [...list];
    list.sort((a, b) {
      int cmp;
      switch (empSortKey) {
        case 'name':
          cmp = a.name.compareTo(b.name);
          break;
        case 'cc':
          cmp = a.cc.compareTo(b.cc);
          break;
        case 'shift':
          cmp = a.shift.compareTo(b.shift);
          break;
        case 'phone':
          cmp = a.phone.compareTo(b.phone);
          break;
        case 'sal':
          final sa = a.totalSalary + bAmt(curP, a.id);
          final sb = b.totalSalary + bAmt(curP, b.id);
          cmp = sa.compareTo(sb);
          break;
        case 'ord':
        default:
          cmp = a.ord.compareTo(b.ord);
          break;
      }
      if (cmp != 0) return cmp * empSortDir;
      return a.ord.compareTo(b.ord);
    });
    return list;
  }

  List<Vehicle> get filteredVehicles {
    final q = searchQuery.trim().toLowerCase();
    final isGen = vehSubTab == 'gen';
    final cols = isGen ? kGenColumns : kVehColumns;
    var list = vehByKind(vehSubTab);
    if (!isGen && filterPill.isNotEmpty) {
      list = list.where((v) => regState(v.regExp) == filterPill).toList();
    }
    if (q.isNotEmpty) {
      list = list.where((v) {
        return cols.any((c) => v.field(c[0]).toLowerCase().contains(q));
      }).toList();
    }
    list = [...list];
    list.sort((a, b) {
      int cmp;
      if (vehSortKey == 'ord') {
        cmp = a.ord.compareTo(b.ord);
      } else if (vehSortKey == 'regExp') {
        final av = a.regExp.isNotEmpty ? a.regExp : '9999';
        final bv = b.regExp.isNotEmpty ? b.regExp : '9999';
        cmp = av.compareTo(bv);
      } else {
        cmp = a.field(vehSortKey).compareTo(b.field(vehSortKey));
      }
      return cmp * vehSortDir;
    });
    return list;
  }

  List<String> vehSuggestions(String fieldKey) {
    final base = kVehDatalist[fieldKey] ?? const [];
    final set = <String>{...base};
    for (final v in vehicles) {
      final val = v.field(fieldKey).trim();
      if (val.isNotEmpty) set.add(val);
    }
    return set.toList();
  }

  // ---- Employee CRUD ----
  Employee saveEmployee(
    Employee emp, {
    bool isNew = false,
    num? bonusAmt,
    String? bonusNote,
    List<String> deleteAssets = const [],
  }) {
    String id = emp.id;
    int ord = emp.ord;
    int ct = emp.ct;
    if (isNew || id.isEmpty) {
      id = uid();
      final maxOrd = data.emp.values.fold<int>(
        -1,
        (mx, e) => e.ord > mx && e.ord < 999999 ? e.ord : mx,
      );
      ord = maxOrd + 1;
      ct = DateTime.now().millisecondsSinceEpoch;
    }
    final saved = emp.copyWith(id: id, ord: ord, ct: ct);
    data.emp[id] = saved;
    if (bonusAmt != null) {
      setBonus(AttPeriod.current(), id, bonusAmt, bonusNote ?? '');
    }
    for (final imgId in deleteAssets) {
      data.img.remove(imgId);
    }
    if (_exInited && isNew) {
      exSelEmp.add(id);
    }
    _changed();
    return saved;
  }

  void deleteEmployee(String id, {List<String> extraAssets = const []}) {
    final e = data.emp.remove(id);
    if (e != null) {
      for (final imgId in [...e.photos, e.photo, ...extraAssets]) {
        if (imgId.isNotEmpty) data.img.remove(imgId);
      }
    }
    // attPurge(id)
    final emptyDays = <String>[];
    data.att.forEach((d, dayMap) {
      dayMap.remove(id);
      if (dayMap.isEmpty) emptyDays.add(d);
    });
    for (final d in emptyDays) {
      data.att.remove(d);
    }
    final emptyPks = <String>[];
    data.bonus.forEach((pk, m) {
      m.remove(id);
      if (m.isEmpty) emptyPks.add(pk);
    });
    for (final pk in emptyPks) {
      data.bonus.remove(pk);
    }
    selectedIds.remove(id);
    exSelEmp.remove(id);
    _changed();
  }

  void toggleEmployeeSs(String id, bool on) {
    final e = data.emp[id];
    if (e == null) return;
    data.emp[id] = e.copyWith(ss: on);
    _changed();
  }

  // ---- Vehicle CRUD ----
  Vehicle saveVehicle(
    Vehicle v, {
    bool isNew = false,
    List<String> deleteAssets = const [],
  }) {
    final id = (isNew || v.id.isEmpty) ? uid() : v.id;
    final ct = isNew ? DateTime.now().millisecondsSinceEpoch : v.ct;
    final saved = v.copyWith(id: id, ct: ct);
    data.veh[id] = saved;
    for (final imgId in deleteAssets) {
      data.img.remove(imgId);
    }
    if (docVehicleId.isEmpty) docVehicleId = id;
    if (_exInited && isNew) {
      exSelVeh.add(id);
    }
    _changed();
    return saved;
  }

  void deleteVehicle(String id, {List<String> extraAssets = const []}) {
    final v = data.veh.remove(id);
    if (v != null) {
      for (final imgId in [...v.photos, v.regFront, v.regBack, ...extraAssets]) {
        if (imgId.isNotEmpty) data.img.remove(imgId);
      }
    }
    if (docVehicleId == id) {
      docVehicleId = vehicles.isNotEmpty ? vehicles.first.id : '';
    }
    selectedIds.remove(id);
    exSelVeh.remove(id);
    _changed();
  }

  void setVehicleImage(String vehId, String key, String imgId) {
    final v = data.veh[vehId];
    if (v == null) return;
    if (key == 'photos') {
      data.veh[vehId] = v.copyWith(photos: [...v.photos, imgId]);
    } else if (key == 'regFront') {
      if (v.regFront.isNotEmpty) data.img.remove(v.regFront);
      data.veh[vehId] = v.copyWith(regFront: imgId);
    } else if (key == 'regBack') {
      if (v.regBack.isNotEmpty) data.img.remove(v.regBack);
      data.veh[vehId] = v.copyWith(regBack: imgId);
    }
    _changed();
  }

  void removeVehicleImage(String vehId, String key, String imgId) {
    final v = data.veh[vehId];
    if (v == null) return;
    if (key == 'photos') {
      data.veh[vehId] =
          v.copyWith(photos: v.photos.where((i) => i != imgId).toList());
    } else if (key == 'regFront') {
      data.veh[vehId] = v.copyWith(regFront: '');
    } else if (key == 'regBack') {
      data.veh[vehId] = v.copyWith(regBack: '');
    }
    data.img.remove(imgId);
    _changed();
  }

  // ---- Attendance & Bonus Logic (1:1 parity) ----
  AttRecord? aRec(String day, String empId) => data.att[day]?[empId];

  void setAtt(String day, String empId, AttRecord? rec) {
    if (rec == null || rec.isEmpty) {
      data.att[day]?.remove(empId);
      if (data.att[day]?.isEmpty ?? false) data.att.remove(day);
    } else {
      data.att.putIfAbsent(day, () => {});
      data.att[day]![empId] = rec;
    }
    _changed();
  }

  BonusRecord? bRec(AttPeriod period, String empId) =>
      data.bonus[period.key]?[empId];

  num bAmt(AttPeriod period, String empId) => bRec(period, empId)?.amt ?? 0;

  void setBonus(AttPeriod period, String empId, num amt, String note) {
    final cleanAmt = amt < 0 ? 0 : amt;
    final cleanNote = note.trim();
    if (cleanAmt <= 0 && cleanNote.isEmpty) {
      data.bonus[period.key]?.remove(empId);
      if (data.bonus[period.key]?.isEmpty ?? false) {
        data.bonus.remove(period.key);
      }
    } else {
      data.bonus.putIfAbsent(period.key, () => {});
      data.bonus[period.key]![empId] = BonusRecord(amt: cleanAmt, note: cleanNote);
    }
    _changed();
  }

  num ssAmt(Employee e) => e.ss ? cfg.ssAmt : 0;

  num dailyWage(Employee e) =>
      (e.totalSalary / (cfg.div < 1 ? 30 : cfg.div)).round();

  num zmanHalf(Employee e) =>
      (e.totalSalary / ((cfg.div < 1 ? 30 : cfg.div) * 2)).round();

  num zmanDed(Employee e, int cnt) {
    if (cnt <= 1) return 0;
    final div = cfg.div < 1 ? 30 : cfg.div;
    return ((cnt - 1) * (e.totalSalary / div / 2)).round();
  }

  int zmanIdx(String empId, String day, List<String> days) {
    final zDays = days.where((d) => (aRec(d, empId)?.st ?? '') == 'زمنية بقطع').toList();
    return zDays.indexOf(day);
  }

  num aAmt(Employee e, AttRecord? r, String? day, List<String>? days) {
    if (r == null || r.st.isEmpty) return 0;
    switch (r.st) {
      case 'زمنية بقطع':
        if (day != null && days != null) {
          final i = zmanIdx(e.id, day, days);
          return i > 0 ? zmanHalf(e) : 0;
        }
        return zmanHalf(e);
      case 'عقوبة تأخير':
        return cfg.late;
      case 'غياب':
      case 'إجازة بدون راتب':
        return dailyWage(e);
      case 'عقوبة محددة':
        return r.amt;
      default:
        return 0;
    }
  }

  AttStat aStat(Employee e, List<String> days, AttPeriod period) {
    final counts = {for (final s in kAttStatuses) s: 0};
    num ded = 0;
    int pres = 0;
    final td = todayIso();

    for (final d in days) {
      final r = aRec(d, e.id);
      if (r != null && r.st.isNotEmpty) {
        counts[r.st] = (counts[r.st] ?? 0) + 1;
        if (r.st != 'زمنية بقطع') {
          ded += aAmt(e, r, d, days);
        }
      } else if (d.compareTo(td) <= 0) {
        pres++;
      }
    }
    final zDed = zmanDed(e, counts['زمنية بقطع'] ?? 0);
    ded += zDed;
    final bonus = bAmt(period, e.id);
    final ss = ssAmt(e);
    final net = e.totalSalary + bonus - ded - ss;
    return AttStat(
      counts: counts,
      ded: ded,
      zmanDed: zDed,
      pres: pres,
      bonus: bonus,
      ss: ss,
      net: net,
    );
  }

  EmpPayRow empPayRow(Employee e, List<String> days, AttPeriod period) {
    final td = todayIso();
    final s = aStat(e, days, period);
    num pen = s.zmanDed;
    final notes = <String>[];
    final cells = <PayrollDayCell>[];

    for (final d in days) {
      final r = aRec(d, e.id);
      final st = r?.st ?? '';
      if (r != null && r.note.isNotEmpty) notes.add(r.note);
      if (st == 'عقوبة محددة') pen += aAmt(e, r, d, days);
      if (st.isNotEmpty) {
        final hex = kAttHex[st] ?? ['#e2f0d9', '#1f5c2e'];
        cells.add(PayrollDayCell(
          d: d,
          ch: kPayrollCode[st] ?? kAttCode[st] ?? '',
          st: st,
          bgHex: hex[0],
          fgHex: hex[1],
        ));
      } else if (d.compareTo(td) <= 0) {
        cells.add(PayrollDayCell(
          d: d,
          ch: 'ح',
          st: 'حاضر',
          bgHex: '#e2f0d9',
          fgHex: '#1f5c2e',
        ));
      } else {
        cells.add(PayrollDayCell(d: d, ch: '', st: '', bgHex: '', fgHex: ''));
      }
    }

    final br = bRec(period, e.id);
    if (br != null && br.note.isNotEmpty) notes.add(br.note);
    final tot = e.totalSalary;
    final daily = dailyWage(e);
    final preSS = tot + s.bonus - s.ded;

    return EmpPayRow(
      emp: e,
      stat: s,
      cells: cells,
      abs: s.countOf('غياب'),
      pres: s.pres,
      zman: s.countOf('زمنية بقطع'),
      late: s.countOf('عقوبة تأخير'),
      paidL: s.countOf('عقوبة محددة'),
      unpaidL: s.countOf('إجازة بدون راتب'),
      nom: e.nom,
      allow: e.allow,
      tot: tot,
      daily: daily,
      pen: pen,
      ded: s.ded,
      bonus: s.bonus,
      preSS: preSS,
      ss: s.ss,
      net: s.net,
      note: notes.join(' • '),
    );
  }

  // ---- Attendance Navigation & Filters ----
  void ensureAttDayInPeriod() {
    final days = attPeriod.days;
    final td = todayIso();
    if (!days.contains(attDay)) {
      attDay = days.contains(td) ? td : days.first;
    }
  }

  void shiftAttPeriod(int delta) {
    attPeriod = delta == 0 ? AttPeriod.current() : attPeriod.shift(delta);
    attDay = '';
    ensureAttDayInPeriod();
    notifyListeners();
  }

  void shiftAttDay(int delta) {
    final days = attPeriod.days;
    final i = days.indexOf(attDay) + delta;
    if (i >= 0 && i < days.length) {
      attDay = days[i];
      notifyListeners();
    }
  }

  void goAttToday() {
    final td = todayIso();
    if (!attPeriod.days.contains(td)) {
      attPeriod = AttPeriod.current();
    }
    attDay = td;
    notifyListeners();
  }

  void setAttDay(String d) {
    attDay = d;
    notifyListeners();
  }

  void setAttView(String v) {
    attView = v;
    notifyListeners();
  }

  void setAttFilters({String? q, String? st, String? cc, String? dp}) {
    if (q != null) attQuery = q;
    if (st != null) attStatusFilter = st;
    if (cc != null) attCcFilter = cc;
    if (dp != null) attDeptFilter = dp;
    notifyListeners();
  }

  List<Employee> get attFilteredEmps {
    final q = attQuery.trim().toLowerCase();
    return employees.where((e) {
      if (attCcFilter.isNotEmpty && e.cc != attCcFilter) return false;
      if (attDeptFilter.isNotEmpty && e.dept != attDeptFilter) return false;
      if (q.isNotEmpty) {
        final match = [e.name, e.fp, e.spec, e.phone]
            .any((v) => v.toLowerCase().contains(q));
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  List<Employee> get attList {
    var list = attFilteredEmps;
    if (kAttStatuses.contains(attStatusFilter)) {
      final days = attPeriod.days;
      list = list
          .where((e) => days.any((d) => (aRec(d, e.id)?.st ?? '') == attStatusFilter))
          .toList();
    }
    return list;
  }

  // ---- Config ----
  void setCfgField(String key, dynamic value) {
    if (key == 'excl') {
      data.cfg = cfg.copyWith(excl: value == true);
    } else {
      num n = num.tryParse('$value') ?? 0;
      if (key == 'div' && n < 1) n = 30;
      if (key == 'late') data.cfg = cfg.copyWith(late: n);
      if (key == 'div') data.cfg = cfg.copyWith(div: n);
      if (key == 'ssAmt') data.cfg = cfg.copyWith(ssAmt: n);
      if (key == 'zman') data.cfg = cfg.copyWith(zman: n);
    }
    _changed();
  }

  // ---- Export Hub ----
  void initExportSelection() {
    if (_exInited) return;
    _exInited = true;
    exSelEmp.addAll(data.emp.keys);
    exSelVeh.addAll(data.veh.keys);
  }

  Set<String> get exCurrentSet => exKind == 'emp' ? exSelEmp : exSelVeh;
  Map<String, bool> get exCurrentSecs => exKind == 'emp' ? exSecEmp : exSecVeh;

  void setExKind(String k) {
    exKind = k;
    exQuery = '';
    final valid = (k == 'emp' ? kExportEmpTpls : kExportVehTpls).map((x) => x[0]).toList();
    if (!valid.contains(exTpl)) exTpl = valid.first;
    notifyListeners();
  }

  void shiftExPeriod(int delta) {
    exPeriod = delta == 0 ? AttPeriod.current() : exPeriod.shift(delta);
    notifyListeners();
  }

  List<dynamic> get exFilteredItems {
    final q = exQuery.trim().toLowerCase();
    if (exKind == 'emp') {
      return employees.where((e) {
        if (q.isEmpty) return true;
        return [e.name, e.fp, e.dept, e.spec, e.cc]
            .any((v) => v.toLowerCase().contains(q));
      }).toList();
    } else {
      final allCols = [...kVehColumns, ...kGenColumns];
      return vehicles.where((v) {
        if (q.isEmpty) return true;
        return allCols.any((c) => v.field(c[0]).toLowerCase().contains(q));
      }).toList();
    }
  }

  List<List<dynamic>> buildRecRows(String kind, dynamic item) {
    final rows = <List<dynamic>>[];
    if (kind == 'emp') {
      final e = item as Employee;
      rows.addAll([
        ['الاسم الكامل', e.name, e.name],
        ['كود البصمة', e.fp, e.fp],
        ['رقم الهاتف', e.phone, e.phone],
        ['مركز الكلفة', e.cc, e.cc],
        ['القسم', e.dept, e.dept],
        ['الاختصاص', e.spec, e.spec],
        ['تاريخ المباشرة', e.start, e.start],
        ['الشفت', e.shift, e.shift],
        ['الراتب الاسمي', money(e.nom), e.nom],
        ['المخصصات', money(e.allow), e.allow],
        ['تاريخ آخر زيادة للمخصصات', e.allowDate, e.allowDate],
      ]);
      final cp = AttPeriod.current();
      final bn = bAmt(cp, e.id);
      final ss = ssAmt(e);
      if (bn > 0) rows.add(['اضافي الشهر السابق', money(bn), bn]);
      if (ss > 0) rows.add(['الضمان الاجتماعي', money(ss), ss]);
      rows.add(['مجموع الراتب', money(e.totalSalary + bn - ss), e.totalSalary + bn - ss]);
      rows.add(['ملاحظات', e.notes, e.notes]);
    } else {
      final v = item as Vehicle;
      final cols = v.isGen ? kGenColumns : kVehColumns;
      for (final c in cols) {
        if (c[0] == 'notes') continue;
        rows.add([c[1], v.field(c[0]), v.field(c[0])]);
      }
      final st = regState(v.regExp);
      rows.add(['حالة السنوية', st.isEmpty ? '—' : st, st.isEmpty ? '—' : st]);
      rows.add(['ملاحظات', v.notes, v.notes]);
    }
    return rows;
  }

  List<List<dynamic>> buildExportRows(
    String kind,
    dynamic item,
    AttPeriod period,
    Map<String, bool> sec,
  ) {
    final r = <List<dynamic>>[];
    if (kind == 'emp') {
      final e = item as Employee;
      final days = period.days;
      final s = aStat(e, days, period);
      if (sec['basic'] == true) {
        r.addAll([
          ['الاسم الكامل', e.name, e.name],
          ['كود البصمة', e.fp, e.fp],
          ['القسم', e.dept, e.dept],
          ['الاختصاص / العنوان', e.spec, e.spec],
          ['مركز الكلفة', e.cc, e.cc],
          ['تاريخ المباشرة', e.start, e.start],
          ['الشفت', e.shift, e.shift],
          ['رقم الهاتف', e.phone, e.phone],
        ]);
      }
      if (sec['salary'] == true) {
        final dw = dailyWage(e);
        r.addAll([
          ['الراتب الاسمي', money(e.nom), e.nom],
          ['المخصصات', money(e.allow), e.allow],
          ['الراتب الشهري', money(e.totalSalary), e.totalSalary],
          ['الاستحقاق اليومي', money(dw), dw],
        ]);
      }
      if (sec['bonus'] == true) {
        r.add(['إضافي الشهر السابق', money(s.bonus), s.bonus]);
      }
      if (sec['att'] == true) {
        r.addAll([
          ['عدد الحضور', '${s.pres}', s.pres],
          ['غياب', '${s.countOf('غياب')}', s.countOf('غياب')],
          ['زمنية بقطع', '${s.countOf('زمنية بقطع')}', s.countOf('زمنية بقطع')],
          ['عقوبة تأخير', '${s.countOf('عقوبة تأخير')}', s.countOf('عقوبة تأخير')],
          ['إجازة بدون راتب', '${s.countOf('إجازة بدون راتب')}', s.countOf('إجازة بدون راتب')],
          ['عقوبة محددة', '${s.countOf('عقوبة محددة')}', s.countOf('عقوبة محددة')],
          ['إجمالي الاستقطاع', money(s.ded), s.ded],
        ]);
      }
      if (sec['ss'] == true) {
        r.addAll([
          ['مشمول بالضمان', e.ss ? 'نعم' : 'لا', e.ss ? 'نعم' : 'لا'],
          ['الضمان الاجتماعي', money(s.ss), s.ss],
        ]);
      }
      if (sec['salary'] == true ||
          sec['att'] == true ||
          sec['bonus'] == true ||
          sec['ss'] == true) {
        r.add(['صافي الراتب', money(s.net), s.net]);
      }
      if (sec['notes'] == true) {
        r.add(['ملاحظات', e.notes, e.notes]);
      }
      if (r.isEmpty) r.add(['الاسم', e.name, e.name]);
    } else {
      final v = item as Vehicle;
      if (sec['vbasic'] == true) {
        final cols = v.isGen ? kGenColumns : kVehColumns;
        for (final c in cols) {
          if (c[0] == 'regExp' || c[0] == 'notes') continue;
          r.add([c[1], v.field(c[0]), v.field(c[0])]);
        }
      }
      if (sec['vreg'] == true && !v.isGen) {
        final st = regState(v.regExp);
        r.addAll([
          ['نفاذ السنوية', v.regExp, v.regExp],
          ['حالة السنوية', st.isEmpty ? '—' : st, st.isEmpty ? '—' : st],
        ]);
      }
      if (sec['vnotes'] == true) {
        r.add(['ملاحظات', v.notes, v.notes]);
      }
      if (r.isEmpty) r.add(['الاسم', v.title, v.title]);
    }
    return r;
  }

  List<ExportRecord> buildExportRecords({
    required String kind,
    required List<dynamic> items,
    required bool withImages,
    required List<List<dynamic>> Function(dynamic item) rowsBuilder,
  }) {
    final out = <ExportRecord>[];
    for (final item in items) {
      if (kind == 'emp') {
        final e = item as Employee;
        final ph = withImages && e.photo.isNotEmpty
            ? ImageService.prepareForExport(imgUri(e.photo))
            : null;
        final gal = withImages
            ? e.photos
                .map((id) => ImageService.prepareForExport(imgUri(id)))
                .whereType<EncodedImage>()
                .toList()
            : <EncodedImage>[];
        out.add(ExportRecord(
          title: e.name,
          subtitle: [e.dept, e.cc].where((s) => s.isNotEmpty).join(' • '),
          isEmp: true,
          rows: rowsBuilder(e),
          photo: ph,
          gallery: gal,
        ));
      } else {
        final v = item as Vehicle;
        final gal = withImages
            ? v.photos
                .map((id) => ImageService.prepareForExport(imgUri(id)))
                .whereType<EncodedImage>()
                .toList()
            : <EncodedImage>[];
        out.add(ExportRecord(
          title: v.title,
          subtitle: v.subtitle,
          isEmp: false,
          rows: rowsBuilder(v),
          gallery: gal,
        ));
      }
    }
    return out;
  }

  // ---- Backup / Import / Wipe ----
  Future<String> exportBackupJson() async {
    final raw = jsonEncode(data.toJson());
    lastBackupMs = DateTime.now().millisecondsSinceEpoch;
    await _storage.saveLastBackup(lastBackupMs);
    notifyListeners();
    return raw;
  }

  bool importBackupJson(String raw, {required bool replace}) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return false;
      final j = Map<String, dynamic>.from(decoded);
      if (replace) {
        data = AppData.blank();
      }

      if (j['employees'] is List) {
        _convertOld(j);
      } else if (j['emp'] != null ||
          j['veh'] != null ||
          j['att'] != null ||
          j['bonus'] != null) {
        final incoming = AppData.fromJson(j);
        data.emp.addAll(incoming.emp);
        data.veh.addAll(incoming.veh);
        data.img.addAll(incoming.img);
        incoming.att.forEach((d, m) {
          data.att.putIfAbsent(d, () => {});
          data.att[d]!.addAll(m);
        });
        incoming.bonus.forEach((pk, m) {
          data.bonus.putIfAbsent(pk, () => {});
          data.bonus[pk]!.addAll(m);
        });
        if (j['cfg'] is Map) {
          data.cfg = AppConfig.fromJson({
            ...data.cfg.toJson(),
            ...Map<String, dynamic>.from(j['cfg'] as Map),
          });
        }
      } else {
        return false;
      }

      data.seedPdfV1 = 1;
      data.seedVehV1 = 1;
      _exInited = false;
      initExportSelection();
      _changed();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _convertOld(Map<String, dynamic> j) {
    List<String> storeImgs(List<dynamic> sources) {
      final ids = <String>[];
      for (final src in sources) {
        if (src is List) {
          ids.addAll(storeImgs(src));
        } else if (src != null && src.toString().isNotEmpty) {
          final id = uid();
          data.img[id] = src.toString();
          ids.add(id);
        }
      }
      return ids;
    }

    final empList = (j['employees'] as List).whereType<Map>().toList();
    for (var i = 0; i < empList.length; i++) {
      final e = empList[i];
      final id = (e['id'] ?? uid()).toString();
      final ph = storeImgs([e['photo']]);
      data.emp[id] = Employee(
        id: id,
        ord: i,
        name: (e['name'] ?? '').toString(),
        fp: (e['fingerprintCode'] ?? '').toString(),
        cc: (e['costCenter'] ?? '').toString(),
        dept: (e['department'] ?? '').toString(),
        spec: (e['specialty'] ?? '').toString(),
        start: (e['startDate'] ?? '').toString(),
        shift: (e['shift'] ?? '').toString(),
        phone: (e['phone'] ?? '').toString(),
        nom: num.tryParse('${e['salaryNominal'] ?? e['salary'] ?? 0}') ?? 0,
        allow: num.tryParse('${e['salaryAllowances'] ?? 0}') ?? 0,
        notes: (e['notes'] ?? '').toString(),
        photo: ph.isNotEmpty ? ph.first : '',
        photos: storeImgs([
          e['licensePhoto'],
          e['hiringFormPhotos'],
          e['idPhotosFront'],
          e['idPhotosBack'],
          e['pledgePhotos'],
          e['otherPhotos'],
        ]),
      );
    }

    if (j['vehicles'] is List) {
      for (var i = 0; i < (j['vehicles'] as List).length; i++) {
        final rawV = (j['vehicles'] as List)[i];
        if (rawV is! Map) continue;
        final v = rawV;
        final id = (v['id'] ?? uid()).toString();
        final sides = v['photosBySide'] is Map ? (v['photosBySide'] as Map) : {};
        final assignedId = (v['assignedEmployeeId'] ?? '').toString();
        final assignedEmp = data.emp[assignedId];
        data.veh[id] = Vehicle(
          id: id,
          kind: 'veh',
          ord: i + 1,
          plate: (v['plateNumber'] ?? '').toString(),
          type: (v['type'] ?? '').toString(),
          driver: assignedEmp?.name ?? (v['assignedTo'] ?? '').toString(),
          regStart: (v['regStartDate'] ?? '').toString(),
          regExp: (v['regExpiryDate'] ?? '').toString(),
          tireDate: (v['lastTireOrderDate'] ?? '').toString(),
          tireF: (v['frontTireSize'] ?? '').toString(),
          tireR: (v['rearTireSize'] ?? '').toString(),
          notes: (v['notes'] ?? '').toString(),
          photos: storeImgs([
            v['regPhotoFront'],
            v['regPhotoBack'],
            sides['front'],
            sides['back'],
            sides['side'],
          ]),
        );
      }
    }
  }

  void wipeAllData() {
    data = AppData(seedPdfV1: 1, seedVehV1: 1);
    selectedIds.clear();
    exSelEmp.clear();
    exSelVeh.clear();
    docVehicleId = '';
    _changed();
  }

  @override
  void dispose() {
    _persistTimer?.cancel();
    super.dispose();
  }
}
