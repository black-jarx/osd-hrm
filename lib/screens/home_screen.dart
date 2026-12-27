import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../models/attendance.dart';
import '../models/employee.dart';
import '../models/vehicle.dart';
import '../services/app_controller.dart';
import '../services/file_export_service.dart';
import '../widgets/common_widgets.dart';
import '../widgets/emp_detail_drawer.dart';
import '../widgets/employee_drawer.dart';
import '../widgets/vehicle_drawer.dart';

/// الشاشة الرئيسية مطابقة 1:1 لـ home()
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final emps = c.employees;
    final vehs = c.vehicles;
    final cp = AttPeriod.current();
    final pd = cp.days;
    final td = todayIso();

    final sal = emps.fold<num>(0, (a, e) => a + e.totalSalary);
    final ccCounts = {
      for (final cc in kCostCenters) cc: emps.where((e) => e.cc == cc).length,
    };
    final maxCc = max(1, ccCounts.values.fold<int>(0, max));

    final expiring = vehs
        .map((v) => MapEntry(daysUntil(v.regExp), v))
        .where((e) => e.key != null && e.key! <= 60)
        .toList()
      ..sort((a, b) => a.key!.compareTo(b.key!));

    final todayCases = <MapEntry<Employee, AttRecord>>[];
    for (final e in emps) {
      final r = c.aRec(td, e.id);
      if (r != null && r.st.isNotEmpty) {
        todayCases.add(MapEntry(e, r));
      }
    }

    num dedT = 0;
    num bonT = 0;
    num ssT = 0;
    final topDed = <MapEntry<Employee, num>>[];
    for (final e in emps) {
      final s = c.aStat(e, pd, cp);
      bonT += s.bonus;
      ssT += s.ss;
      if (s.ded > 0) {
        dedT += s.ded;
        topDed.add(MapEntry(e, s.ded));
      }
    }
    topDed.sort((a, b) => b.value.compareTo(a.value));

    final rs = <String, int>{
      'سارية': 0,
      'قريبة الانتهاء': 0,
      'منتهية': 0,
      'بدون تاريخ': 0,
    };
    for (final v in c.vehByKind('veh')) {
      final st = regState(v.regExp);
      final k = st.isEmpty ? 'بدون تاريخ' : st;
      rs[k] = (rs[k] ?? 0) + 1;
    }
    final rsMax = max(1, rs.values.fold<int>(0, max));
    final rsColors = {
      'سارية': p.ok,
      'قريبة الانتهاء': p.wn,
      'منتهية': p.er,
      'بدون تاريخ': p.mut,
    };

    final width = MediaQuery.sizeOf(context).width;
    final cols = width > 1200 ? 3 : (width > 820 ? 2 : 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(
          title: 'الرئيسية',
          subtitle: 'نظرة شاملة على الموظفين والآليات والحضور',
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _tileWrap(
              width,
              StatTile(
                value: '${emps.length}',
                label: 'الموظفون',
                icon: Icons.people_outline,
                color: p.ac,
                onTap: () => c.goTab('emp'),
              ),
            ),
            _tileWrap(
              width,
              StatTile(
                value: '${vehs.length}',
                label: 'الآليات',
                icon: Icons.directions_car_outlined,
                color: const Color(0xFFA269D6),
                onTap: () => c.goTab('veh'),
              ),
            ),
            _tileWrap(
              width,
              StatTile(
                value: money(sal + bonT),
                label: bonT > 0 ? 'إجمالي الرواتب مع الإضافي' : 'إجمالي الرواتب',
                icon: Icons.monetization_on_outlined,
                color: p.ok,
                onTap: () => c.goTab('emp'),
              ),
            ),
            _tileWrap(
              width,
              StatTile(
                value: money(dedT),
                label: 'استقطاعات الدورة الحالية',
                icon: Icons.warning_amber_rounded,
                color: dedT > 0 ? p.er : p.ok,
                onTap: () => c.goTab('att'),
              ),
            ),
            _tileWrap(
              width,
              StatTile(
                value: '${expiring.length}',
                label: 'سنويات تحتاج انتباه',
                icon: Icons.calendar_month_outlined,
                color: expiring.isNotEmpty ? p.wn : p.ok,
                onTap: () => c.goTab('veh'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (emps.isEmpty && vehs.isEmpty)
          AppCard(
            child: EmptyState(
              emoji: '👋',
              title: 'أهلاً بك! ابدأ بإضافة أول موظف أو عجلة',
              action: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => EmployeeDrawer.open(context),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('موظف'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => VehicleDrawer.open(context),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('عجلة'),
                  ),
                  OutlinedButton(
                    onPressed: () => c.goTab('set'),
                    child: const Text('استيراد نسخة قديمة'),
                  ),
                ],
              ),
            ),
          )
        else ...[
          _responsiveGrid(cols, [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _cardTitle(p, 'سنويات تحتاج انتباهك', 'عرض الآليات', () => c.goTab('veh')),
                  if (expiring.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: EmptyState(emoji: '✨', title: 'لا توجد تنبيهات، كل شيء سارٍ'),
                    )
                  else
                    ...expiring.take(6).map((a) {
                      final Vehicle v = a.value;
                      return _alRow(
                        p,
                        '${v.plate} — ${v.type}',
                        StatusChip.reg(p, v.regExp),
                        () => VehicleDrawer.open(context, existing: v),
                      );
                    }),
                ],
              ),
            ),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _cardTitle(p, 'حضور اليوم', 'تسجيل اليوم', () {
                    c.attView = 'day';
                    c.attPeriod = cp;
                    c.attDay = td;
                    c.goTab('att');
                  }),
                  RichText(
                    text: TextSpan(
                      style: TextStyle(color: p.ink, fontFamily: DefaultTextStyle.of(context).style.fontFamily),
                      children: [
                        TextSpan(
                          text: '${emps.length - todayCases.length}',
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                        ),
                        TextSpan(
                          text: ' حاضر من ${emps.length}',
                          style: TextStyle(fontSize: 14, color: p.mut, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (todayCases.isEmpty)
                    Text('لا توجد حالات اليوم — الجميع حاضرون.', style: TextStyle(color: p.mut, fontSize: 13))
                  else
                    ...todayCases.take(5).map((entry) {
                      final cl = kAttColors[entry.value.st];
                      return _alRow(
                        p,
                        entry.key.name,
                        StatusChip(
                          text: entry.value.st,
                          bg: cl?[0] ?? p.bg,
                          fg: cl?[1] ?? p.ink,
                        ),
                        () {
                          c.attDay = td;
                          c.attView = 'day';
                          c.goTab('att');
                        },
                      );
                    }),
                ],
              ),
            ),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _cardTitle(p, 'استقطاعات دورة ${cp.name}', 'الملخص', () {
                    c.attView = 'sum';
                    c.goTab('att');
                  }),
                  Text(
                    money(dedT),
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: dedT > 0 ? p.er : p.ok,
                    ),
                  ),
                  if (bonT > 0)
                    Text(
                      'اضافي الشهر السابق: + ${money(bonT)}',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.ok),
                    ),
                  if (ssT > 0)
                    Text(
                      'الضمان الاجتماعي: - ${money(ssT)}',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.er),
                    ),
                  const SizedBox(height: 8),
                  if (topDed.isEmpty)
                    Text('لا توجد استقطاعات في هذه الدورة.', style: TextStyle(color: p.mut, fontSize: 13))
                  else
                    ...topDed.take(5).map((x) => _alRow(
                          p,
                          x.key.name,
                          Text(money(x.value), style: TextStyle(fontWeight: FontWeight.w700, color: p.ink)),
                          () => EmpDetailDrawer.open(context, x.key.id),
                        )),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 14),
          _responsiveGrid(cols, [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _cardTitle(p, 'الموظفون حسب مركز الكلفة', null, null),
                  ...kCostCenters.map((cc) {
                    final n = ccCounts[cc] ?? 0;
                    return _barRow(p, cc, n, maxCc, p.ac);
                  }),
                ],
              ),
            ),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _cardTitle(p, 'حالة سنويات العجلات', null, null),
                  ...rs.entries.map((e) => _barRow(
                        p,
                        e.key,
                        e.value,
                        rsMax,
                        rsColors[e.key] ?? p.ac,
                      )),
                ],
              ),
            ),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _cardTitle(p, 'إجراءات سريعة', null, null),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.6,
                    children: [
                      _qaBtn(p, Icons.people_outline, 'موظف جديد', () => EmployeeDrawer.open(context)),
                      _qaBtn(p, Icons.directions_car_outlined, 'عجلة جديدة', () => VehicleDrawer.open(context)),
                      _qaBtn(p, Icons.calendar_month_outlined, 'تسجيل الحضور', () => c.goTab('att')),
                      _qaBtn(p, Icons.download_outlined, 'نسخة احتياطية', () async {
                        final raw = await c.exportBackupJson();
                        await FileExportService.saveText(
                          fileName: 'نسخة_${todayIso()}.json',
                          content: raw,
                          mimeType: 'application/json',
                        );
                        if (context.mounted) showAppToast(context, 'تم حفظ النسخة الكاملة');
                      }),
                    ],
                  ),
                ],
              ),
            ),
          ]),
        ],
      ],
    );
  }

  Widget _tileWrap(double screenW, Widget child) {
    final w = screenW > 1200
        ? 220.0
        : screenW > 700
            ? (screenW - 90) / 3
            : (screenW - 40) / 1;
    return SizedBox(width: w.clamp(190, 460), child: child);
  }

  Widget _responsiveGrid(int cols, List<Widget> children) {
    if (cols == 1) {
      return Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            children[i],
          ],
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 14),
          Expanded(child: children[i]),
        ],
      ],
    );
  }

  Widget _cardTitle(dynamic p, String title, String? linkLabel, VoidCallback? onLink) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.ink)),
          if (linkLabel != null && onLink != null)
            InkWell(
              onTap: onLink,
              child: Text(
                linkLabel,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.ac),
              ),
            ),
        ],
      ),
    );
  }

  Widget _alRow(dynamic p, String text, Widget trailing, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.bd))),
        child: Row(
          children: [
            Expanded(
              child: Text(text, style: TextStyle(fontSize: 13.5, color: p.ink)),
            ),
            const SizedBox(width: 8),
            trailing,
          ],
        ),
      ),
    );
  }

  Widget _barRow(dynamic p, String label, int count, int maxVal, Color color) {
    final pct = maxVal == 0 ? 0.0 : count / maxVal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(label, style: TextStyle(fontSize: 13, color: p.ink)),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 7,
                backgroundColor: p.bg,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 28,
            child: Text(
              '$count',
              textAlign: TextAlign.end,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: p.ink),
            ),
          ),
        ],
      ),
    );
  }

  Widget _qaBtn(dynamic p, IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: p.sf,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.bd),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: p.ac),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
