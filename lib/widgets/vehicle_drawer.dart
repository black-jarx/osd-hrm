import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/formatters.dart';
import '../models/vehicle.dart';
import '../services/app_controller.dart';
import '../services/image_service.dart';
import 'common_widgets.dart';
import 'lightbox.dart';

/// نافذة إضافة / تعديل عجلة أو مولدة مطابقة 1:1 لـ openM('veh', id)
class VehicleDrawer extends StatefulWidget {
  final Vehicle? existing;
  final bool isGen;
  const VehicleDrawer({super.key, this.existing, this.isGen = false});

  static Future<void> open(
    BuildContext context, {
    Vehicle? existing,
    bool isGen = false,
  }) {
    return showSideDrawer(
      context,
      VehicleDrawer(existing: existing, isGen: existing?.isGen ?? isGen),
    );
  }

  @override
  State<VehicleDrawer> createState() => _VehicleDrawerState();
}

class _VehicleDrawerState extends State<VehicleDrawer> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _ctrl = {};
  late List<String> _photos;
  final List<String> _addedAssets = [];
  final List<String> _removedAssets = [];
  bool _saved = false;

  static const List<String> _allKeys = [
    'plate', 'numType', 'letter', 'model', 'numOwner',
    'type', 'owner', 'chassis', 'regExp', 'loadReg', 'loadReal',
    'skip', 'regInfo', 'realState', 'gps', 'duty', 'complex',
    'genNo', 'notes',
  ];

  @override
  void initState() {
    super.initState();
    final v = widget.existing;
    for (final k in _allKeys) {
      _ctrl[k] = TextEditingController(text: v?.field(k) ?? '');
    }
    _photos = [...(v?.photos ?? const [])];
  }

  @override
  void dispose() {
    if (!_saved) {
      final c = context.read<AppController>();
      for (final id in _addedAssets) {
        c.deleteImageAsset(id);
      }
    }
    for (final ctrl in _ctrl.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(String key) async {
    final ctrl = _ctrl[key]!;
    final init = isIsoDate(ctrl.text) ? dObj(ctrl.text) : DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(1990),
      lastDate: DateTime(2060),
    );
    if (picked != null) {
      setState(() => ctrl.text = dIso(picked));
    }
  }

  Future<void> _addGalleryPhotos() async {
    final list = await ImageService.pickMultiple(maxSide: 1100, quality: 75);
    if (list.isEmpty || !mounted) return;
    final c = context.read<AppController>();
    for (final bytes in list) {
      final id = c.addImageBytes(bytes);
      _addedAssets.add(id);
      _photos.add(id);
    }
    setState(() {});
  }

  void _removeGalleryPhoto(int index) {
    final c = context.read<AppController>();
    final id = _photos.removeAt(index);
    if (_addedAssets.contains(id)) {
      _addedAssets.remove(id);
      c.deleteImageAsset(id);
    } else {
      _removedAssets.add(id);
    }
    setState(() {});
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final c = context.read<AppController>();
    final e = widget.existing;
    final updated = Vehicle(
      id: e?.id ?? '',
      kind: widget.isGen ? 'gen' : 'veh',
      ord: e?.ord ?? 999999,
      plate: _ctrl['plate']!.text.trim(),
      numType: _ctrl['numType']!.text.trim(),
      letter: _ctrl['letter']!.text.trim(),
      model: _ctrl['model']!.text.trim(),
      numOwner: _ctrl['numOwner']!.text.trim(),
      type: _ctrl['type']!.text.trim(),
      owner: _ctrl['owner']!.text.trim(),
      chassis: _ctrl['chassis']!.text.trim(),
      regExp: _ctrl['regExp']!.text.trim(),
      loadReg: _ctrl['loadReg']!.text.trim(),
      loadReal: _ctrl['loadReal']!.text.trim(),
      skip: _ctrl['skip']!.text.trim(),
      regInfo: _ctrl['regInfo']!.text.trim(),
      realState: _ctrl['realState']!.text.trim(),
      gps: _ctrl['gps']!.text.trim(),
      duty: _ctrl['duty']!.text.trim(),
      complex: _ctrl['complex']!.text.trim(),
      genNo: _ctrl['genNo']!.text.trim(),
      notes: _ctrl['notes']!.text.trim(),
      regFront: e?.regFront ?? '',
      regBack: e?.regBack ?? '',
      photos: _photos,
      driver: e?.driver ?? '',
      regStart: e?.regStart ?? '',
      tireDate: e?.tireDate ?? '',
      tireF: e?.tireF ?? '',
      tireR: e?.tireR ?? '',
      ct: e?.ct ?? 0,
    );
    c.saveVehicle(updated, isNew: e == null, deleteAssets: _removedAssets);
    _saved = true;
    Navigator.of(context).pop();
    showAppToast(context, 'تم الحفظ ✓');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final isEdit = widget.existing != null;
    final title = isEdit
        ? widget.existing!.title
        : (widget.isGen ? 'مولدة جديدة' : 'عجلة جديدة');

    return Container(
      decoration: BoxDecoration(
        color: p.sf,
        border: BorderDirectional(start: BorderSide(color: p.bd)),
      ),
      child: Form(
        key: _formKey,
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
                        Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.ink)),
                        Text(
                          isEdit ? 'تعديل البيانات' : 'أدخل البيانات ثم اضغط حفظ',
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
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.isGen) ...[
                      const DrawerSectionTitle('بيانات المولدة'),
                      _pair(
                        _field('genNo', 'رقم المولدة', required: true),
                        _field('type', 'نوع المولدة', required: true),
                      ),
                      const SizedBox(height: 12),
                      _field('chassis', 'رقم الشاصي', required: true),
                    ] else ...[
                      const DrawerSectionTitle('بيانات الرقم'),
                      _pair(
                        _field('plate', 'رقم العجلة'),
                        _autoField(c, 'numType', 'نوع الرقم'),
                      ),
                      const SizedBox(height: 12),
                      _pair(
                        _field('letter', 'الحرف'),
                        _field('model', 'موديل'),
                      ),
                      const SizedBox(height: 12),
                      _autoField(c, 'numOwner', 'عائدية الرقم'),
                      const DrawerSectionTitle('بيانات العجلة'),
                      _field('type', 'نوع العجلة', required: true),
                      const SizedBox(height: 12),
                      _field('owner', 'العائدية'),
                      const SizedBox(height: 12),
                      _field('chassis', 'رقم الشاصي'),
                      const DrawerSectionTitle('السنوية والحمولة'),
                      _pair(
                        _dateField('regExp', 'نفاذ السنوية'),
                        _field('loadReg', 'الحمولة بالسنوية'),
                      ),
                      const SizedBox(height: 12),
                      _pair(
                        _field('loadReal', 'الحمولة واقع حال'),
                        _field('skip', 'عدد سكيب'),
                      ),
                      const SizedBox(height: 12),
                      _field('regInfo', 'معلومات العجلة في السنوية'),
                      const DrawerSectionTitle('التشغيل'),
                      _autoField(c, 'realState', 'واقع حال العجلة'),
                      const SizedBox(height: 12),
                      _pair(
                        _autoField(c, 'gps', 'GPS'),
                        _field('duty', 'مهام العجلة'),
                      ),
                      const SizedBox(height: 12),
                      _autoField(c, 'complex', 'المجمع'),
                      const DrawerSectionTitle('ملاحظات'),
                      _field('notes', 'الملاحظات', maxLines: 3),
                    ],
                    const DrawerSectionTitle('الصور والمستمسكات'),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ...List.generate(_photos.length, (i) {
                          final id = _photos[i];
                          final b = c.imgBytes(id);
                          return Stack(
                            children: [
                              GestureDetector(
                                onTap: b != null ? () => showLightbox(context, b) : null,
                                child: Container(
                                  width: 100,
                                  height: 100,
                                  decoration: BoxDecoration(
                                    color: p.bg,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: p.bd),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: b != null ? Image.memory(b, fit: BoxFit.cover) : null,
                                ),
                              ),
                              Positioned(
                                top: 4,
                                left: 4,
                                child: InkWell(
                                  onTap: () => _removeGalleryPhoto(i),
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: const Icon(Icons.close, size: 14, color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }),
                        InkWell(
                          onTap: _addGalleryPhotos,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: p.bd2, width: 1.5),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add, color: p.ac, size: 22),
                                const SizedBox(height: 2),
                                Text(
                                  'إضافة صور',
                                  style: TextStyle(fontSize: 12, color: p.ac, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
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
                    if (isEdit)
                      DoubleConfirmButton(
                        onConfirmed: () {
                          _saved = true;
                          c.deleteVehicle(widget.existing!.id, extraAssets: _addedAssets);
                          Navigator.of(context).pop();
                          showAppToast(context, 'تم الحذف');
                        },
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
      ),
    );
  }

  Widget _field(String key, String label, {bool required = false, int maxLines = 1}) {
    final p = context.read<AppController>().palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.mut)),
        ),
        TextFormField(
          controller: _ctrl[key],
          maxLines: maxLines,
          validator: required
              ? (v) => (v == null || v.trim().isEmpty) ? 'هذا الحقل مطلوب' : null
              : null,
        ),
      ],
    );
  }

  Widget _dateField(String key, String label) {
    final p = context.read<AppController>().palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.mut)),
        ),
        TextFormField(
          controller: _ctrl[key],
          readOnly: true,
          onTap: () => _pickDate(key),
          decoration: const InputDecoration(
            suffixIcon: Icon(Icons.calendar_today_outlined, size: 17),
          ),
        ),
      ],
    );
  }

  Widget _autoField(AppController c, String key, String label) {
    final p = c.palette;
    final options = c.vehSuggestions(key);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.mut)),
        ),
        TextFormField(
          controller: _ctrl[key],
          decoration: InputDecoration(
            suffixIcon: options.isNotEmpty
                ? PopupMenuButton<String>(
                    tooltip: 'اقتراحات',
                    icon: Icon(Icons.arrow_drop_down, color: p.mut),
                    onSelected: (v) => setState(() => _ctrl[key]!.text = v),
                    itemBuilder: (_) => options
                        .map((o) => PopupMenuItem(value: o, child: Text(o)))
                        .toList(),
                  )
                : null,
          ),
        ),
      ],
    );
  }

  Widget _pair(Widget a, Widget b) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: a),
          const SizedBox(width: 12),
          Expanded(child: b),
        ],
      );
}
