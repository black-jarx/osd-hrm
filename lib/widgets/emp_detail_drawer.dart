import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../models/employee.dart';
import '../services/app_controller.dart';
import 'attendance_drawer.dart';
import 'common_widgets.dart';

/// نافذة تفاصيل دورة موظف وإضافي الشهر السابق مطابقة 1:1 لـ empDetail(id)
class EmpDetailDrawer extends StatefulWidget {
  final String empId;
  const EmpDetailDrawer({super.key, required this.empId});

  static Future<void> open(BuildContext context, String empId) {
    return showSideDrawer(context, EmpDetailDrawer(empId: empId));
  }

  @override
  State<EmpDetailDrawer> createState() => _EmpDetailDrawerState();
}

class _EmpDetailDrawerState extends State<EmpDetailDrawer> {
  late TextEditingController _bAmt;
  late TextEditingController _bNote;

  @override
  void initState() {
    super.initState();
    final c = context.read<AppController>();
    final br = c.bRec(c.attPeriod, widget.empId);
    _bAmt = TextEditingController(
      text: (br != null && br.amt > 0) ? '${br.amt}' : '',
    );
    _bNote = TextEditingController(text: br?.note ?? '');
  }

  @override
  void dispose() {
    _bAmt.dispose();
    _bNote.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final Employee? e = c.data.emp[widget.empId];
    if (e == null) return const SizedBox.shrink();

    final period = c.attPeriod;
    final days = period.days;
    final s = c.aStat(e, days, period);
    final recs = days.where((d) {
      final r = c.aRec(d, e.id);
      return r != null && (r.st.isNotEmpty || r.note.isNotEmpty);
    }).toList();

    return Container(
      decoration: BoxDecoration(
        color: p.sf,
        border: BorderDirectional(start: BorderSide(color: p.bd)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.bd))),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.ink)),
                      Text(
                        'دورة ${period.name} • ${period.range}',
                        style: TextStyle(fontSize: 12.5, color: p.mut),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: p.mut),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SummaryBanner(
                    label: 'الراتب الكلي',
                    value: money(e.totalSalary),
                    bg: p.acs,
                    fg: p.ac,
                  ),
                  const SizedBox(height: 8),
                  SummaryBanner(
                    label: 'أجر اليوم (÷ ${c.cfg.div})',
                    value: money(c.dailyWage(e)),
                    bg: p.acs,
                    fg: p.ac,
                  ),
                  if (s.countOf('زمنية بقطع') > 0) ...[
                    const SizedBox(height: 8),
                    SummaryBanner(
                      label: 'الزمنيات (${s.countOf('زمنية بقطع')} — الأولى بدون قطع)',
                      value: s.zmanDed > 0 ? money(s.zmanDed) : '0 د.ع',
                      bg: p.wnb,
                      fg: p.wn,
                    ),
                  ],
                  const SizedBox(height: 8),
                  SummaryBanner(
                    label: 'اضافي الشهر السابق',
                    value: '+ ${money(s.bonus)}',
                    bg: p.okb,
                    fg: p.ok,
                  ),
                  const SizedBox(height: 8),
                  SummaryBanner(
                    label: 'استقطاعات الحضور',
                    value: money(s.ded),
                    bg: p.erb,
                    fg: p.er,
                  ),
                  if (s.ss > 0) ...[
                    const SizedBox(height: 8),
                    SummaryBanner(
                      label: 'الضمان الاجتماعي',
                      value: '- ${money(s.ss)}',
                      bg: p.erb,
                      fg: p.er,
                    ),
                  ],
                  const SizedBox(height: 8),
                  SummaryBanner(label: 'الصافي النهائي', value: money(s.net)),
                  const SizedBox(height: 16),
                  AppCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'اضافي الشهر السابق',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.ac),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('المبلغ (د.ع)', style: TextStyle(fontSize: 12, color: p.mut)),
                                  const SizedBox(height: 4),
                                  TextFormField(
                                    controller: _bAmt,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(hintText: '0'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('ملاحظة / سبب (اختياري)', style: TextStyle(fontSize: 12, color: p.mut)),
                                  const SizedBox(height: 4),
                                  TextFormField(
                                    controller: _bNote,
                                    decoration: const InputDecoration(hintText: 'ساعات عمل إضافية…'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            ElevatedButton(
                              onPressed: () {
                                c.setBonus(
                                  period,
                                  e.id,
                                  num.tryParse(_bAmt.text.trim()) ?? 0,
                                  _bNote.text.trim(),
                                );
                                showAppToast(context, 'تم حفظ اضافي الشهر السابق ✓');
                              },
                              child: const Text('حفظ الإضافي'),
                            ),
                            if (s.bonus > 0)
                              TextButton(
                                onPressed: () {
                                  c.setBonus(period, e.id, 0, '');
                                  _bAmt.clear();
                                  _bNote.clear();
                                  showAppToast(context, 'تم مسح الإضافي');
                                },
                                style: TextButton.styleFrom(backgroundColor: p.erb, foregroundColor: p.er),
                                child: const Text('مسح الإضافي'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  DrawerSectionTitle('السجل (${recs.length})'),
                  if (recs.isEmpty)
                    Text(
                      'لا توجد حالات مسجلة في هذه الدورة — الموظف حاضر.',
                      style: TextStyle(color: p.mut, fontSize: 13),
                    )
                  else
                    ...recs.map((d) {
                      final r = c.aRec(d, e.id)!;
                      final dt = dObj(d);
                      final cl = kAttColors[r.st];
                      final amt = c.aAmt(e, r, d, days);
                      return InkWell(
                        onTap: () => AttendanceDrawer.open(context, e, d),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.bd))),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${weekdayAr(dt)} ${p2(dt.day)}/${p2(dt.month)}',
                                      style: TextStyle(fontWeight: FontWeight.w700, color: p.ink),
                                    ),
                                    if (r.note.isNotEmpty)
                                      Text(r.note, style: TextStyle(fontSize: 12, color: p.mut)),
                                  ],
                                ),
                              ),
                              if (r.st.isNotEmpty && cl != null) ...[
                                StatusChip(text: r.st, bg: cl[0], fg: cl[1]),
                                const SizedBox(width: 8),
                                Text(
                                  r.st == 'زمنية بقطع' && amt == 0 ? 'بدون قطع' : money(amt),
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: p.ink),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: p.sf,
              border: Border(top: BorderSide(color: p.bd)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('إغلاق'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
