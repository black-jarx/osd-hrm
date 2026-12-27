import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/formatters.dart';
import '../core/theme.dart';
import '../services/app_controller.dart';

/// إشعار Toast سريع أسفل الشاشة
void showAppToast(BuildContext context, String text) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(text, textAlign: TextAlign.center),
      duration: const Duration(milliseconds: 2300),
      width: 320,
    ),
  );
}

/// ترويسة الصفحة المطابقة لـ head()
class PageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;

  const PageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final titleSize = c.ui.density == 'compact'
        ? 19.0
        : c.ui.density == 'large'
            ? 26.0
            : 23.0;
    return Padding(
      padding: EdgeInsets.only(bottom: c.ui.density == 'compact' ? 14 : 22),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: titleSize,
                    fontWeight: FontWeight.w800,
                    color: p.ink,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 13.5, color: p.mut),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 12),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// بطاقة موحّدة مطابقة لـ .card
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final pad = c.ui.cardPadding;
    return Container(
      padding: padding ?? EdgeInsets.all(pad),
      decoration: c.palette.cardDecoration(c.ui, color: color),
      child: child,
    );
  }
}

/// بطاقة إحصائية KPI مطابقة لـ .tile
class StatTile extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const StatTile({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: p.cardRadius(c.ui),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: c.ui.density == 'compact' ? 13 : 18,
          vertical: c.ui.density == 'compact' ? 11 : 16,
        ),
        decoration: p.cardDecoration(c.ui),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: p.ink,
                      height: 1.25,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, color: p.mut),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// شارة نصية ملونة مطابقة لـ .chip
class StatusChip extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;

  const StatusChip({
    super.key,
    required this.text,
    required this.bg,
    required this.fg,
  });

  factory StatusChip.accent(AppPalette p, String text) =>
      StatusChip(text: text, bg: p.acs, fg: p.ac);

  factory StatusChip.ok(AppPalette p, String text) =>
      StatusChip(text: text, bg: p.okb, fg: p.ok);

  factory StatusChip.warn(AppPalette p, String text) =>
      StatusChip(text: text, bg: p.wnb, fg: p.wn);

  factory StatusChip.err(AppPalette p, String text) =>
      StatusChip(text: text, bg: p.erb, fg: p.er);

  factory StatusChip.muted(AppPalette p, String text) =>
      StatusChip(text: text, bg: p.bg, fg: p.mut);

  /// شارة حالة السنوية مطابقة لدالة chip(d)
  factory StatusChip.reg(AppPalette p, String? regExp) {
    final n = daysUntil(regExp);
    if (n == null) return StatusChip.muted(p, 'بدون تاريخ');
    if (n < 0) return StatusChip.err(p, 'منتهية');
    if (n <= 60) return StatusChip.warn(p, 'تنتهي خلال $n يوم');
    return StatusChip.ok(p, 'سارية');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

/// حقل البحث الموحّد مطابق لـ .sr
class SearchBox extends StatelessWidget {
  final String value;
  final String hint;
  final ValueChanged<String> onChanged;
  final double? maxWidth;

  const SearchBox({
    super.key,
    required this.value,
    required this.hint,
    required this.onChanged,
    this.maxWidth = 380,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppController>().palette;
    final box = TextFormField(
      key: ValueKey('sr_$hint'),
      initialValue: value,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(Icons.search, color: p.mut, size: 19),
        isDense: true,
      ),
    );
    if (maxWidth == null) return box;
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: 200, maxWidth: maxWidth!),
      child: box,
    );
  }
}

/// أزرار الفلترة الدائرية مطابقة لـ .pills
class FilterPills extends StatelessWidget {
  final List<List<String>> options; // [value, label]
  final String selected;
  final ValueChanged<String> onSelected;

  const FilterPills({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: options.map((opt) {
        final active = opt[0] == selected;
        return InkWell(
          onTap: () => onSelected(opt[0]),
          borderRadius: BorderRadius.circular(99),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
            decoration: BoxDecoration(
              color: active ? p.ac : p.sf,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: active ? p.ac : p.bd),
            ),
            child: Text(
              opt[1],
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: active ? p.onAc : p.mut,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// عنوان قسم فرعي داخل النماذج مطابق لـ .sec
class DrawerSectionTitle extends StatelessWidget {
  final String text;
  const DrawerSectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppController>().palette;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 18, bottom: 10),
      padding: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.bd)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: p.ac,
        ),
      ),
    );
  }
}

/// حالة فارغة مطابقة لـ .empty
class EmptyState extends StatelessWidget {
  final String emoji;
  final String title;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.emoji,
    required this.title,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppController>().palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 36)),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 12),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// زر حذف بتأكيد مزدوج (الضغطة الأولى تطلب التأكيد، الثانية تحذف)
class DoubleConfirmButton extends StatefulWidget {
  final String label;
  final String confirmLabel;
  final VoidCallback onConfirmed;

  const DoubleConfirmButton({
    super.key,
    this.label = 'حذف',
    this.confirmLabel = 'اضغط مرة أخرى للتأكيد',
    required this.onConfirmed,
  });

  @override
  State<DoubleConfirmButton> createState() => _DoubleConfirmButtonState();
}

class _DoubleConfirmButtonState extends State<DoubleConfirmButton> {
  bool _armed = false;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppController>().palette;
    return TextButton(
      onPressed: () {
        if (!_armed) {
          setState(() => _armed = true);
        } else {
          widget.onConfirmed();
        }
      },
      style: TextButton.styleFrom(
        backgroundColor: p.erb,
        foregroundColor: p.er,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(
        _armed ? widget.confirmLabel : widget.label,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );
  }
}

/// شريط عرض المجموع/النتيجة الملون مطابق لـ .tot
class SummaryBanner extends StatelessWidget {
  final String label;
  final String value;
  final Color? bg;
  final Color? fg;

  const SummaryBanner({
    super.key,
    required this.label,
    required this.value,
    this.bg,
    this.fg,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppController>().palette;
    final b = bg ?? p.okb;
    final f = fg ?? p.ok;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: b,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: f),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: f),
          ),
        ],
      ),
    );
  }
}

/// فتح نافذة جانبية (Drawer) على الشاشات الكبيرة أو BottomSheet على الموبايل
Future<T?> showSideDrawer<T>(BuildContext context, Widget child) {
  final isWide = MediaQuery.sizeOf(context).width > 700;
  if (isWide) {
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'close',
      barrierColor: const Color(0x610F172A),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (ctx, _, __) {
        return Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Material(
            color: Colors.transparent,
            child: SizedBox(
              width: 620,
              height: double.infinity,
              child: child,
            ),
          ),
        );
      },
      transitionBuilder: (ctx, anim, _, content) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(-0.08, 0),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
          child: FadeTransition(opacity: anim, child: content),
        );
      },
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => FractionallySizedBox(heightFactor: 0.94, child: child),
  );
}
