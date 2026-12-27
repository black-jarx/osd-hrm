import '../core/constants.dart';
import '../core/formatters.dart';
import '../models/employee.dart';
import '../models/vehicle.dart';

class CsvBuilder {
  /// بناء CSV للموظفين مع UTF-8 BOM لفتح العربية بشكل سليم في Excel
  static String employees(List<Employee> list) {
    const headers = [
      'الاسم الكامل',
      'كود البصمة',
      'رقم الهاتف',
      'مركز الكلفة',
      'القسم',
      'الاختصاص',
      'تاريخ المباشرة',
      'الشفت',
      'الراتب الاسمي',
      'المخصصات',
      'تاريخ آخر زيادة للمخصصات',
      'مشمول بالضمان الاجتماعي',
      'ملاحظات',
    ];
    final lines = <String>[headers.map(csvEsc).join(',')];
    for (final e in list) {
      lines.add([
        e.name,
        e.fp,
        e.phone,
        e.cc,
        e.dept,
        e.spec,
        e.start,
        e.shift,
        e.nom,
        e.allow,
        e.allowDate,
        e.ss ? 'true' : 'false',
        e.notes,
      ].map(csvEsc).join(','));
    }
    return '\uFEFF${lines.join('\n')}';
  }

  /// بناء CSV للعجلات أو المولدات مع عمود التسلسل (ت)
  static String vehicles(List<Vehicle> list, {required bool isGen}) {
    final cols = isGen ? kGenColumns : kVehColumns;
    final headers = ['ت', ...cols.map((c) => c[1])];
    final lines = <String>[headers.map(csvEsc).join(',')];
    for (var i = 0; i < list.length; i++) {
      final v = list[i];
      lines.add([
        i + 1,
        ...cols.map((c) => v.field(c[0])),
      ].map(csvEsc).join(','));
    }
    return '\uFEFF${lines.join('\n')}';
  }
}
