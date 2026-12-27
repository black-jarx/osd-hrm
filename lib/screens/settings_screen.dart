import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/formatters.dart';
import '../services/app_controller.dart';
import '../services/csv_builder.dart';
import '../services/file_export_service.dart';
import '../widgets/common_widgets.dart';

/// شاشة النسخ الاحتياطي والإعدادات (مطابقة 1:1 لشاشة set في نسخة الويب)
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;

  String _formatLastBackup(int ms) {
    if (ms <= 0) return 'لم تُؤخذ نسخة احتياطية بعد';
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${dt.year}-${p2(dt.month)}-${p2(dt.day)} ${p2(dt.hour)}:${p2(dt.minute)}';
  }

  Future<void> _exportBackup(AppController c) async {
    setState(() => _busy = true);
    try {
      final raw = await c.exportBackupJson();
      await FileExportService.saveText(
        fileName: 'hr_backup_${todayIso()}.json',
        content: raw,
        mimeType: 'application/json',
      );
      if (mounted) showAppToast(context, 'تم تصدير النسخة الاحتياطية بنجاح');
    } catch (e) {
      if (mounted) showAppToast(context, 'تعذّر تصدير النسخة: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importBackup(AppController c) async {
    final raw = await FileExportService.pickJsonFile();
    if (raw == null || raw.isEmpty) return;
    if (!mounted) return;

    final replace = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('استيراد نسخة احتياطية'),
        content: const Text(
          'هل تريد دمج البيانات المستوردة مع البيانات الحالية، أم استبدال جميع البيانات الحالية؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('دمج مع الحالية'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('استبدال الكل'),
          ),
        ],
      ),
    );
    if (replace == null) return;

    final ok = c.importBackupJson(raw, replace: replace);
    if (mounted) {
      showAppToast(
        context,
        ok ? 'تم استيراد البيانات بنجاح' : 'ملف النسخة الاحتياطية غير صالح',
      );
    }
  }

  Future<void> _exportCsv(AppController c, String kind) async {
    setState(() => _busy = true);
    try {
      final dateStr = todayIso();
      if (kind == 'emp') {
        final csv = CsvBuilder.employees(c.employees);
        await FileExportService.saveText(
          fileName: 'الموظفون_$dateStr.csv',
          content: csv,
          mimeType: 'text/csv;charset=utf-8',
        );
      } else if (kind == 'veh') {
        final csv = CsvBuilder.vehicles(c.vehByKind('veh'), isGen: false);
        await FileExportService.saveText(
          fileName: 'العجلات_$dateStr.csv',
          content: csv,
          mimeType: 'text/csv;charset=utf-8',
        );
      } else {
        final csv = CsvBuilder.vehicles(c.vehByKind('gen'), isGen: true);
        await FileExportService.saveText(
          fileName: 'المولدات_$dateStr.csv',
          content: csv,
          mimeType: 'text/csv;charset=utf-8',
        );
      }
      if (mounted) showAppToast(context, 'تم تصدير ملف CSV بنجاح');
    } catch (e) {
      if (mounted) showAppToast(context, 'تعذّر تصدير CSV: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmWipe(AppController c) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف جميع البيانات'),
        content: const Text(
          'سيتم مسح جميع الموظفين والآليات وسجلات الحضور والصور نهائياً من هذا الجهاز. هل أنت متأكد؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('نعم، احذف الكل'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      c.wipeAllData();
      if (mounted) showAppToast(context, 'تم مسح جميع البيانات');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(
          title: 'النسخ الاحتياطي والبيانات',
          subtitle: 'إدارة النسخ الاحتياطي، نقل البيانات، وتصدير ملفات CSV',
        ),

        // حالة الحفظ وآخر نسخة
        AppCard(
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.syncNeedsAttention ? p.wnb : p.okb,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  c.syncNeedsAttention
                      ? Icons.warning_amber_rounded
                      : Icons.check_circle_outline,
                  color: c.syncNeedsAttention ? p.wn : p.ok,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.syncStatusText,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'آخر نسخة احتياطية: ${_formatLastBackup(c.lastBackupMs)}',
                      style: TextStyle(fontSize: 12.5, color: p.mut),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // تصدير واستيراد JSON
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'نسخة احتياطية كاملة (JSON)',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'تشمل الموظفين (${c.employees.length})، الآليات (${c.vehicles.length})، الحضور، الإضافي، الضمان، وجميع الصور.',
                style: TextStyle(fontSize: 12.5, color: p.mut),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _exportBackup(c),
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('تصدير نسخة كاملة'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _importBackup(c),
                    icon: const Icon(Icons.upload_file_outlined),
                    label: const Text('استيراد نسخة (JSON)'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // خطوات نقل البيانات بين الأجهزة
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'نقل البيانات إلى جهاز آخر',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 8),
              _stepRow(p, '1', 'اضغط "تصدير نسخة كاملة" واحفظ ملف JSON.'),
              _stepRow(p, '2', 'أرسل الملف إلى الجهاز الجديد عبر أي تطبيق مشاركة.'),
              _stepRow(
                p,
                '3',
                'افتح التطبيق على الجهاز الجديد واضغط "استيراد نسخة (JSON)".',
              ),
              _stepRow(
                p,
                '4',
                'يدعم الاستيراد أيضاً النسخ الاحتياطية القديمة من نسخة الويب تلقائياً.',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // تصدير CSV
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'تصدير جداول سريعة (CSV)',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'ملفات نصية بترميز UTF-8 BOM تفتح مباشرة باللغة العربية في Excel.',
                style: TextStyle(fontSize: 12.5, color: p.mut),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _exportCsv(c, 'emp'),
                    icon: const Icon(Icons.people_outline),
                    label: Text('الموظفون (${c.employees.length})'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _exportCsv(c, 'veh'),
                    icon: const Icon(Icons.directions_car_outlined),
                    label: Text('العجلات (${c.vehByKind('veh').length})'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _exportCsv(c, 'gen'),
                    icon: const Icon(Icons.bolt_outlined),
                    label: Text('المولدات (${c.vehByKind('gen').length})'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // منطقة الخطر: حذف جميع البيانات
        AppCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مسح جميع البيانات',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: p.er,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'احرص على تصدير نسخة احتياطية قبل الحذف النهائي.',
                      style: TextStyle(fontSize: 12.5, color: p.mut),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: p.erb,
                  foregroundColor: p.er,
                ),
                onPressed: () => _confirmWipe(c),
                icon: const Icon(Icons.delete_forever_outlined),
                label: const Text('حذف الكل'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stepRow(dynamic p, String numLabel, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.acs,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              numLabel,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 11.5,
                color: p.ac,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13, color: p.ink),
            ),
          ),
        ],
      ),
    );
  }
}
