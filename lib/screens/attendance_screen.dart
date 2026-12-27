import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/attendance.dart';
import '../models/employee.dart';
import '../services/app_controller.dart';
import '../widgets/attendance_drawer.dart';
import '../widgets/common_widgets.dart';
import '../widgets/emp_detail_drawer.dart';

/// شاشة الحضور والانصراف والاستقطاعات (مطابقة 1:1 لشاشة att في نسخة الويب)
class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final TextEditingController _ssCtrl = TextEditingController();
  bool _ssEditing = false;

  @override
  void dispose() {
    _ssCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final period = c.attPeriod;
    final days = period.days;
    final list = c.attList;
    final ssCount = c.employees.where((e) => e.ss).length;

    if (!_ssEditing) {
      final target = '${c.cfg.ssAmt}';
      if (_ssCtrl.text != target) _ssCtrl.text = target;
    }

    final statusPills = <List<String>>[
      ['', 'الكل (${c.attFilteredEmps.length})'],
      ...kAttStatuses.map((s) {
        final cnt = c.attFilteredEmps
            .where((e) => days.any((d) => (c.aRec(d, e.id)?.st ?? '') == s))
            .length;
        return [s, '$s ($cnt)'];
      }),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: 'الحضور والانصراف',
          subtitle:
              'الدورة: ${dMon(period.startIso)} ← ${dMon(period.endIso)} (${days.length} يوم)',
          trailing: FilledButton.tonalIcon(
            onPressed: c.goAttToday,
            icon: const Icon(Icons.today, size: 18),
            label: const Text('اليوم'),
          ),
        ),

        // شريط التنقل بين الدورات + التبديل بين العروض الثلاثة
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'الدورة السابقة',
                    onPressed: () => c.shiftAttPeriod(-1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: p.acs,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      period.label,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: p.ac,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'الدورة التالية',
                    onPressed: () => c.shiftAttPeriod(1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  TextButton(
                    onPressed: () => c.shiftAttPeriod(0),
                    child: const Text('الحالية'),
                  ),
                ],
              ),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'day',
                    icon: Icon(Icons.edit_calendar_outlined, size: 17),
                    label: Text('تسجيل اليوم'),
                  ),
                  ButtonSegment(
                    value: 'grid',
                    icon: Icon(Icons.grid_on_outlined, size: 17),
                    label: Text('جدول الدورة'),
                  ),
                  ButtonSegment(
                    value: 'sum',
                    icon: Icon(Icons.summarize_outlined, size: 17),
                    label: Text('ملخص الاستقطاعات'),
                  ),
                ],
                selected: {c.attView},
                onSelectionChanged: (s) => c.setAttView(s.first),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // شريط مبلغ الضمان الاجتماعي + عدد المشمولين
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Wrap(
            spacing: 14,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified_user_outlined, color: p.ac, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'مبلغ الضمان الاجتماعي الثابت:',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 120,
                    child: Focus(
                      onFocusChange: (hasFocus) {
                        _ssEditing = hasFocus;
                        if (!hasFocus) {
                          c.setCfgField('ssAmt', _ssCtrl.text.trim());
                        }
                      },
                      child: TextField(
                        controller: _ssCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          suffixText: 'د.ع',
                        ),
                        onSubmitted: (val) {
                          c.setCfgField('ssAmt', val.trim());
                          showAppToast(context, 'تم تحديث مبلغ الضمان');
                        },
                      ),
                    ),
                  ),
                ],
              ),
              StatusChip.accent(
                p,
                'المشمولون بالضمان: $ssCount / ${c.employees.length}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // البحث والفلترة
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SearchBox(
                    value: c.attQuery,
                    hint: 'بحث بالاسم، البصمة، الاختصاص...',
                    onChanged: (q) => c.setAttFilters(q: q),
                  ),
                  SizedBox(
                    width: 165,
                    child: DropdownButtonFormField<String>(
                      value: c.attCcFilter,
                      isDense: true,
                      decoration: const InputDecoration(
                        labelText: 'مركز الكلفة',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem(value: '', child: Text('الكل')),
                        ...kCostCenters.map(
                          (cc) => DropdownMenuItem(value: cc, child: Text(cc)),
                        ),
                      ],
                      onChanged: (v) => c.setAttFilters(cc: v ?? ''),
                    ),
                  ),
                  SizedBox(
                    width: 185,
                    child: DropdownButtonFormField<String>(
                      value: c.attDeptFilter,
                      isDense: true,
                      decoration: const InputDecoration(
                        labelText: 'القسم',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem(value: '', child: Text('الكل')),
                        ...kDepartments.map(
                          (dp) => DropdownMenuItem(value: dp, child: Text(dp)),
                        ),
                      ],
                      onChanged: (v) => c.setAttFilters(dp: v ?? ''),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FilterPills(
                options: statusPills,
                selected: c.attStatusFilter,
                onSelected: (s) => c.setAttFilters(st: s),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        if (list.isEmpty)
          const AppCard(
            child: EmptyState(
              emoji: '📅',
              title: 'لا يوجد موظفون مطابقون للبحث أو الفلتر',
            ),
          )
        else if (c.attView == 'day')
          _DayView(list: list, days: days)
        else if (c.attView == 'grid')
          _GridView(list: list, days: days)
        else
          _SummaryView(list: list, days: days),
      ],
    );
  }
}

