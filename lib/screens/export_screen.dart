import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../models/employee.dart';
import '../models/vehicle.dart';
import '../services/app_controller.dart';
import '../services/docx_builder.dart';
import '../services/file_export_service.dart';
import '../services/pdf_builder.dart';
import '../services/xlsx_builder.dart';
import '../widgets/common_widgets.dart';

/// شاشة التصدير والطباعة (مطابقة 1:1 لمركز التصدير في نسخة الويب)
class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AppController>().initExportSelection();
    });
  }

  List<dynamic> _selectedItems(AppController c) {
    final set = c.exCurrentSet;
    if (c.exKind == 'emp') {
      return c.employees.where((e) => set.contains(e.id)).toList();
    }
    return c.vehicles.where((v) => set.contains(v.id)).toList();
  }

  Future<void> _exportExcel(AppController c) async {
    final items = _selectedItems(c);
    if (items.isEmpty) {
      showAppToast(context, 'اختر عنصراً واحداً على الأقل');
      return;
    }
    setState(() => _busy = true);
    try {
      final period = c.exPeriod;
      final days = period.days;
      final dateStr = todayIso();

      if (c.exKind == 'emp' && c.exTpl == 'payroll') {
        final payRows = items
            .cast<Employee>()
            .map((e) => c.empPayRow(e, days, period))
            .toList();
        final bytes = XlsxBuilder.build([
          XlsxBuilder.payrollSheet(payRows, days),
        ]);
        await FileExportService.saveAndShare(
          fileName: 'كشف_الرواتب_${period.label}_$dateStr.xlsx',
          bytes: bytes,
          mimeType:
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        );
      } else if (c.exKind == 'emp' && c.exTpl == 'ss_only') {
        final included =
            items.cast<Employee>().where((e) => e.ss).toList();
        if (included.isEmpty) {
          showAppToast(context, 'لا يوجد موظفون مشمولون بالضمان في التحديد');
          return;
        }
        final bytes = XlsxBuilder.socialSecuritySheet(included, c.cfg.ssAmt);
        await FileExportService.saveAndShare(
          fileName: 'الضمان_الاجتماعي_$dateStr.xlsx',
          bytes: bytes,
          mimeType:
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        );
      } else if (c.exKind == 'veh' && c.exTpl == 'summary') {
        final vehs = items.cast<Vehicle>();
        final onlyVeh = vehs.where((v) => !v.isGen).toList();
        final onlyGen = vehs.where((v) => v.isGen).toList();
        final sheets = <XlsxSheet>[];
        if (onlyVeh.isNotEmpty) {
          sheets.add(XlsxBuilder.vehicleSheet(onlyVeh, isGen: false));
        }
        if (onlyGen.isNotEmpty) {
          sheets.add(XlsxBuilder.vehicleSheet(onlyGen, isGen: true));
        }
        final bytes = XlsxBuilder.build(sheets);
        await FileExportService.saveAndShare(
          fileName: 'الآليات_$dateStr.xlsx',
          bytes: bytes,
          mimeType:
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        );
      } else {
        final sec = c.exCurrentSecs;
        final withImages = c.exKind == 'emp'
            ? (sec['photos'] == true)
            : (sec['vphotos'] == true);
        final records = c.buildExportRecords(
          kind: c.exKind,
          items: items,
          withImages: withImages && c.exTpl == 'cards',
          rowsBuilder: (item) =>
              c.buildExportRows(c.exKind, item, period, sec),
        );
        final bytes = XlsxBuilder.fromExportRecords(
          c.exKind,
          records,
          tableOnly: c.exTpl == 'summary',
        );
        final prefix = c.exKind == 'emp' ? 'الموظفون' : 'الآليات';
        await FileExportService.saveAndShare(
          fileName: '${prefix}_$dateStr.xlsx',
          bytes: bytes,
          mimeType:
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        );
      }
      if (mounted) showAppToast(context, 'تم تجهيز ملف Excel بنجاح');
    } catch (e) {
      if (mounted) showAppToast(context, 'تعذّر تصدير Excel: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportWord(AppController c) async {
    final items = _selectedItems(c);
    if (items.isEmpty) {
      showAppToast(context, 'اختر عنصراً واحداً على الأقل');
      return;
    }
    setState(() => _busy = true);
    try {
      final sec = c.exCurrentSecs;
      final withImages = c.exKind == 'emp'
          ? (sec['photos'] == true)
          : (sec['vphotos'] == true);
      final targetItems = (c.exKind == 'emp' && c.exTpl == 'ss_only')
          ? items.cast<Employee>().where((e) => e.ss).toList()
          : items;
      if (targetItems.isEmpty) {
        showAppToast(context, 'لا توجد سجلات مطابقة للنموذج المختار');
        return;
      }
      final records = c.buildExportRecords(
        kind: c.exKind,
        items: targetItems,
        withImages: withImages,
        rowsBuilder: (item) =>
            c.buildExportRows(c.exKind, item, c.exPeriod, sec),
      );
      final bytes = DocxBuilder.build(records);
      final prefix = c.exKind == 'emp' ? 'ملفات_الموظفين' : 'ملفات_الآليات';
      await FileExportService.saveAndShare(
        fileName: '${prefix}_${todayIso()}.docx',
        bytes: bytes,
        mimeType:
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      );
      if (mounted) showAppToast(context, 'تم تجهيز ملف Word بنجاح');
    } catch (e) {
      if (mounted) showAppToast(context, 'تعذّر تصدير Word: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportPdf(AppController c) async {
    final items = _selectedItems(c);
    if (items.isEmpty) {
      showAppToast(context, 'اختر عنصراً واحداً على الأقل');
      return;
    }
    setState(() => _busy = true);
    try {
      final period = c.exPeriod;
      final days = period.days;
      final dateStr = todayIso();

      if (c.exKind == 'emp' && c.exTpl == 'payroll') {
        final payRows = items
            .cast<Employee>()
            .map((e) => c.empPayRow(e, days, period))
            .toList();
        final bytes = await PdfBuilder.payroll(payRows, days, period);
        await PdfBuilder.printOrShare(
          bytes,
          'كشف_الرواتب_${period.label}_$dateStr.pdf',
        );
      } else {
        final sec = c.exCurrentSecs;
        final withImages = c.exKind == 'emp'
            ? (sec['photos'] == true)
            : (sec['vphotos'] == true);
        final targetItems = (c.exKind == 'emp' && c.exTpl == 'ss_only')
            ? items.cast<Employee>().where((e) => e.ss).toList()
            : items;
        if (targetItems.isEmpty) {
          showAppToast(context, 'لا توجد سجلات مطابقة للنموذج المختار');
          return;
        }
        final records = c.buildExportRecords(
          kind: c.exKind,
          items: targetItems,
          withImages: withImages && c.exTpl == 'cards',
          rowsBuilder: (item) =>
              c.buildExportRows(c.exKind, item, period, sec),
        );
        final bytes = c.exTpl == 'cards'
            ? await PdfBuilder.recordCards(records)
            : await PdfBuilder.summaryTable(
                c.exKind == 'emp'
                    ? (c.exTpl == 'ss_only'
                        ? 'كشف الضمان الاجتماعي'
                        : 'جدول بيانات الموظفين')
                    : 'جدول بيانات الآليات',
                'الدورة: ${period.label} • تاريخ التصدير: $dateStr',
                records,
              );
        final prefix = c.exKind == 'emp' ? 'الموظفون' : 'الآليات';
        await PdfBuilder.printOrShare(bytes, '${prefix}_$dateStr.pdf');
      }
    } catch (e) {
      if (mounted) showAppToast(context, 'تعذّر إنشاء PDF: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final filtered = c.exFilteredItems;
    final selSet = c.exCurrentSet;
    final secs = c.exKind == 'emp' ? kExportEmpSecs : kExportVehSecs;
    final secMap = c.exCurrentSecs;
    final tpls = c.exKind == 'emp' ? kExportEmpTpls : kExportVehTpls;
    final selectedCount = _selectedItems(c).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(
          title: 'التصدير والطباعة',
          subtitle: 'اختر السجلات والأقسام ثم صدّر إلى Excel أو Word أو اطبع PDF',
        ),

        // الخطوة 1: اختيار العناصر والدورة
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: p.ac,
                    foregroundColor: p.onAc,
                    child: const Text(
                      '1',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'اختيار النوع والسجلات ($selectedCount محدد)',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: p.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'emp',
                        icon: const Icon(Icons.people_outline, size: 17),
                        label: Text('الموظفون (${c.employees.length})'),
                      ),
                      ButtonSegment(
                        value: 'veh',
                        icon: const Icon(Icons.directions_car_outlined, size: 17),
                        label: Text('الآليات (${c.vehicles.length})'),
                      ),
                    ],
                    selected: {c.exKind},
                    onSelectionChanged: (s) => c.setExKind(s.first),
                  ),
                  if (c.exKind == 'emp')
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'الدورة السابقة',
                          onPressed: () => c.shiftExPeriod(-1),
                          icon: const Icon(Icons.chevron_right),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: p.acs,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            c.exPeriod.label,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                              color: p.ac,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'الدورة التالية',
                          onPressed: () => c.shiftExPeriod(1),
                          icon: const Icon(Icons.chevron_left),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SearchBox(
                    value: c.exQuery,
                    hint: 'تصفية القائمة...',
                    onChanged: (q) {
                      c.exQuery = q;
                      setState(() {});
                    },
                  ),
                  OutlinedButton(
                    onPressed: () {
                      setState(() {
                        for (final item in filtered) {
                          selSet.add(item.id as String);
                        }
                      });
                    },
                    child: const Text('تحديد الكل'),
                  ),
                  OutlinedButton(
                    onPressed: () {
                      setState(() {
                        for (final item in filtered) {
                          selSet.remove(item.id as String);
                        }
                      });
                    },
                    child: const Text('إلغاء الكل'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 240),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: p.bd),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: filtered.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: Text('لا توجد عناصر مطابقة'),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              Divider(height: 1, color: p.bd),
                          itemBuilder: (_, i) {
                            final item = filtered[i];
                            final id = item.id as String;
                            final title = c.exKind == 'emp'
                                ? (item as Employee).name
                                : (item as Vehicle).title;
                            final sub = c.exKind == 'emp'
                                ? '${(item as Employee).dept} • ${item.cc}'
                                : (item as Vehicle).subtitle;
                            return CheckboxListTile(
                              dense: true,
                              value: selSet.contains(id),
                              title: Text(
                                title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              subtitle: sub.isNotEmpty
                                  ? Text(
                                      sub,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: p.mut,
                                      ),
                                    )
                                  : null,
                              onChanged: (v) {
                                setState(() {
                                  if (v == true) {
                                    selSet.add(id);
                                  } else {
                                    selSet.remove(id);
                                  }
                                });
                              },
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // الخطوة 2: الأقسام المضمّنة
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: p.ac,
                    foregroundColor: p.onAc,
                    child: const Text(
                      '2',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'الأقسام المضمّنة في التقرير',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: p.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: secs.map((s) {
                  final key = s[0];
                  final checked = secMap[key] == true;
                  return FilterChip(
                    selected: checked,
                    label: Text(s[1]),
                    onSelected: (v) => setState(() => secMap[key] = v),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // الخطوة 3: اختيار النموذج وأزرار التصدير
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: p.ac,
                    foregroundColor: p.onAc,
                    child: const Text(
                      '3',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'النموذج وصيغة التصدير',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: p.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...tpls.map((t) {
                final active = c.exTpl == t[0];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => setState(() => c.exTpl = t[0]),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: active ? p.acs : p.sf,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: active ? p.ac : p.bd,
                          width: active ? 1.6 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Radio<String>(
                            value: t[0],
                            groupValue: c.exTpl,
                            onChanged: (v) {
                              if (v != null) setState(() => c.exTpl = v);
                            },
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t[1],
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                    color: active ? p.ac : p.ink,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  t[2],
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.mut,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 12),
              if (_busy)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  ),
                )
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _exportExcel(c),
                      icon: const Icon(Icons.table_view_outlined),
                      label: const Text('تصدير Excel (.xlsx)'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _exportWord(c),
                      icon: const Icon(Icons.description_outlined),
                      label: const Text('تصدير Word (.docx)'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _exportPdf(c),
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('طباعة / PDF'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
