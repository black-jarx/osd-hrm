import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../services/app_controller.dart';
import '../screens/attendance_screen.dart';
import '../screens/deductions_screen.dart';
import '../screens/employees_screen.dart';
import '../screens/export_screen.dart';
import '../screens/home_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/vehicles_screen.dart';
import 'employee_drawer.dart';
import 'theme_panel.dart';
import 'vehicle_drawer.dart';

/// الهيكل الرئيسي للتطبيق: قائمة جانبية للحاسوب + شريط علوي وسفلي وزر إضافة للموبايل
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  Widget _buildScreen(String tab) {
    switch (tab) {
      case 'emp':
        return const EmployeesScreen();
      case 'veh':
        return const VehiclesScreen();
      case 'att':
        return const AttendanceScreen();
      case 'ded':
        return const DeductionsScreen();
      case 'exp':
        return const ExportScreen();
      case 'set':
        return const SettingsScreen();
      case 'home':
      default:
        return const HomeScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final p = c.palette;
    final isDesktop = MediaQuery.sizeOf(context).width > 900;
    final showFab = !isDesktop && (c.tab == 'emp' || (c.tab == 'veh' && c.vehSubTab != 'doc'));

    final content = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: c.ui.maxContentWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            isDesktop ? 32 : 14,
            isDesktop ? 26 : 14,
            isDesktop ? 32 : 14,
            isDesktop ? 48 : 96,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!isDesktop) _MobileTopBar(c: c, p: p),
              _buildScreen(c.tab),
            ],
          ),
        ),
      ),
    );

    if (isDesktop) {
      return Scaffold(
        backgroundColor: p.bg,
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DesktopSidebar(c: c, p: p),
            Expanded(
              child: SingleChildScrollView(child: content),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(child: content),
      ),
      floatingActionButton: showFab
          ? FloatingActionButton(
              onPressed: () {
                if (c.tab == 'emp') {
                  EmployeeDrawer.open(context);
                } else {
                  VehicleDrawer.open(context, isGen: c.vehSubTab == 'gen');
                }
              },
              backgroundColor: p.ac,
              foregroundColor: p.onAc,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: const Icon(Icons.add, size: 28),
            )
          : null,
      bottomNavigationBar: _MobileBottomNav(c: c, p: p),
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  final AppController c;
  final AppPalette p;
  const _DesktopSidebar({required this.c, required this.p});

  @override
  Widget build(BuildContext context) {
    final collapsed = c.ui.sidebarCollapsed;
    final contrast = c.ui.nav == 'contrast';
    final sideBg = contrast ? const Color(0xFF111827) : p.sf;
    final sideBd = contrast ? const Color(0xFF1F2937) : p.bd;
    final sideInk = contrast ? const Color(0xFFF8FAFC) : p.ink;
    final sideMut = contrast ? const Color(0xFFCBD5E1) : p.mut;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: collapsed ? 72 : 236,
      decoration: BoxDecoration(
        color: sideBg,
        border: BorderDirectional(end: BorderSide(color: sideBd)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      child: Column(
        children: [
          if (collapsed) ...[
            _LogoBox(color: p.ac),
            const SizedBox(height: 8),
            IconButton(
              onPressed: c.toggleSidebarCollapsed,
              tooltip: 'توسيع القائمة',
              icon: Icon(Icons.chevron_left, color: sideMut, size: 20),
            ),
          ] else
            Row(
              children: [
                _LogoBox(color: p.ac),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HR APP',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: sideInk),
                      ),
                      Text(
                        'إدارة الموارد البشرية',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: sideMut),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: c.toggleSidebarCollapsed,
                  tooltip: 'طي القائمة',
                  icon: Icon(Icons.chevron_right, color: sideMut, size: 20),
                ),
              ],
            ),
          const SizedBox(height: 18),
          Expanded(
            child: ListView(
              children: kNavTabs.map((t) {
                final on = c.tab == t.key;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: InkWell(
                    onTap: () => c.goTab(t.key),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      height: 44,
                      padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 12),
                      decoration: BoxDecoration(
                        color: on ? p.ac : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment:
                            collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                        children: [
                          Icon(
                            t.icon,
                            size: 20,
                            color: on ? p.onAc : sideMut,
                          ),
                          if (!collapsed) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                t.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: on ? FontWeight.w700 : FontWeight.w600,
                                  color: on ? p.onAc : sideMut,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => ThemePanel.open(context),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: collapsed ? 8 : 11, vertical: 9),
              decoration: BoxDecoration(
                color: contrast ? const Color(0xFF1F2937) : p.sf,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: contrast ? const Color(0xFF334155) : p.bd),
              ),
              child: Row(
                mainAxisAlignment:
                    collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                children: [
                  Icon(Icons.palette_outlined, size: 18, color: sideInk),
                  if (!collapsed) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'تخصيص المظهر',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: sideInk),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          _SyncBadge(c: c, p: p, collapsed: collapsed, contrast: contrast),
        ],
      ),
    );
  }
}

class _MobileTopBar extends StatelessWidget {
  final AppController c;
  final AppPalette p;
  const _MobileTopBar({required this.c, required this.p});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          _LogoBox(color: p.ac, size: 34),
          const SizedBox(width: 10),
          Text(
            'HR APP',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.ink),
          ),
          const Spacer(),
          IconButton(
            onPressed: () => ThemePanel.open(context),
            style: IconButton.styleFrom(
              backgroundColor: p.sf,
              side: BorderSide(color: p.bd),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: Icon(Icons.palette_outlined, size: 19, color: p.ink),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: _SyncBadge(c: c, p: p, collapsed: false, contrast: false, compact: true),
          ),
        ],
      ),
    );
  }
}

class _MobileBottomNav extends StatelessWidget {
  final AppController c;
  final AppPalette p;
  const _MobileBottomNav({required this.c, required this.p});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: p.sf,
        border: Border(top: BorderSide(color: p.bd)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Row(
            children: kNavTabs.map((t) {
              final on = c.tab == t.key;
              return Expanded(
                child: InkWell(
                  onTap: () => c.goTab(t.key),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: on ? p.acs : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(t.icon, size: 19, color: on ? p.ac : p.mut),
                        const SizedBox(height: 2),
                        Text(
                          t.key == 'exp' ? 'تصدير' : t.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: on ? FontWeight.w700 : FontWeight.w600,
                            color: on ? p.ac : p.mut,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class _LogoBox extends StatelessWidget {
  final Color color;
  final double size;
  const _LogoBox({required this.color, this.size = 36});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(Icons.people_outline, color: Colors.white, size: size * 0.58),
    );
  }
}

class _SyncBadge extends StatelessWidget {
  final AppController c;
  final AppPalette p;
  final bool collapsed;
  final bool contrast;
  final bool compact;

  const _SyncBadge({
    required this.c,
    required this.p,
    required this.collapsed,
    required this.contrast,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final warn = c.syncNeedsAttention;
    final bg = contrast
        ? (warn ? const Color(0xFF352408) : const Color(0xFF0D2B20))
        : (warn ? p.wnb : p.okb);
    final fg = contrast
        ? (warn ? const Color(0xFFFCD34D) : const Color(0xFF6EE7B7))
        : (warn ? p.wn : p.ok);
    final bd = warn ? fg.withOpacity(0.3) : p.bd;

    return InkWell(
      onTap: () => c.goTab('set'),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: collapsed ? 6 : (compact ? 8 : 11),
          vertical: compact ? 6 : 8,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: bd),
        ),
        child: Row(
          mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
          mainAxisAlignment:
              collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
          children: [
            if (!compact) Icon(warn ? Icons.warning_amber_rounded : Icons.check, size: 17, color: fg),
            if (!collapsed) ...[
              if (!compact) const SizedBox(width: 7),
              Flexible(
                child: Text(
                  c.syncStatusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 11 : 12,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
