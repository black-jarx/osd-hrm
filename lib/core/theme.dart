import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// تفضيلات المظهر المخزّنة محلياً
class UiPrefs {
  final String theme; // light, emerald, burgundy, sand, dark, midnight
  final String nav; // match, contrast, slim
  final String density; // comfortable, compact, large
  final String width; // normal, wide, full
  final String font; // cairo, tajawal, almarai, plex, kufi, naskh, system
  final bool sharp;
  final bool striped;
  final bool shadow;
  final String accentHex; // empty = default theme accent
  final bool sidebarCollapsed;

  const UiPrefs({
    this.theme = 'light',
    this.nav = 'match',
    this.density = 'comfortable',
    this.width = 'wide',
    this.font = 'cairo',
    this.sharp = false,
    this.striped = true,
    this.shadow = true,
    this.accentHex = '',
    this.sidebarCollapsed = false,
  });

  UiPrefs copyWith({
    String? theme,
    String? nav,
    String? density,
    String? width,
    String? font,
    bool? sharp,
    bool? striped,
    bool? shadow,
    String? accentHex,
    bool? sidebarCollapsed,
  }) {
    return UiPrefs(
      theme: theme ?? this.theme,
      nav: nav ?? this.nav,
      density: density ?? this.density,
      width: width ?? this.width,
      font: font ?? this.font,
      sharp: sharp ?? this.sharp,
      striped: striped ?? this.striped,
      shadow: shadow ?? this.shadow,
      accentHex: accentHex ?? this.accentHex,
      sidebarCollapsed: sidebarCollapsed ?? this.sidebarCollapsed,
    );
  }

  static String normalizeTheme(String? t) {
    switch (t) {
      case 'gray':
      case 'ocean':
        return 'light';
      case 'slate_dark':
      case 'carbon':
        return 'dark';
      case 'emerald':
      case 'burgundy':
      case 'sand':
      case 'dark':
      case 'midnight':
      case 'light':
        return t!;
      default:
        return 'light';
    }
  }

  double get maxContentWidth {
    switch (width) {
      case 'normal':
        return 1160;
      case 'full':
        return double.infinity;
      case 'wide':
      default:
        return 1440;
    }
  }

  double get bodyFontSize {
    switch (density) {
      case 'compact':
        return 13;
      case 'large':
        return 16;
      case 'comfortable':
      default:
        return 14.5;
    }
  }

  double get cardPadding {
    switch (density) {
      case 'compact':
        return 13;
      case 'large':
        return 22;
      case 'comfortable':
      default:
        return 20;
    }
  }

  double get rowPaddingV {
    switch (density) {
      case 'compact':
        return 7;
      case 'large':
        return 15;
      case 'comfortable':
      default:
        return 12;
    }
  }
}

/// لوحة الألوان المطابقة لـ CSS variables في index-2.html
class AppPalette {
  final Color bg;
  final Color sf;
  final Color ink;
  final Color mut;
  final Color ac;
  final Color acs;
  final Color bd;
  final Color bd2;
  final Color ok;
  final Color okb;
  final Color wn;
  final Color wnb;
  final Color er;
  final Color erb;
  final Color onAc;
  final bool isDark;

  const AppPalette({
    required this.bg,
    required this.sf,
    required this.ink,
    required this.mut,
    required this.ac,
    required this.acs,
    required this.bd,
    required this.bd2,
    required this.ok,
    required this.okb,
    required this.wn,
    required this.wnb,
    required this.er,
    required this.erb,
    required this.onAc,
    required this.isDark,
  });

