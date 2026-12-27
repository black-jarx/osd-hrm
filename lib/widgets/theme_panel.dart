import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../services/app_controller.dart';
import 'common_widgets.dart';

/// لوحة تخصيص المظهر المطابقة لـ openThemePanel()
class ThemePanel extends StatelessWidget {
  const ThemePanel({super.key});

  static Future<void> open(BuildContext context) {
    return showSideDrawer(context, const ThemePanel());
  }

  static const List<Color> _presetAccents = [
    Color(0xFF2563EB),
    Color(0xFF0F7A55),
    Color(0xFF9F1D45),
    Color(0xFF9A5B13),
    Color(0xFF7C3AED),
    Color(0xFF0E7490),
    Color(0xFFDC2626),
    Color(0xFF334155),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final ui = c.ui;
    final sysDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;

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
                        'تخصيص المظهر — HR APP',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.ink),
                      ),
                      Text(
                        'اختر اللون وحجم الخط',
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
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DrawerSectionTitle('الألوان'),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 3.1,
                    children: kThemeOptions.map((t) {
                      final active = ui.theme == t.key;
                      return InkWell(
                        onTap: () => c.updateUi(
                          (cur) => cur.copyWith(theme: t.key, accentHex: ''),
                        ),
                        borderRadius: BorderRadius.circular(11),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: active ? p.acs : p.sf,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: active ? p.ac : p.bd,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.black12),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [t.swatchPrimary, t.swatchBg],
                                    stops: const [0.5, 0.5],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  t.label,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: active ? p.ac : p.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: p.sf,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.bd),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'لون تمييز مخصص (أزرار وعناوين)',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.ink),
                            ),
                            if (ui.accentHex.isNotEmpty)
                              TextButton(
                                onPressed: () => c.updateUi((cur) => cur.copyWith(accentHex: '')),
                                child: const Text('افتراضي'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _presetAccents.map((col) {
                            final hex = AppPalette.colorToHex(col);
                            final on = ui.accentHex.toLowerCase() == hex.toLowerCase();
                            return InkWell(
                              onTap: () => c.updateUi((cur) => cur.copyWith(accentHex: hex)),
                              borderRadius: BorderRadius.circular(99),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: col,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: p.sf, width: 2),
                                  boxShadow: [
                                    BoxShadow(
                                      color: on ? p.ac : p.bd2,
                                      spreadRadius: on ? 2 : 1,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const DrawerSectionTitle('كثافة العرض وحجم الخط'),
                  _optRow(c, p, kDensities, ui.density, (v) {
                    c.updateUi((cur) => cur.copyWith(density: v));
                  }),
                  const DrawerSectionTitle('نوع الخط'),
                  _optGrid(c, p, kFonts, ui.font, (v) {
                    c.updateUi((cur) => cur.copyWith(font: v));
                  }),
                  const SizedBox(height: 10),
                  _toggleRow(
                    p,
                    'حدود حادة ومظللة للمربعات',
                    ui.sharp,
                    (v) => c.updateUi((cur) => cur.copyWith(sharp: v)),
                  ),
                  const SizedBox(height: 8),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(
                      'خيارات إضافية',
                      style: TextStyle(fontWeight: FontWeight.w700, color: p.ac, fontSize: 14),
                    ),
                    children: [
                      const DrawerSectionTitle('شكل القائمة الجانبية'),
                      _optRow(c, p, kNavStyles, ui.nav, (v) {
                        c.updateUi((cur) => cur.copyWith(
                              nav: v,
                              sidebarCollapsed: v == 'slim',
                            ));
                      }),
                      const DrawerSectionTitle('عرض الصفحة'),
                      _optRow(c, p, kWidths, ui.width, (v) {
                        c.updateUi((cur) => cur.copyWith(width: v));
                      }),
                      const DrawerSectionTitle('خيارات الجداول والبطاقات'),
                      _toggleRow(
                        p,
                        'تلوين صفوف الجداول بالتناوب (أسهل للقراءة)',
                        ui.striped,
                        (v) => c.updateUi((cur) => cur.copyWith(striped: v)),
                      ),
                      const SizedBox(height: 8),
                      _toggleRow(
                        p,
                        'إظهار الظل الخفيف أسفل البطاقات',
                        ui.shadow,
                        (v) => c.updateUi((cur) => cur.copyWith(shadow: v)),
                      ),
                      const SizedBox(height: 8),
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
            child: Row(
              children: [
                OutlinedButton(
                  onPressed: () {
                    c.resetUi(systemDark: sysDark);
                    showAppToast(context, 'تمت إعادة المظهر للافتراضي');
                  },
                  child: const Text('إعادة الافتراضي'),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('تم'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _optRow(
    AppController c,
    AppPalette p,
    List<List<String>> items,
    String current,
    ValueChanged<String> onPick,
  ) {
    return Row(
      children: items.map((x) {
        final on = current == x[0];
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: InkWell(
              onTap: () => onPick(x[0]),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                decoration: BoxDecoration(
                  color: on ? p.acs : p.sf,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: on ? p.ac : p.bd, width: 1.5),
                ),
                child: Column(
                  children: [
                    Text(
                      x[1],
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: on ? p.ac : p.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      x[2],
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10.5, color: on ? p.ac : p.mut),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _optGrid(
    AppController c,
    AppPalette p,
    List<List<String>> items,
    String current,
    ValueChanged<String> onPick,
  ) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.65,
      children: items.map((x) {
        final on = current == x[0];
        return InkWell(
          onTap: () => onPick(x[0]),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: on ? p.acs : p.sf,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: on ? p.ac : p.bd, width: 1.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  x[1],
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: on ? p.ac : p.ink,
                  ),
                ),
                Text(
                  x[2],
                  style: TextStyle(fontSize: 10.5, color: on ? p.ac : p.mut),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _toggleRow(
    AppPalette p,
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: p.sf,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.bd),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.ink),
              ),
            ),
            Checkbox(value: value, onChanged: (v) => onChanged(v ?? false)),
          ],
        ),
      ),
    );
  }
}
