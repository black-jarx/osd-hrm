import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../models/attendance.dart';
import '../models/employee.dart';
import '../services/app_controller.dart';
import '../services/image_service.dart';
import 'common_widgets.dart';
import 'lightbox.dart';

/// نافذة إضافة / تعديل موظف مطابقة 1:1 لـ openM('emp', id)
class EmployeeDrawer extends StatefulWidget {
  final Employee? existing;
  const EmployeeDrawer({super.key, this.existing});

  static Future<void> open(BuildContext context, {Employee? existing}) {
    return showSideDrawer(context, EmployeeDrawer(existing: existing));
  }

  @override
  State<EmployeeDrawer> createState() => _EmployeeDrawerState();
}

class _EmployeeDrawerState extends State<EmployeeDrawer> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name;
  late TextEditingController _fp;
  late TextEditingController _phone;
  late TextEditingController _spec;
  late TextEditingController _start;
  late TextEditingController _nom;
  late TextEditingController _allow;
  late TextEditingController _allowDate;
  late TextEditingController _bonus;
  late TextEditingController _bonusNote;
  late TextEditingController _notes;

  late String _cc;
  late String _dept;
  late String _shift;
  late bool _allowNone;
  late bool _ss;
  late String _photo;
  late List<String> _photos;

  final List<String> _addedAssets = [];
  final List<String> _removedAssets = [];
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final c = context.read<AppController>();
    final e = widget.existing;
    final curP = AttPeriod.current();
    final br = e != null ? c.bRec(curP, e.id) : null;

    _name = TextEditingController(text: e?.name ?? '');
    _fp = TextEditingController(text: e?.fp ?? '');
    _phone = TextEditingController(text: e?.phone ?? '');
    _spec = TextEditingController(text: e?.spec ?? '');
    _start = TextEditingController(text: e?.start ?? todayIso());
    _nom = TextEditingController(text: e != null ? '${e.nom}' : '');
    _allow = TextEditingController(text: e != null ? '${e.allow}' : '');
    _allowNone = e?.allowDate == 'لا يوجد';
    _allowDate = TextEditingController(
      text: isIsoDate(e?.allowDate) ? e!.allowDate : '',
    );
    _bonus = TextEditingController(
      text: (br != null && br.amt > 0) ? '${br.amt}' : '',
    );
    _bonusNote = TextEditingController(text: br?.note ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');

    _cc = (e != null && kCostCenters.contains(e.cc)) ? e.cc : kCostCenters.first;
    _dept = (e != null && kDepartments.contains(e.dept)) ? e.dept : kDepartments.first;
    _shift = (e != null && kShifts.contains(e.shift)) ? e.shift : kShifts.first;
    _ss = e?.ss ?? false;
    _photo = e?.photo ?? '';
    _photos = [...(e?.photos ?? const [])];
  }

  @override
  void dispose() {
    if (!_saved) {
      final c = context.read<AppController>();
      for (final id in _addedAssets) {
        c.deleteImageAsset(id);
      }
    }
    _name.dispose();
    _fp.dispose();
    _phone.dispose();
    _spec.dispose();
    _start.dispose();
    _nom.dispose();
    _allow.dispose();
    _allowDate.dispose();
    _bonus.dispose();
    _bonusNote.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController ctrl) async {
    final init = isIsoDate(ctrl.text) ? dObj(ctrl.text) : DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(1990),
      lastDate: DateTime(2050),
    );
    if (picked != null) {
      setState(() => ctrl.text = dIso(picked));
    }
  }

  Future<void> _pickProfilePhoto() async {
    final bytes = await ImageService.pickSingle(maxWidth: 420, quality: 80);
    if (bytes == null || !mounted) return;
    final c = context.read<AppController>();
    final id = c.addImageBytes(bytes);
    if (_photo.isNotEmpty) {
      if (_addedAssets.contains(_photo)) {
        _addedAssets.remove(_photo);
        c.deleteImageAsset(_photo);
      } else {
        _removedAssets.add(_photo);
      }
    }
    _addedAssets.add(id);
    setState(() => _photo = id);
  }

  void _removeProfilePhoto() {
    if (_photo.isEmpty) return;
    final c = context.read<AppController>();
    if (_addedAssets.contains(_photo)) {
      _addedAssets.remove(_photo);
      c.deleteImageAsset(_photo);
    } else {
      _removedAssets.add(_photo);
    }
    setState(() => _photo = '');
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
    final nom = num.tryParse(_nom.text.trim()) ?? 0;
    final allow = num.tryParse(_allow.text.trim()) ?? 0;
    final bonus = num.tryParse(_bonus.text.trim()) ?? 0;

    final updated = Employee(
      id: e?.id ?? '',
      ord: e?.ord ?? 999999,
      name: _name.text.trim(),
      fp: _fp.text.trim(),
      phone: _phone.text.trim(),
      cc: _cc,
      dept: _dept,
      spec: _spec.text.trim(),
      start: _start.text.trim(),
      shift: _shift,
      nom: nom,
      allow: allow,
      allowDate: _allowNone ? 'لا يوجد' : _allowDate.text.trim(),
      ss: _ss,
      notes: _notes.text.trim(),
      photo: _photo,
      photos: _photos,
      ct: e?.ct ?? 0,
    );

    c.saveEmployee(
      updated,
      isNew: e == null,
      bonusAmt: bonus,
      bonusNote: _bonusNote.text.trim(),
      deleteAssets: _removedAssets,
    );
    _saved = true;
    Navigator.of(context).pop();
    showAppToast(context, 'تم الحفظ ✓');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final isEdit = widget.existing != null;
    final curP = AttPeriod.current();

    final base = (num.tryParse(_nom.text.trim()) ?? 0) +
        (num.tryParse(_allow.text.trim()) ?? 0);
    final bn = num.tryParse(_bonus.text.trim()) ?? 0;
    final ssCut = _ss ? c.cfg.ssAmt : 0;
    final totalParts = ['مجموع الراتب'];
    if (bn > 0) totalParts.add('+ الإضافي');
    if (ssCut > 0) totalParts.add('- الضمان');

    final pfBytes = _photo.isNotEmpty ? c.imgBytes(_photo) : null;

    return Container(
      decoration: BoxDecoration(
        color: p.sf,
        border: BorderDirectional(start: BorderSide(color: p.bd)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            // Header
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
                          isEdit ? widget.existing!.name : 'موظف جديد',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.ink),
                        ),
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
            // Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Profile Photo
                    Row(
                      children: [
                        GestureDetector(
                          onTap: pfBytes != null ? () => showLightbox(context, pfBytes) : null,
                          child: Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              color: p.acs,
                              shape: BoxShape.circle,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: pfBytes != null
                                ? Image.memory(pfBytes, fit: BoxFit.cover)
                                : Icon(Icons.camera_alt_outlined, color: p.ac, size: 30),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _pickProfilePhoto,
                              icon: const Icon(Icons.camera_alt_outlined, size: 18),
                              label: const Text('صورة شخصية'),
                            ),
                            if (_photo.isNotEmpty)
                              TextButton(
                                onPressed: _removeProfilePhoto,
                                style: TextButton.styleFrom(
                                  backgroundColor: p.erb,
                                  foregroundColor: p.er,
                                ),
                                child: const Text('إزالة'),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const DrawerSectionTitle('البيانات الأساسية'),
                    _label('الاسم الكامل *'),
                    TextFormField(
                      controller: _name,
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'يرجى إدخال الاسم' : null,
                    ),
                    const SizedBox(height: 12),
                    _pair(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('كود البصمة'),
                          TextFormField(controller: _fp),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('رقم الهاتف'),
                          TextFormField(
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _pair(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('مركز الكلفة'),
                          DropdownButtonFormField<String>(
                            value: _cc,
                            isExpanded: true,
                            items: kCostCenters
                                .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                                .toList(),
                            onChanged: (v) => setState(() => _cc = v ?? _cc),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('القسم'),
                          DropdownButtonFormField<String>(
                            value: _dept,
                            isExpanded: true,
                            items: kDepartments
                                .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                                .toList(),
                            onChanged: (v) => setState(() => _dept = v ?? _dept),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _pair(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('الاختصاص'),
                          TextFormField(controller: _spec),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('تاريخ المباشرة'),
                          TextFormField(
                            controller: _start,
                            readOnly: true,
                            onTap: () => _pickDate(_start),
                            decoration: const InputDecoration(
                              suffixIcon: Icon(Icons.calendar_today_outlined, size: 17),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _label('الشفت'),
                    DropdownButtonFormField<String>(
                      value: _shift,
                      isExpanded: true,
                      items: kShifts
                          .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                          .toList(),
                      onChanged: (v) => setState(() => _shift = v ?? _shift),
                    ),
                    const DrawerSectionTitle('الراتب (د.ع)'),
                    _pair(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('الراتب الاسمي'),
                          TextFormField(
                            controller: _nom,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('المخصصات'),
                          TextFormField(
                            controller: _allow,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _label('تاريخ آخر زيادة للمخصصات'),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _allowDate,
                            readOnly: true,
                            enabled: !_allowNone,
                            onTap: _allowNone ? null : () => _pickDate(_allowDate),
                            decoration: const InputDecoration(
                              suffixIcon: Icon(Icons.calendar_today_outlined, size: 17),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        InkWell(
                          onTap: () => setState(() {
                            _allowNone = !_allowNone;
                            if (_allowNone) _allowDate.clear();
                          }),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Checkbox(
                                value: _allowNone,
                                onChanged: (v) => setState(() {
                                  _allowNone = v ?? false;
                                  if (_allowNone) _allowDate.clear();
                                }),
                              ),
                              Text('لا يوجد', style: TextStyle(fontWeight: FontWeight.w600, color: p.ink)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.ok.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: p.ok, style: BorderStyle.solid),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('اضافي الشهر السابق (للدورة الحالية) — دورة ${curP.name}'),
                          TextFormField(
                            controller: _bonus,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(hintText: '0'),
                          ),
                          const SizedBox(height: 8),
                          _label('ملاحظة / سبب الإضافي (اختياري)'),
                          TextFormField(
                            controller: _bonusNote,
                            decoration: const InputDecoration(
                              hintText: 'مثال: ساعات عمل إضافية في الشهر السابق…',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () => setState(() => _ss = !_ss),
                      borderRadius: BorderRadius.circular(13),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: p.bg,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: p.bd, width: 1.5),
                        ),
                        child: Row(
                          children: [
                            Checkbox(
                              value: _ss,
                              onChanged: (v) => setState(() => _ss = v ?? false),
                            ),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    color: p.ink,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5,
                                    fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                                  ),
                                  children: [
                                    const TextSpan(text: 'مشمول بالضمان الاجتماعي '),
                                    TextSpan(
                                      text: '(استقطاع ${money(c.cfg.ssAmt)} شهرياً)',
                                      style: TextStyle(color: p.mut, fontWeight: FontWeight.w400),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SummaryBanner(
                      label: totalParts.join(' '),
                      value: money(base + bn - ssCut),
                    ),
                    const DrawerSectionTitle('ملاحظات'),
                    TextFormField(
                      controller: _notes,
                      maxLines: 3,
                      decoration: const InputDecoration(hintText: 'أي ملاحظات إضافية…'),
                    ),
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
                                  child: b != null
                                      ? Image.memory(b, fit: BoxFit.cover)
                                      : const SizedBox.shrink(),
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
            // Footer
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
                          c.deleteEmployee(widget.existing!.id, extraAssets: _addedAssets);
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

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: context.read<AppController>().palette.mut,
          ),
        ),
      );

  Widget _pair(Widget a, Widget b) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: a),
          const SizedBox(width: 12),
          Expanded(child: b),
        ],
      );
}
