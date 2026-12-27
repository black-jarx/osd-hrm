import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../models/vehicle.dart';
import '../services/app_controller.dart';
import '../services/file_export_service.dart';
import '../services/image_service.dart';
import '../services/pdf_builder.dart';
import '../services/xlsx_builder.dart';
import '../widgets/common_widgets.dart';
import '../widgets/lightbox.dart';
import '../widgets/vehicle_drawer.dart';

/// شاشة الآليات (العجلات، المولدات، السنويات وصور الآلية) مطابقة 1:1
class VehiclesScreen extends StatelessWidget {
  const VehiclesScreen({super.key});

  Future<void> _exportVehExcel(BuildContext context, AppController c, String kind) async {
    final sheets = kind == 'all'
        ? [
            XlsxBuilder.vehicleSheet(c.vehByKind('veh'), isGen: false),
            XlsxBuilder.vehicleSheet(c.vehByKind('gen'), isGen: true),
          ]
        : [
            XlsxBuilder.vehicleSheet(c.vehByKind(kind), isGen: kind == 'gen'),
          ];
    final bytes = XlsxBuilder.build(sheets);
    final label = kind == 'gen'
        ? 'المولدات'
        : kind == 'all'
            ? 'جميع_الآليات'
            : 'العجلات';
    await FileExportService.saveAndShare(
      fileName: '${label}_${todayIso()}.xlsx',
      bytes: bytes,
      mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
    showAppToast(context, 'تم إنشاء ملف Excel');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final isWide = MediaQuery.sizeOf(context).width > 900;

    final subPills = FilterPills(
      options: [
        ['veh', 'العجلات (${c.vehByKind('veh').length})'],
        ['gen', 'المولدات (${c.vehByKind('gen').length})'],
        ['doc', 'السنويات وصور الآلية'],
      ],
      selected: c.vehSubTab,
      onSelected: c.setVehSubTab,
    );

    if (c.vehSubTab == 'doc') {
      return _DocView(c: c, subPills: subPills);
    }

    final isGen = c.vehSubTab == 'gen';
    final cols = isGen ? kGenColumns : kVehColumns;
    final all = c.vehByKind(c.vehSubTab);
    final list = c.filteredVehicles;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: 'الآليات',
          subtitle: '${c.vehicles.length} آلية مسجّلة',
          trailing: isWide
              ? ElevatedButton.icon(
                  onPressed: () => VehicleDrawer.open(context, isGen: isGen),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(isGen ? 'مولدة جديدة' : 'عجلة جديدة'),
                )
              : null,
        ),
        subPills,
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => _exportVehExcel(context, c, c.vehSubTab),
              icon: const Icon(Icons.description_outlined, size: 18),
              label: Text('تصدير ${isGen ? 'المولدات' : 'العجلات'} Excel'),
            ),
            OutlinedButton.icon(
              onPressed: () => _exportVehExcel(context, c, 'all'),
              icon: const Icon(Icons.download_outlined, size: 18),
              label: const Text('تصدير كل الآليات Excel'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SearchBox(
              value: c.searchQuery,
              hint: 'ابحث برقم العجلة أو النوع أو الشاصي أو العائدية…',
              onChanged: c.setSearchQuery,
            ),
            if (!isGen)
              FilterPills(
                options: [
                  ['', 'الكل'],
                  ...kVehRegFilters.map((f) => [f, f]),
                ],
                selected: c.filterPill,
                onSelected: c.setFilterPill,
              ),
            Text('${list.length} من ${all.length}', style: TextStyle(fontSize: 12.5, color: p.mut)),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          decoration: p.cardDecoration(c.ui),
          clipBehavior: Clip.antiAlias,
          child: list.isEmpty
              ? EmptyState(
                  emoji: '🚗',
                  title: all.isNotEmpty ? 'لا توجد نتائج مطابقة' : 'لا يوجد شيء هنا بعد',
                  action: all.isEmpty
                      ? ElevatedButton.icon(
                          onPressed: () => VehicleDrawer.open(context, isGen: isGen),
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(isGen ? 'إضافة مولدة' : 'إضافة عجلة'),
                        )
                      : null,
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(p.acs),
                    dataRowMinHeight: c.ui.density == 'compact' ? 36 : 46,
                    dataRowMaxHeight: c.ui.density == 'compact' ? 44 : 58,
                    columns: [
                      const DataColumn(label: Text('ت', style: TextStyle(fontWeight: FontWeight.w700))),
                      ...cols.map((col) {
                        final active = c.vehSortKey == col[0];
                        final arrow = active ? (c.vehSortDir > 0 ? ' ▲' : ' ▼') : '';
                        return DataColumn(
                          label: InkWell(
                            onTap: () => c.toggleVehSort(col[0]),
                            child: Text(
                              '${col[1]}$arrow',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: active ? p.ac : p.ink,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                    rows: List.generate(list.length, (i) {
                      final v = list[i];
                      final rowBg = c.ui.striped && i.isOdd
                          ? WidgetStateProperty.all(Color.alphaBlend(p.bg.withOpacity(0.3), p.sf))
                          : WidgetStateProperty.all(p.sf);
                      return DataRow(
                        color: rowBg,
                        cells: [
                          DataCell(
                            Text('${i + 1}'),
                            onTap: () => VehicleDrawer.open(context, existing: v),
                          ),
                          ...cols.map((col) {
                            final key = col[0];
                            if (key == 'regExp') {
                              return DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    StatusChip.reg(p, v.regExp),
                                    if (v.regExp.isNotEmpty) ...[
                                      const SizedBox(width: 6),
                                      Text(v.regExp, style: TextStyle(fontSize: 12, color: p.mut)),
                                    ],
                                  ],
                                ),
                                onTap: () => VehicleDrawer.open(context, existing: v),
                              );
                            }
                            final val = v.field(key);
                            return DataCell(
                              Text(val.isNotEmpty ? val : '—', style: const TextStyle(fontSize: 13)),
                              onTap: () => VehicleDrawer.open(context, existing: v),
                            );
                          }),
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

class _DocView extends StatelessWidget {
  final AppController c;
  final Widget subPills;
  const _DocView({required this.c, required this.subPills});

  Future<void> _addImages(BuildContext context, String vehId, String key, {bool multi = false}) async {
    if (multi) {
      final list = await ImageService.pickMultiple(maxSide: 1600, quality: 82);
      if (list.isEmpty) return;
      for (final bytes in list) {
        final id = c.addImageBytes(bytes);
        c.setVehicleImage(vehId, key, id);
      }
      if (context.mounted) showAppToast(context, 'تم حفظ الصور');
    } else {
      final bytes = await ImageService.pickSingle(maxWidth: 1600, quality: 82);
      if (bytes == null) return;
      final id = c.addImageBytes(bytes);
      c.setVehicleImage(vehId, key, id);
      if (context.mounted) showAppToast(context, 'تم حفظ الصور');
    }
  }

  Future<void> _exportRegPdf(BuildContext context, List<Vehicle> list) async {
    final valid = list
        .where((v) => c.imgUri(v.regFront).isNotEmpty || c.imgUri(v.regBack).isNotEmpty)
        .toList();
    if (valid.isEmpty) {
      showAppToast(context, 'لا توجد صور سنويات للتصدير');
      return;
    }
    final bytes = await PdfBuilder.registrationDocs(valid, c.imgUri);
    await PdfBuilder.printOrShare(bytes, 'السنويات_${todayIso()}.pdf');
  }

  @override
  Widget build(BuildContext context) {
    final p = c.palette;
    final list = c.vehicles;
    final selected = list.firstWhere(
      (v) => v.id == c.docVehicleId,
      orElse: () => list.isNotEmpty ? list.first : const Vehicle(id: ''),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(title: 'الآليات', subtitle: 'السنويات وصور الآلية'),
        subPills,
        const SizedBox(height: 14),
        if (list.isEmpty)
          const AppCard(child: EmptyState(emoji: '🚗', title: 'أضف آلية أولاً'))
        else ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('اختر الآلية', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.ink)),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: selected.id,
                  isExpanded: true,
                  items: list
                      .map((v) => DropdownMenuItem(value: v.id, child: Text(v.displayName)))
                      .toList(),
                  onChanged: (id) {
                    if (id != null) {
                      c.docVehicleId = id;
                      c.setVehSubTab('doc');
                    }
                  },
                ),
              ],
            ),
          ),
          if (!selected.isGen) ...[
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('صور السنوية', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.ink)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 14,
                    runSpacing: 14,
                    children: [
                      _regSlot(context, selected, 'regFront', 'الأمام', selected.regFront),
                      _regSlot(context, selected, 'regBack', 'الخلف', selected.regBack),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton(
                        onPressed: () => _exportRegPdf(context, [selected]),
                        child: const Text('تصدير سنوية هذه العجلة PDF'),
                      ),
                      OutlinedButton(
                        onPressed: () => _exportRegPdf(context, c.vehByKind('veh')),
                        child: const Text('تصدير كل السنويات PDF'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('صور الآلية', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.ink)),
                const SizedBox(height: 12),
                if (selected.photos.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.bd2, width: 1.5),
                    ),
                    child: Text('لا توجد صور', textAlign: TextAlign.center, style: TextStyle(color: p.mut)),
                  )
                else
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: List.generate(selected.photos.length, (i) {
                      final imgId = selected.photos[i];
                      final nm = '${selected.plate.isNotEmpty ? selected.plate : selected.genNo}_${i + 1}';
                      return _imgCard(context, selected.id, imgId, 'photos', 'صورة_$nm');
                    }),
                  ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _addImages(context, selected.id, 'photos', multi: true),
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: const Text('إضافة صور'),
                    ),
                    if (selected.photos.isNotEmpty)
                      OutlinedButton(
                        onPressed: () async {
                          final zipBytes = FileExportService.buildPhotosZip(
                            selected.photos.map(c.imgUri).toList(),
                          );
                          final nm = selected.plate.isNotEmpty ? selected.plate : selected.genNo;
                          await FileExportService.saveAndShare(
                            fileName: 'صور_$nm.zip',
                            bytes: zipBytes,
                            mimeType: 'application/zip',
                          );
                        },
                        child: const Text('حفظ كل الصور (ZIP)'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _regSlot(BuildContext context, Vehicle v, String key, String label, String imgId) {
    final p = c.palette;
    final nm = v.plate.isNotEmpty ? v.plate : v.genNo;
    return SizedBox(
      width: 260,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: p.ink)),
          const SizedBox(height: 6),
          if (imgId.isNotEmpty && c.imgBytes(imgId) != null)
            _imgCard(context, v.id, imgId, key, 'سنوية_${nm}_$label')
          else
            Container(
              width: 260,
              height: 160,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.bd2, width: 1.5),
              ),
              child: Text('لا توجد صورة', style: TextStyle(color: p.mut)),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _addImages(context, v.id, key),
            icon: const Icon(Icons.camera_alt_outlined, size: 18),
            label: Text(imgId.isNotEmpty ? 'تغيير الصورة' : 'إضافة صورة'),
          ),
        ],
      ),
    );
  }

  Widget _imgCard(BuildContext context, String vehId, String imgId, String key, String saveName) {
    final p = c.palette;
    final bytes = c.imgBytes(imgId);
    if (bytes == null) return const SizedBox.shrink();
    return SizedBox(
      width: 260,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => showLightbox(context, bytes),
            child: Container(
              width: 260,
              height: 170,
              decoration: BoxDecoration(
                color: p.bg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.bd),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                onPressed: () => FileExportService.saveAndShare(
                  fileName: '$saveName.jpg',
                  bytes: bytes,
                  mimeType: 'image/jpeg',
                ),
                icon: const Icon(Icons.download_outlined, size: 16),
                label: const Text('حفظ على الجهاز'),
              ),
              DoubleConfirmButton(
                label: 'حذف',
                confirmLabel: 'تأكيد الحذف',
                onConfirmed: () => c.removeVehicleImage(vehId, key, imgId),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
