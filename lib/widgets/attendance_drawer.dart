import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../models/attendance.dart';
import '../models/employee.dart';
import '../services/app_controller.dart';
import 'common_widgets.dart';

/// نافذة تسجيل/تعديل حالة يوم لموظف مطابقة 1:1 لـ openAtt(id, d)
class AttendanceDrawer extends StatefulWidget {
  final Employee emp;
  final String day;
  const AttendanceDrawer({super.key, required this.emp, required this.day});

  static Future<void> open(BuildContext context, Employee emp, String day) {
    return showSideDrawer(context, AttendanceDrawer(emp: emp, day: day));
  }

  @override
  State<AttendanceDrawer> createState() => _AttendanceDrawerState();
}

class _AttendanceDrawerState extends State<AttendanceDrawer> {
  late String _status;
  late TextEditingController _amt;
  late TextEditingController _note;

  @override
  void initState() {
    super.initState();
    final r = context.read<AppController>().aRec(widget.day, widget.emp.id);
    _status = r?.st ?? '';
    _amt = TextEditingController(
      text: (r != null && r.amt > 0) ? '${r.amt}' : '',
    );
    _note = TextEditingController(text: r?.note ?? '');
  }

  @override
  void dispose() {
    _amt.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final amt = _status == 'عقوبة محددة' ? (num.tryParse(_amt.text.trim()) ?? 0) : 0;
    if (_status == 'عقوبة محددة' && amt <= 0) {
      showAppToast(context, 'حدّد مبلغ القطع للعقوبة المحددة');
      return;
    }
    context.read<AppController>().setAtt(
          widget.day,
          widget.emp.id,
          AttRecord(st: _status, amt: amt, note: _note.text.trim()),
        );
    Navigator.of(context).pop();
    showAppToast(context, 'تم الحفظ ✓');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final dt = dObj(widget.day);
    final isFixedPenalty = _status == 'عقوبة محددة';

    String calcLabel = 'مبلغ الاستقطاع';
    String calcValue = '';
    if (_status == 'زمنية بقطع') {
      final days = c.attPeriod.days;
      final otherCnt = days
          .where((d) => d != widget.day && (c.aRec(d, widget.emp.id)?.st ?? '') == 'زمنية بقطع')
          .length;
      final cnt = otherCnt + 1;
      final totZ = c.zmanDed(widget.emp, cnt);
      calcLabel = 'استقطاع الزمنيات (إجمالي $cnt في الدورة)';
      calcValue = cnt == 1 ? 'بدون قطع (الأولى مسموحة)' : money(totZ);
    } else if (_status.isNotEmpty) {
      final amt = c.aAmt(
        widget.emp,
        AttRecord(st: _status, amt: num.tryParse(_amt.text.trim()) ?? 0),
        widget.day,
        c.attPeriod.days,
      );
      calcValue = money(amt);
    }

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
                      Text(
                        widget.emp.name,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.ink),
                      ),
                      Text(
                        '${weekdayAr(dt)} ${p2(dt.day)}/${p2(dt.month)}/${dt.year}',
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
                  Text('الحالة', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.mut)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: _status,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(value: '', child: Text('حاضر')),
                      ...kAttStatuses.map((s) => DropdownMenuItem(value: s, child: Text(s))),
                    ],
                    onChanged: (v) => setState(() => _status = v ?? ''),
                  ),
                  if (isFixedPenalty) ...[
                    const SizedBox(height: 14),
                    Text('مبلغ القطع (د.ع)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.mut)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _amt,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(hintText: 'المبلغ بالدينار'),
                    ),
                  ],
                  if (_status.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    SummaryBanner(label: calcLabel, value: calcValue),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    'ملاحظات (سبب العقوبة، تاريخها، أو أي كتابة حرة)',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.mut),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _note,
                    maxLines: 4,
                  ),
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
                children: [
                  TextButton(
                    onPressed: () {
                      c.setAtt(widget.day, widget.emp.id, null);
                      Navigator.of(context).pop();
                      showAppToast(context, 'تم المسح — الموظف حاضر');
                    },
                    style: TextButton.styleFrom(backgroundColor: p.erb, foregroundColor: p.er),
                    child: const Text('مسح (حاضر)'),
                  ),
                  const Spacer(),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('إلغاء'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _save,
                    style: ElevatedButton.styleFrom(minimumSize: const Size(110, 42)),
                    child: const Text('حفظ'),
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
