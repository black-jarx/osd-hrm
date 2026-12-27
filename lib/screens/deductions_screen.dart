import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/formatters.dart';
import '../services/app_controller.dart';
import '../widgets/common_widgets.dart';

/// شاشة المبالغ المقطوعة مطابقة 1:1 لـ dedView()
class DeductionsScreen extends StatefulWidget {
  const DeductionsScreen({super.key});

  @override
  State<DeductionsScreen> createState() => _DeductionsScreenState();
}

class _DeductionsScreenState extends State<DeductionsScreen> {
  late TextEditingController _late;
  late TextEditingController _div;

  @override
  void initState() {
    super.initState();
    final cfg = context.read<AppController>().cfg;
    _late = TextEditingController(text: '${cfg.late}');
    _div = TextEditingController(text: '${cfg.div}');
  }

  @override
  void dispose() {
    _late.dispose();
    _div.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final isWide = MediaQuery.sizeOf(context).width > 900;
    final q = c.dedQuery.trim().toLowerCase();
    final list = c.employees
        .where((e) => q.isEmpty || e.name.toLowerCase().contains(q))
        .toList();

    final rulesCard = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('مبالغ الاستقطاع', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.ink)),
          const SizedBox(height: 8),
          _ruleRow(
            p,
            'زمنية بقطع',
            'تُحتسب تلقائياً في نهاية الدورة: يُسمح بزمنية واحدة (1) في الشهر بدون قطع، وما زاد عن ذلك يُقطع = (مجموع الزمنيات - 1) × نصف أجر اليوم',
            StatusChip.ok(p, 'تلقائي'),
          ),
          _ruleRow(
            p,
            'عقوبة تأخير',
            'مبلغ ثابت يُستقطع عن كل مرة',
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 112,
                  child: TextFormField(
                    controller: _late,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    onChanged: (v) => c.setCfgField('late', v),
                  ),
                ),
                const SizedBox(width: 6),
                Text('د.ع', style: TextStyle(fontSize: 12.5, color: p.mut)),
              ],
            ),
          ),
          _ruleRow(
            p,
            'غياب',
            'يُقطع أجر يوم كامل تلقائياً لكل موظف = (الراتب الاسمي + المخصصات) ÷ هذا الرقم',
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 112,
                  child: TextFormField(
                    controller: _div,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    onChanged: (v) => c.setCfgField('div', v),
                  ),
                ),
                const SizedBox(width: 6),
                Text('يوم', style: TextStyle(fontSize: 12.5, color: p.mut)),
              ],
            ),
          ),
          _ruleRow(
            p,
            'إجازة بدون راتب',
            'نفس طريقة الغياب: أجر يوم كامل لكل موظف يُحتسب تلقائياً',
            null,
          ),
          _ruleRow(
            p,
            'عقوبة محددة',
            'تحدد مبلغ القطع يدوياً لكل شخص عند اختيار هذه الحالة في صفحة الحضور',
            null,
            last: true,
          ),
        ],
      ),
    );

    final cycleCard = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('دورة الحضور', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.ink)),
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 13.5,
                color: p.mut,
                height: 1.7,
                fontFamily: DefaultTextStyle.of(context).style.fontFamily,
              ),
              children: [
                const TextSpan(text: 'تبدأ الدورة يوم '),
                TextSpan(text: '29', style: TextStyle(fontWeight: FontWeight.w800, color: p.ink)),
                const TextSpan(text: ' من الشهر السابق وتنتهي يوم '),
                TextSpan(text: '28', style: TextStyle(fontWeight: FontWeight.w800, color: p.ink)),
                const TextSpan(text: ' من الشهر الحالي، وتتجدد كل شهر تلقائياً. السجلات القديمة تبقى محفوظة ويمكن الرجوع إليها من زر «السابقة».'),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'عندما لا يوجد يوم 29 في شهر (مثل شباط) تبدأ الدورة من اليوم الذي يليه مباشرة، فلا يضيع أي يوم ولا يتكرر أي يوم.',
            style: TextStyle(fontSize: 12.5, color: p.mut, height: 1.6),
          ),
          const SizedBox(height: 10),
          Text(
            'المبالغ تُحتسب مباشرة من الإعدادات الحالية وراتب الموظف الحالي، فتغييرها يُحدّث كل الدورات.',
            style: TextStyle(fontSize: 12.5, color: p.mut, height: 1.6),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(
          title: 'المبالغ المقطوعة',
          subtitle: 'حدّد مبلغ القطع لكل حالة من حالات الحضور',
        ),
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: rulesCard),
              const SizedBox(width: 14),
              Expanded(child: cycleCard),
            ],
          )
        else ...[
          rulesCard,
          const SizedBox(height: 14),
          cycleCard,
        ],
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('أجر اليوم لكل موظف', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.ink)),
                  SearchBox(
                    value: c.dedQuery,
                    hint: 'ابحث…',
                    maxWidth: 280,
                    onChanged: (v) => setState(() => c.dedQuery = v),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (list.isEmpty)
                Text('لا توجد نتائج.', style: TextStyle(color: p.mut))
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(p.bg),
                    columns: [
                      const DataColumn(label: Text('الموظف', style: TextStyle(fontWeight: FontWeight.w700))),
                      const DataColumn(label: Text('الراتب الكلي', style: TextStyle(fontWeight: FontWeight.w700))),
                      DataColumn(label: Text('أجر اليوم (÷ ${c.cfg.div})', style: const TextStyle(fontWeight: FontWeight.w700))),
                      const DataColumn(label: Text('نصف أجر اليوم (للزمنية)', style: TextStyle(fontWeight: FontWeight.w700))),
                    ],
                    rows: List.generate(list.length, (i) {
                      final e = list[i];
                      return DataRow(
                        cells: [
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(e.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text(e.dept, style: TextStyle(fontSize: 11, color: p.mut)),
                              ],
                            ),
                          ),
                          DataCell(Text(money(e.totalSalary))),
                          DataCell(Text(money(c.dailyWage(e)), style: const TextStyle(fontWeight: FontWeight.w700))),
                          DataCell(Text(money(c.zmanHalf(e)))),
                        ],
                      );
                    }),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ruleRow(
    dynamic p,
    String title,
    String desc,
    Widget? trailing, {
    bool last = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: p.bd)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.ink)),
                const SizedBox(height: 2),
                Text(desc, style: TextStyle(fontSize: 12.5, color: p.mut)),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            trailing,
          ],
        ],
      ),
    );
  }
}
