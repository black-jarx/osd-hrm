import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../models/attendance.dart';
import '../models/employee.dart';
import '../services/app_controller.dart';
import '../services/docx_builder.dart';
import '../services/file_export_service.dart';
import '../services/pdf_builder.dart';
import '../services/xlsx_builder.dart';
import '../widgets/common_widgets.dart';
import '../widgets/employee_drawer.dart';

/// شاشة الموظفين مطابقة 1:1 لـ render() + list() عندما tab == 'emp'
class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  bool _withPhotos = true;

  Future<void> _exportSelected(String kind) async {
    final c = context.read<AppController>();
    final items = c.employees.where((e) => c.selectedIds.contains(e.id)).toList();
    if (items.isEmpty) {
      showAppToast(context, 'حدّد عنصراً واحداً على الأقل');
      return;
    }
    final period = c.attPeriod;
    if (kind == 'print') {
      final days = period.days;
      final payRows = items.map((e) => c.empPayRow(e, days, period)).toList();
      final bytes = await PdfBuilder.payroll(payRows, days, period);
      await PdfBuilder.printOrShare(bytes, 'كشف_الرواتب_${period.name}.pdf');
      return;
    }
    if (kind == 'xtable') {
      final days = period.days;
      final payRows = items.map((e) => c.empPayRow(e, days, period)).toList();
      final bytes = XlsxBuilder.build([XlsxBuilder.payrollSheet(payRows, days)]);
      await FileExportService.saveAndShare(
        fileName: 'كشف_الرواتب_والحضور_${period.name.replaceAll(' ', '_')}.xlsx',
        bytes: bytes,
        mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      if (mounted) showAppToast(context, 'تم إنشاء ملف Excel');
      return;
    }
    showAppToast(context, 'جارٍ تجهيز الملف…');
    final records = c.buildExportRecords(
      kind: 'emp',
      items: items,
      withImages: _withPhotos,
      rowsBuilder: (e) => c.buildRecRows('emp', e),
    );
    if (kind == 'docx') {
      final bytes = DocxBuilder.build(records);
      await FileExportService.saveAndShare(
        fileName: 'ملفات_الموظفين_${todayIso()}.docx',
        bytes: bytes,
        mimeType: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      );
    } else {
      final bytes = XlsxBuilder.fromExportRecords('emp', records, tableOnly: false);
      await FileExportService.saveAndShare(
        fileName: 'ملفات_الموظفين_${todayIso()}.xlsx',
        bytes: bytes,
        mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
    }
    if (mounted) showAppToast(context, 'تم إنشاء الملف');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final all = c.employees;
    final list = c.filteredEmployees;
    final isWide = MediaQuery.sizeOf(context).width > 900;
    final curP = AttPeriod.current();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: 'الموظفون',
          subtitle: '${all.length} موظف مسجّل',
          trailing: Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: c.toggleSelectMode,
                icon: Icon(c.selectMode ? Icons.close : Icons.checklist, size: 18),
                label: Text(c.selectMode ? 'إلغاء التحديد' : 'تحديد وتصدير'),
              ),
              if (isWide)
                ElevatedButton.icon(
                  onPressed: () => EmployeeDrawer.open(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('موظف جديد'),
                ),
            ],
          ),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SearchBox(
              value: c.searchQuery,
              hint: 'ابحث بالاسم أو البصمة أو الهاتف…',
              onChanged: c.setSearchQuery,
            ),
            FilterPills(
              options: [
                ['', 'الكل'],
                ...kCostCenters.map((cc) => [cc, cc]),
              ],
              selected: c.filterPill,
              onSelected: c.setFilterPill,
            ),
            Text(
              '${list.length} من ${all.length}',
              style: TextStyle(fontSize: 12.5, color: p.mut),
            ),
            SizedBox(
              width: 190,
              child: DropdownButtonFormField<String>(
                value: kEmpSorts.any((o) => o[0] == '${c.empSortKey}:${c.empSortDir}')
                    ? '${c.empSortKey}:${c.empSortDir}'
                    : 'ord:1',
                isExpanded: true,
                decoration: const InputDecoration(isDense: true),
                items: kEmpSorts
                    .map((o) => DropdownMenuItem(value: o[0], child: Text(o[1], style: const TextStyle(fontSize: 13))))
                    .toList(),
                onChanged: (v) {
                  if (v != null) c.setEmpSort(v);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (c.selectMode) ...[
          AppCard(
            color: p.ink,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'المحدد: ${c.selectedIds.length}',
                  style: TextStyle(color: p.sf, fontWeight: FontWeight.w700),
                ),
                TextButton(
                  onPressed: () => c.selectAllVisible(list.map((e) => e.id).toList()),
                  style: TextButton.styleFrom(backgroundColor: Colors.white12, foregroundColor: p.sf),
                  child: const Text('تحديد الكل'),
                ),
                InkWell(
                  onTap: () => setState(() => _withPhotos = !_withPhotos),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(value: _withPhotos, onChanged: (v) => setState(() => _withPhotos = v ?? true)),
                      Text('مع الصور والمستمسكات', style: TextStyle(color: p.sf, fontSize: 12.5)),
                    ],
                  ),
                ),
                ElevatedButton(onPressed: () => _exportSelected('docx'), child: const Text('Word')),
                ElevatedButton(onPressed: () => _exportSelected('xtable'), child: const Text('Excel (جدول)')),
                ElevatedButton(onPressed: () => _exportSelected('xlsx'), child: const Text('Excel (تفصيلي)')),
                OutlinedButton(
                  onPressed: () => _exportSelected('print'),
                  style: OutlinedButton.styleFrom(foregroundColor: p.sf, side: BorderSide(color: p.sf.withOpacity(0.4))),
                  child: const Text('PDF / طباعة'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Container(
          decoration: p.cardDecoration(c.ui),
          clipBehavior: Clip.antiAlias,
          child: list.isEmpty
              ? EmptyState(
                  emoji: '🧑‍💼',
                  title: all.isNotEmpty ? 'لا توجد نتائج مطابقة' : 'لا يوجد شيء هنا بعد',
                  action: all.isEmpty
                      ? ElevatedButton.icon(
                          onPressed: () => EmployeeDrawer.open(context),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('إضافة موظف'),
                        )
                      : null,
                )
              : Column(
                  children: [
                    if (isWide) _headerRow(c, p),
                    ...List.generate(list.length, (i) {
                      final e = list[i];
                      final stripedBg = c.ui.striped && i.isOdd
                          ? Color.alphaBlend(p.bg.withOpacity(0.35), p.sf)
                          : p.sf;
                      return _empRow(c, p, e, curP, isWide, stripedBg);
                    }),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _headerRow(AppController c, dynamic p) {
    Widget sortBtn(String key, String label, int flex) {
      final active = c.empSortKey == key;
      final arrow = active ? (c.empSortDir > 0 ? ' ▲' : ' ▼') : '';
      return Expanded(
        flex: flex,
        child: InkWell(
          onTap: () => c.toggleEmpSort(key),
          child: Text(
            '$label$arrow',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active ? p.ac : p.ink,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: Color.alphaBlend(p.bg.withOpacity(0.72), p.sf),
        border: Border(bottom: BorderSide(color: p.bd, width: 1.5)),
      ),
      child: Row(
        children: [
          if (c.selectMode) const SizedBox(width: 34),
          const SizedBox(width: 52),
          sortBtn('name', 'الاسم', 3),
          sortBtn('cc', 'مركز الكلفة', 2),
          sortBtn('shift', 'الشفت / البصمة', 2),
          sortBtn('phone', 'الهاتف', 2),
          sortBtn('sal', 'الراتب الكلي', 2),
          const SizedBox(width: 22),
        ],
      ),
    );
  }

  Widget _empRow(
    AppController c,
    dynamic p,
    Employee e,
    AttPeriod curP,
    bool isWide,
    Color bg,
  ) {
    final bn = c.bAmt(curP, e.id);
    final ss = c.ssAmt(e);
    final pfBytes = e.photo.isNotEmpty ? c.imgBytes(e.photo) : null;
    final subParts = [e.dept, if (e.spec.isNotEmpty) e.spec].where((s) => s.isNotEmpty).join(' • ');

    return InkWell(
      onTap: () {
        if (c.selectMode) {
          c.toggleSelected(e.id);
        } else {
          EmployeeDrawer.open(context, existing: e);
        }
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: c.ui.rowPaddingV),
        decoration: BoxDecoration(
          color: bg,
          border: Border(bottom: BorderSide(color: p.bd)),
        ),
        child: Row(
          children: [
            if (c.selectMode) ...[
              Checkbox(
                value: c.selectedIds.contains(e.id),
                onChanged: (_) => c.toggleSelected(e.id),
              ),
              const SizedBox(width: 4),
            ],
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: p.acs, shape: BoxShape.circle),
              clipBehavior: Clip.antiAlias,
              alignment: Alignment.center,
              child: pfBytes != null
                  ? Image.memory(pfBytes, fit: BoxFit.cover, width: 40, height: 40)
                  : Text(
                      initials(e.name),
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.ac),
                    ),
            ),
            const SizedBox(width: 12),
            if (isWide) ...[
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.ink)),
                    Text(subParts, style: TextStyle(fontSize: 12.5, color: p.mut)),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: StatusChip.accent(p, e.cc.isNotEmpty ? e.cc : '—'),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  '${e.shift}${e.fp.isNotEmpty ? ' • بصمة ${e.fp}' : ''}',
                  style: TextStyle(fontSize: 12.5, color: p.mut),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  e.phone.isNotEmpty ? e.phone : '—',
                  style: TextStyle(fontSize: 12.5, color: p.mut),
                ),
              ),
              Expanded(
                flex: 2,
                child: _salCol(p, e, bn, ss),
              ),
              Icon(Icons.chevron_left, size: 18, color: p.mut.withOpacity(0.5)),
            ] else ...[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.ink)),
                    if (subParts.isNotEmpty)
                      Text(subParts, style: TextStyle(fontSize: 12, color: p.mut)),
                    const SizedBox(height: 4),
                    StatusChip.accent(p, e.cc.isNotEmpty ? e.cc : '—'),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _salCol(p, e, bn, ss, end: true),
            ],
          ],
        ),
      ),
    );
  }

  Widget _salCol(dynamic p, Employee e, num bn, num ss, {bool end = false}) {
    return Column(
      crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          money(e.totalSalary + bn),
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.ink),
        ),
        if (bn > 0)
          Text(
            '+ ${money(bn)} إضافي',
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.ok),
          ),
        if (ss > 0)
          Text(
            '- ${money(ss)} ضمان',
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.er),
          ),
        if (e.allowDate.isNotEmpty)
          Text(
            'آخر زيادة: ${isIsoDate(e.allowDate) ? e.allowDate : 'لا يوجد'}',
            style: TextStyle(fontSize: 11.5, color: p.mut),
          ),
      ],
    );
  }
}