  static Color? parseHex(String hex) {
    final clean = hex.trim().replaceAll('#', '');
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(clean)) return null;
    return Color(int.parse('FF$clean', radix: 16));
  }

  static String colorToHex(Color c) {
    final r = c.red.toRadixString(16).padLeft(2, '0');
    final g = c.green.toRadixString(16).padLeft(2, '0');
    final b = c.blue.toRadixString(16).padLeft(2, '0');
    return '#$r$g$b';
  }

  static AppPalette fromPrefs(UiPrefs prefs) {
    AppPalette base;
    switch (prefs.theme) {
      case 'emerald':
        base = const AppPalette(
          bg: Color(0xFFF4F8F6),
          sf: Color(0xFFFFFFFF),
          ink: Color(0xFF14261F),
          mut: Color(0xFF52665D),
          ac: Color(0xFF0F7A55),
          acs: Color(0xFFE2F3EC),
          bd: Color(0xFFDCE8E2),
          bd2: Color(0xFFB9CFC4),
          ok: Color(0xFF15803D),
          okb: Color(0xFFDCFCE7),
          wn: Color(0xFFA16207),
          wnb: Color(0xFFFEF9C3),
          er: Color(0xFFC62828),
          erb: Color(0xFFFDEAEA),
          onAc: Color(0xFFFFFFFF),
          isDark: false,
        );
        break;
      case 'burgundy':
        base = const AppPalette(
          bg: Color(0xFFFAF6F7),
          sf: Color(0xFFFFFFFF),
          ink: Color(0xFF2A171D),
          mut: Color(0xFF6D5860),
          ac: Color(0xFF9F1D45),
          acs: Color(0xFFFAE7EC),
          bd: Color(0xFFEDE0E4),
          bd2: Color(0xFFD6BFC6),
          ok: Color(0xFF15803D),
          okb: Color(0xFFDCFCE7),
          wn: Color(0xFFA16207),
          wnb: Color(0xFFFEF9C3),
          er: Color(0xFFC62828),
          erb: Color(0xFFFDEAEA),
          onAc: Color(0xFFFFFFFF),
          isDark: false,
        );
        break;
      case 'sand':
        base = const AppPalette(
          bg: Color(0xFFF9F6F0),
          sf: Color(0xFFFFFFFF),
          ink: Color(0xFF2B2318),
          mut: Color(0xFF6B604E),
          ac: Color(0xFF9A5B13),
          acs: Color(0xFFF8ECD9),
          bd: Color(0xFFEAE2D3),
          bd2: Color(0xFFD3C5AA),
          ok: Color(0xFF15803D),
          okb: Color(0xFFDCFCE7),
          wn: Color(0xFFA16207),
          wnb: Color(0xFFFEF9C3),
          er: Color(0xFFC62828),
          erb: Color(0xFFFDEAEA),
          onAc: Color(0xFFFFFFFF),
          isDark: false,
        );
        break;
      case 'dark':
        base = const AppPalette(
          bg: Color(0xFF10141C),
          sf: Color(0xFF1A202B),
          ink: Color(0xFFEEF1F7),
          mut: Color(0xFFA3ADBF),
          ac: Color(0xFF7AA7FF),
          acs: Color(0xFF22304A),
          bd: Color(0xFF2B3445),
          bd2: Color(0xFF404C63),
          ok: Color(0xFF4ADE80),
          okb: Color(0xFF10331F),
          wn: Color(0xFFFBBF24),
          wnb: Color(0xFF3A2A08),
          er: Color(0xFFF87171),
          erb: Color(0xFF401A1D),
          onAc: Color(0xFF0B1220),
          isDark: true,
        );
        break;
      case 'midnight':
        base = const AppPalette(
          bg: Color(0xFF121019),
          sf: Color(0xFF1C1926),
          ink: Color(0xFFF1EEFA),
          mut: Color(0xFFADA6C2),
          ac: Color(0xFFB49CFB),
          acs: Color(0xFF2C2545),
          bd: Color(0xFF302B40),
          bd2: Color(0xFF474060),
          ok: Color(0xFF4ADE80),
          okb: Color(0xFF10331F),
          wn: Color(0xFFFBBF24),
          wnb: Color(0xFF3A2A08),
          er: Color(0xFFF87171),
          erb: Color(0xFF401A1D),
          onAc: Color(0xFF0B1220),
          isDark: true,
        );
        break;
      case 'light':
      default:
        base = const AppPalette(
          bg: Color(0xFFF5F7FB),
          sf: Color(0xFFFFFFFF),
          ink: Color(0xFF172033),
          mut: Color(0xFF596579),
          ac: Color(0xFF2563EB),
          acs: Color(0xFFE8EFFD),
          bd: Color(0xFFE1E6EF),
          bd2: Color(0xFFC3CCDA),
          ok: Color(0xFF15803D),
          okb: Color(0xFFDCFCE7),
          wn: Color(0xFFA16207),
          wnb: Color(0xFFFEF9C3),
          er: Color(0xFFC62828),
          erb: Color(0xFFFDEAEA),
          onAc: Color(0xFFFFFFFF),
          isDark: false,
        );
    }

    final custom = prefs.accentHex.isNotEmpty ? parseHex(prefs.accentHex) : null;
    if (custom != null) {
      final soft = Color.alphaBlend(custom.withOpacity(0.14), base.sf);
      return AppPalette(
        bg: base.bg,
        sf: base.sf,
        ink: base.ink,
        mut: base.mut,
        ac: custom,
        acs: soft,
        bd: base.bd,
        bd2: base.bd2,
        ok: base.ok,
        okb: base.okb,
        wn: base.wn,
        wnb: base.wnb,
        er: base.er,
        erb: base.erb,
        onAc: custom.computeLuminance() > 0.55 ? const Color(0xFF0B1220) : Colors.white,
        isDark: base.isDark,
      );
    }
    return base;
  }

  /// زوايا البطاقات حسب خيار sharp
  BorderRadius cardRadius(UiPrefs prefs) =>
      BorderRadius.circular(prefs.sharp ? 3 : 14);

  BorderRadius inputRadius(UiPrefs prefs) =>
      BorderRadius.circular(prefs.sharp ? 3 : 10);

  /// حدود وظل البطاقات
  BoxDecoration cardDecoration(UiPrefs prefs, {Color? color}) {
    final useShadow = prefs.shadow && (!isDark || prefs.sharp);
    return BoxDecoration(
      color: color ?? sf,
      borderRadius: cardRadius(prefs),
      border: Border.all(
        color: prefs.sharp ? bd2 : bd,
        width: prefs.sharp ? 1.5 : 1,
      ),
      boxShadow: prefs.sharp
          ? [
              BoxShadow(
                color: ink.withOpacity(0.18),
                offset: const Offset(4, 4),
                blurRadius: 0,
              ),
            ]
          : useShadow
              ? [
                  BoxShadow(
                    color: const Color(0xFF101828).withOpacity(0.06),
                    offset: const Offset(0, 1),
                    blurRadius: 2,
                  ),
                ]
              : null,
    );
  }

  /// توليد TextTheme بالخط المختار
  static TextTheme buildTextTheme(String fontKey, TextTheme base, Color ink) {
    TextTheme t;
    switch (fontKey) {
      case 'tajawal':
        t = GoogleFonts.tajawalTextTheme(base);
        break;
      case 'almarai':
        t = GoogleFonts.almaraiTextTheme(base);
        break;
      case 'plex':
        t = GoogleFonts.ibmPlexSansArabicTextTheme(base);
        break;
      case 'kufi':
        t = GoogleFonts.notoKufiArabicTextTheme(base);
        break;
      case 'naskh':
        t = GoogleFonts.notoNaskhArabicTextTheme(base);
        break;
      case 'system':
        t = base;
        break;
      case 'cairo':
      default:
        t = GoogleFonts.cairoTextTheme(base);
        break;
    }
    return t.apply(bodyColor: ink, displayColor: ink);
  }

  /// بناء ThemeData الكامل للتطبيق
  static ThemeData buildThemeData(UiPrefs prefs) {
    final p = AppPalette.fromPrefs(prefs);
    final baseScheme = p.isDark
        ? ColorScheme.dark(
            primary: p.ac,
            onPrimary: p.onAc,
            surface: p.sf,
            onSurface: p.ink,
            error: p.er,
            outline: p.bd,
          )
        : ColorScheme.light(
            primary: p.ac,
            onPrimary: p.onAc,
            surface: p.sf,
            onSurface: p.ink,
            error: p.er,
            outline: p.bd,
          );

    final baseText = p.isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme;
    final textTheme = buildTextTheme(prefs.font, baseText, p.ink);
    final r = BorderRadius.circular(prefs.sharp ? 3 : 10);

    return ThemeData(
      useMaterial3: true,
      brightness: p.isDark ? Brightness.dark : Brightness.light,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: p.bg,
      textTheme: textTheme,
      dividerColor: p.bd,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.sf,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: r,
          borderSide: BorderSide(color: prefs.sharp ? p.bd2 : p.bd, width: prefs.sharp ? 1.5 : 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: r,
          borderSide: BorderSide(color: prefs.sharp ? p.bd2 : p.bd, width: prefs.sharp ? 1.5 : 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: r,
          borderSide: BorderSide(color: p.ac, width: 1.8),
        ),
        hintStyle: TextStyle(color: p.mut, fontSize: 13.5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.ac,
          foregroundColor: p.onAc,
          minimumSize: const Size(0, 42),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: r),
          elevation: 0,
          textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          backgroundColor: p.sf,
          minimumSize: const Size(0, 42),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          side: BorderSide(color: p.bd2, width: prefs.sharp ? 1.5 : 1),
          shape: RoundedRectangleBorder(borderRadius: r),
          textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.ac;
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(p.onAc),
        side: BorderSide(color: p.bd2, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.ink,
        contentTextStyle: TextStyle(color: p.sf, fontWeight: FontWeight.w600, fontSize: 13.5),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      ),
    );
  }
}