/// عرض 1: تسجيل اليوم
class _DayView extends StatelessWidget {
  final List<Employee> list;
  final List<String> days;

  const _DayView({required this.list, required this.days});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final day = c.attDay;
    final isToday = day == todayIso();
    final idx = days.indexOf(day);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // شريط اختيار اليوم داخل الدورة
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              IconButton(
                tooltip: 'اليوم السابق',
                onPressed: idx > 0 ? () => c.shiftAttDay(-1) : null,
                icon: const Icon(Icons.arrow_forward_ios, size: 17),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${weekdayAr(day)} — ${dMon(day)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isToday
                          ? 'اليوم الحالي • $day'
                          : 'يوم ${idx + 1} من ${days.length} • $day',
                      style: TextStyle(fontSize: 12, color: p.mut),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'اليوم التالي',
                onPressed:
                    idx >= 0 && idx < days.length - 1 ? () => c.shiftAttDay(1) : null,
                icon: const Icon(Icons.arrow_back_ios, size: 17),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // جدول التسجيل اليومي
        AppCard(
          padding: EdgeInsets.zero,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: WidgetStatePropertyAll(p.bg),
              columnSpacing: 16,
              horizontalMargin: 14,
              dataRowMinHeight: 56,
              dataRowMaxHeight: 72,
              columns: const [
                DataColumn(label: Text('ت')),
                DataColumn(label: Text('الموظف')),
                DataColumn(label: Text('القسم / المركز')),
                DataColumn(label: Text('الحالة')),
                DataColumn(label: Text('المبلغ المحدد')),
                DataColumn(label: Text('الاستقطاع')),
                DataColumn(label: Text('الملاحظة')),
                DataColumn(label: Text('ضمان')),
              ],
              rows: List.generate(list.length, (i) {
                final e = list[i];
                final rec = c.aRec(day, e.id);
                final st = rec?.st ?? '';
                final amt = c.aAmt(e, rec, day, days);
                final isZmanFree =
                    st == 'زمنية بقطع' && c.zmanIdx(e.id, day, days) == 0;
                final stripe = c.ui.striped && i.isOdd
                    ? WidgetStatePropertyAll(p.bg.withOpacity(0.45))
                    : null;

                return DataRow(
                  color: stripe,
                  cells: [
                    DataCell(Text('${i + 1}')),
                    DataCell(
                      InkWell(
                        onTap: () => EmpDetailDrawer.open(context, e.id),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: p.ac,
                              ),
                            ),
                            if (e.fp.isNotEmpty)
                              Text(
                                'بصمة: ${e.fp}',
                                style: TextStyle(fontSize: 11, color: p.mut),
                              ),
                          ],
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        '${e.dept}\n${e.cc}',
                        style: TextStyle(fontSize: 11.5, color: p.mut),
                      ),
                    ),
                    DataCell(
                      SizedBox(
                        width: 155,
                        child: DropdownButtonFormField<String>(
                          value: st,
                          isDense: true,
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: '',
                              child: Text('حاضر (افتراضي)'),
                            ),
                            ...kAttStatuses.map(
                              (s) => DropdownMenuItem(value: s, child: Text(s)),
                            ),
                          ],
                          onChanged: (newSt) {
                            final v = newSt ?? '';
                            if (v.isEmpty) {
                              c.setAtt(day, e.id, null);
                            } else {
                              c.setAtt(
                                day,
                                e.id,
                                AttRecord(
                                  st: v,
                                  amt: v == 'عقوبة محددة' ? (rec?.amt ?? 0) : 0,
                                  note: rec?.note ?? '',
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ),
                    DataCell(
                      st == 'عقوبة محددة'
                          ? SizedBox(
                              width: 105,
                              child: TextFormField(
                                key: ValueKey('amt_${day}_${e.id}'),
                                initialValue:
                                    (rec?.amt ?? 0) > 0 ? '${rec!.amt}' : '',
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  hintText: 'المبلغ',
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 6,
                                  ),
                                ),
                                onChanged: (val) {
                                  final n = num.tryParse(val.trim()) ?? 0;
                                  c.setAtt(
                                    day,
                                    e.id,
                                    AttRecord(
                                      st: st,
                                      amt: n < 0 ? 0 : n,
                                      note: rec?.note ?? '',
                                    ),
                                  );
                                },
                              ),
                            )
                          : Text('—', style: TextStyle(color: p.mut)),
                    ),
                    DataCell(
                      st.isEmpty
                          ? Text('0', style: TextStyle(color: p.mut))
                          : isZmanFree
                              ? StatusChip.ok(p, 'الأولى مجاناً')
                              : Text(
                                  money(amt),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: amt > 0 ? p.er : p.ok,
                                  ),
                                ),
                    ),
                    DataCell(
                      SizedBox(
                        width: 160,
                        child: TextFormField(
                          key: ValueKey('note_${day}_${e.id}'),
                          initialValue: rec?.note ?? '',
                          decoration: const InputDecoration(
                            hintText: 'ملاحظة...',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                          ),
                          onChanged: (val) {
                            if (st.isEmpty && val.trim().isEmpty) {
                              c.setAtt(day, e.id, null);
                            } else {
                              c.setAtt(
                                day,
                                e.id,
                                AttRecord(
                                  st: st,
                                  amt: rec?.amt ?? 0,
                                  note: val,
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ),
                    DataCell(
                      Checkbox(
                        value: e.ss,
                        onChanged: (v) => c.toggleEmployeeSs(e.id, v == true),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}

/// عرض 2: جدول الدورة الكامل (مصفوفة الموظفين × الأيام)
class _GridView extends StatelessWidget {
  final List<Employee> list;
  final List<String> days;

  const _GridView({required this.list, required this.days});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final td = todayIso();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // دليل الرموز
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'دليل الرموز:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: p.mut,
                ),
              ),
              ...kAttStatuses.map((st) {
                final cols = kAttColors[st]!;
                return StatusChip(
                  text: '${kAttCode[st]} = $st',
                  bg: cols[0],
                  fg: cols[1],
                );
              }),
              Text(
                '• اضغط على أي خلية لتعديلها',
                style: TextStyle(fontSize: 11.5, color: p.mut),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        AppCard(
          padding: EdgeInsets.zero,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              border: TableBorder.all(color: p.bd, width: 0.6),
              columnWidths: {
                0: const FixedColumnWidth(190),
                for (var i = 0; i < days.length; i++)
                  i + 1: const FixedColumnWidth(38),
                days.length + 1: const FixedColumnWidth(96),
              },
              children: [
                TableRow(
                  decoration: BoxDecoration(color: p.bg),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        'الموظف',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: p.ink,
                        ),
                      ),
                    ),
                    ...days.map((d) {
                      final isToday = d == td;
                      return Container(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        color: isToday ? p.acs : null,
                        child: Column(
                          children: [
                            Text(
                              d.substring(8),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                                color: isToday ? p.ac : p.ink,
                              ),
                            ),
                            Text(
                              weekdayShort(d),
                              style: TextStyle(
                                fontSize: 9.5,
                                color: isToday ? p.ac : p.mut,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    Padding(
                      padding: const EdgeInsets.all(6),
                      child: Text(
                        'الاستقطاع',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: p.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                ...List.generate(list.length, (rowIdx) {
                  final e = list[rowIdx];
                  final stat = c.aStat(e, days, c.attPeriod);
                  final bg =
                      c.ui.striped && rowIdx.isOdd ? p.bg.withOpacity(0.45) : null;
                  return TableRow(
                    decoration: bg != null ? BoxDecoration(color: bg) : null,
                    children: [
                      InkWell(
                        onTap: () => EmpDetailDrawer.open(context, e.id),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          child: Text(
                            e.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                              color: p.ac,
                            ),
                          ),
                        ),
                      ),
                      ...days.map((d) {
                        final rec = c.aRec(d, e.id);
                        final st = rec?.st ?? '';
                        final cols = st.isNotEmpty ? kAttColors[st] : null;
                        final code = st.isNotEmpty ? (kAttCode[st] ?? '•') : '';
                        return InkWell(
                          onTap: () => AttendanceDrawer.open(context, e, d),
                          child: Container(
                            height: 36,
                            alignment: Alignment.center,
                            color: cols != null
                                ? cols[0]
                                : (d == td ? p.acs.withOpacity(0.4) : null),
                            child: Text(
                              code.isNotEmpty ? code : (d.compareTo(td) <= 0 ? '·' : ''),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                                color: cols != null ? cols[1] : p.mut,
                              ),
                            ),
                          ),
                        );
                      }),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: Text(
                          stat.ded > 0 ? money(stat.ded) : '0',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
                            color: stat.ded > 0 ? p.er : p.mut,
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// عرض 3: ملخص الاستقطاعات والإضافي والصافي للدورة
class _SummaryView extends StatelessWidget {
  final List<Employee> list;
  final List<String> days;

  const _SummaryView({required this.list, required this.days});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final period = c.attPeriod;

    num totSal = 0, totBonus = 0, totDed = 0, totSs = 0, totNet = 0;
    final stats = <String, AttStat>{};
    for (final e in list) {
      final s = c.aStat(e, days, period);
      stats[e.id] = s;
      totSal += e.totalSalary;
      totBonus += s.bonus;
      totDed += s.ded;
      totSs += s.ss;
      totNet += s.net;
    }

    return AppCard(
      padding: EdgeInsets.zero,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStatePropertyAll(p.bg),
          columnSpacing: 16,
          horizontalMargin: 14,
          columns: const [
            DataColumn(label: Text('ت')),
            DataColumn(label: Text('الموظف')),
            DataColumn(label: Text('الراتب الشهري')),
            DataColumn(label: Text('حضور')),
            DataColumn(label: Text('غياب')),
            DataColumn(label: Text('زمنية')),
            DataColumn(label: Text('تأخير')),
            DataColumn(label: Text('بدون راتب')),
            DataColumn(label: Text('محددة')),
            DataColumn(label: Text('الإضافي')),
            DataColumn(label: Text('الاستقطاع')),
            DataColumn(label: Text('الضمان')),
            DataColumn(label: Text('الصافي')),
          ],
          rows: [
            ...List.generate(list.length, (i) {
              final e = list[i];
              final s = stats[e.id]!;
              final br = c.bRec(period, e.id);
              final stripe = c.ui.striped && i.isOdd
                  ? WidgetStatePropertyAll(p.bg.withOpacity(0.45))
                  : null;
              return DataRow(
                color: stripe,
                cells: [
                  DataCell(Text('${i + 1}')),
                  DataCell(
                    InkWell(
                      onTap: () => EmpDetailDrawer.open(context, e.id),
                      child: Text(
                        e.name,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: p.ac,
                        ),
                      ),
                    ),
                  ),
                  DataCell(Text(money(e.totalSalary))),
                  DataCell(Text('${s.pres}')),
                  DataCell(Text('${s.countOf('غياب')}')),
                  DataCell(Text('${s.countOf('زمنية بقطع')}')),
                  DataCell(Text('${s.countOf('عقوبة تأخير')}')),
                  DataCell(Text('${s.countOf('إجازة بدون راتب')}')),
                  DataCell(Text('${s.countOf('عقوبة محددة')}')),
                  DataCell(
                    SizedBox(
                      width: 100,
                      child: TextFormField(
                        key: ValueKey('bon_${period.key}_${e.id}'),
                        initialValue: s.bonus > 0 ? '${s.bonus}' : '',
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          hintText: '0',
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                        ),
                        onChanged: (val) {
                          final n = num.tryParse(val.trim()) ?? 0;
                          c.setBonus(period, e.id, n, br?.note ?? '');
                        },
                      ),
                    ),
                  ),
                  DataCell(
                    Text(
                      money(s.ded),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: s.ded > 0 ? p.er : p.mut,
                      ),
                    ),
                  ),
                  DataCell(Text(money(s.ss))),
                  DataCell(
                    Text(
                      money(s.net),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: p.ok,
                      ),
                    ),
                  ),
                ],
              );
            }),
            // صف الإجمالي
            DataRow(
              color: WidgetStatePropertyAll(p.acs),
              cells: [
                const DataCell(Text('')),
                DataCell(
                  Text(
                    'الإجمالي (${list.length})',
                    style: TextStyle(fontWeight: FontWeight.w800, color: p.ac),
                  ),
                ),
                DataCell(
                  Text(
                    money(totSal),
                    style: TextStyle(fontWeight: FontWeight.w800, color: p.ac),
                  ),
                ),
                const DataCell(Text('')),
                const DataCell(Text('')),
                const DataCell(Text('')),
                const DataCell(Text('')),
                const DataCell(Text('')),
                const DataCell(Text('')),
                DataCell(
                  Text(
                    money(totBonus),
                    style: TextStyle(fontWeight: FontWeight.w800, color: p.ok),
                  ),
                ),
                DataCell(
                  Text(
                    money(totDed),
                    style: TextStyle(fontWeight: FontWeight.w800, color: p.er),
                  ),
                ),
                DataCell(
                  Text(
                    money(totSs),
                    style: TextStyle(fontWeight: FontWeight.w800, color: p.ac),
                  ),
                ),
                DataCell(
                  Text(
                    money(totNet),
                    style: TextStyle(fontWeight: FontWeight.w800, color: p.ok),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
