import 'package:flutter/material.dart';

/// مراكز الكلفة
const List<String> kCostCenters = ['مشترك', 'ليز', 'بغداد', 'شعلة بغداد'];

/// الأقسام
const List<String> kDepartments = [
  'الادارة',
  'الاشراف',
  'المندوبين',
  'الحراس (ليلي او نهاري)',
  'الحسابات',
  'العمال',
  'الآليات',
  'المخزن',
];

/// حالات السنوية
const List<String> kVehRegFilters = ['سارية', 'قريبة الانتهاء', 'منتهية'];

/// الشفتات
const List<String> kShifts = ['صباحي', 'مسائي', 'ليلي'];

/// اقتراحات الإكمال التلقائي لحقول العجلات
const Map<String, List<String>> kVehDatalist = {
  'numType': ['الماني', 'شمالي', 'منفيس'],
  'numOwner': ['بغداد', 'شركات', 'دهوك', 'سليمانية'],
  'realState': ['بوكس', 'محجر'],
  'gps': ['شغال', 'عاطل'],
  'complex': ['حديثة'],
};

/// حالات الحضور
const List<String> kAttStatuses = [
  'زمنية بقطع',
  'عقوبة تأخير',
  'غياب',
  'إجازة بدون راتب',
  'عقوبة محددة',
];

/// رموز الحضور في الجدول المختصر
const Map<String, String> kAttCode = {
  'زمنية بقطع': 'ز',
  'عقوبة تأخير': 'ت',
  'غياب': 'غ',
  'إجازة بدون راتب': 'إ',
  'عقوبة محددة': 'م',
};

/// رموز الحضور في كشف الرواتب (53 عموداً)
const Map<String, String> kPayrollCode = {
  'زمنية بقطع': 'ز',
  'عقوبة تأخير': 'ت',
  'غياب': 'غ',
  'إجازة بدون راتب': 'ب',
  'عقوبة محددة': 'م',
};

/// ألوان حالات الحضور [background, foreground]
const Map<String, List<Color>> kAttColors = {
  'زمنية بقطع': [Color(0xFFFFF3C4), Color(0xFF8A6100)],
  'عقوبة تأخير': [Color(0xFFFDE4C8), Color(0xFFA14E00)],
  'غياب': [Color(0xFFFBD5DC), Color(0xFFB3203F)],
  'إجازة بدون راتب': [Color(0xFFE6DBFB), Color(0xFF5B32A6)],
  'عقوبة محددة': [Color(0xFFFFD6EC), Color(0xFFA0176B)],
};

/// ألوان حالات الحضور بصيغة HEX لملفات Excel و PDF
const Map<String, List<String>> kAttHex = {
  'زمنية بقطع': ['#fff3c4', '#8a6100'],
  'عقوبة تأخير': ['#fde4c8', '#a14e00'],
  'غياب': ['#fbd5dc', '#b3203f'],
  'إجازة بدون راتب': ['#e6dbfb', '#5b32a6'],
  'عقوبة محددة': ['#ffd6ec', '#a0176b'],
};

/// أرقام أنماط Excel لحالات الحضور
const Map<String, int> kAttXlsxStyle = {
  'زمنية بقطع': 9,
  'عقوبة تأخير': 8,
  'غياب': 7,
  'إجازة بدون راتب': 10,
  'عقوبة محددة': 11,
};

/// أسماء الأشهر
const List<String> kMonthsAr = [
  'كانون الثاني',
  'شباط',
  'آذار',
  'نيسان',
  'أيار',
  'حزيران',
  'تموز',
  'آب',
  'أيلول',
  'تشرين الأول',
  'تشرين الثاني',
  'كانون الأول',
];

const List<String> kMonthsEnShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// أسماء أيام الأسبوع (index 0 = الأحد ... 6 = السبت)
const List<String> kWeekdaysAr = [
  'الأحد',
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
];

const List<String> kWeekdaysShort = [
  'أحد',
  'اثن',
  'ثلا',
  'أرب',
  'خمي',
  'جمع',
  'سبت',
];

/// خيارات فرز الموظفين
const List<List<String>> kEmpSorts = [
  ['ord:1', 'الترتيب الأصلي'],
  ['name:1', 'الاسم (أ ← ي)'],
  ['name:-1', 'الاسم (ي ← أ)'],
  ['sal:-1', 'الراتب (الأعلى أولاً)'],
  ['sal:1', 'الراتب (الأقل أولاً)'],
  ['cc:1', 'مركز الكلفة'],
];

/// تعريف أعمدة العجلات
const List<List<String>> kVehColumns = [
  ['plate', 'رقم العجلة'],
  ['numType', 'نوع الرقم'],
  ['letter', 'الحرف'],
  ['model', 'موديل'],
  ['numOwner', 'عائدية الرقم'],
  ['type', 'نوع العجلة'],
  ['owner', 'العائدية'],
  ['chassis', 'رقم الشاصي'],
  ['regExp', 'نفاذ السنوية'],
  ['loadReg', 'الحمولة بالسنوية'],
  ['loadReal', 'الحمولة واقع حال'],
  ['skip', 'عدد سكيب'],
  ['regInfo', 'معلومات العجلة في السنوية'],
  ['realState', 'واقع حال العجلة'],
  ['gps', 'GPS'],
  ['duty', 'مهام العجلة'],
  ['complex', 'المجمع'],
  ['notes', 'الملاحظات'],
];

/// تعريف أعمدة المولدات
const List<List<String>> kGenColumns = [
  ['genNo', 'رقم المولدة'],
  ['type', 'نوع المولدة'],
  ['chassis', 'رقم الشاصي'],
];

/// أقسام التبويبات الرئيسية
class NavTabDef {
  final String key;
  final String label;
  final IconData icon;
  const NavTabDef(this.key, this.label, this.icon);
}

const List<NavTabDef> kNavTabs = [
  NavTabDef('home', 'الرئيسية', Icons.home_outlined),
  NavTabDef('emp', 'الموظفون', Icons.people_outline),
  NavTabDef('veh', 'الآليات', Icons.directions_car_outlined),
  NavTabDef('att', 'الحضور', Icons.calendar_month_outlined),
  NavTabDef('ded', 'المقطوعات', Icons.monetization_on_outlined),
  NavTabDef('exp', 'التصدير والطباعة', Icons.description_outlined),
  NavTabDef('set', 'النسخ', Icons.download_outlined),
];

/// الثيمات الـ 6
class ThemeOption {
  final String key;
  final String label;
  final Color swatchPrimary;
  final Color swatchBg;
  final bool isDark;
  const ThemeOption(
    this.key,
    this.label,
    this.swatchPrimary,
    this.swatchBg,
    this.isDark,
  );
}

const List<ThemeOption> kThemeOptions = [
  ThemeOption('light', 'أزرق صافي', Color(0xFF2563EB), Color(0xFFF5F7FB), false),
  ThemeOption('emerald', 'أخضر هادئ', Color(0xFF0F7A55), Color(0xFFF4F8F6), false),
  ThemeOption('burgundy', 'عنّابي', Color(0xFF9F1D45), Color(0xFFFAF6F7), false),
  ThemeOption('sand', 'رملي دافئ', Color(0xFF9A5B13), Color(0xFFF9F6F0), false),
  ThemeOption('dark', 'داكن مريح', Color(0xFF7AA7FF), Color(0xFF10141C), true),
  ThemeOption('midnight', 'ليلي بنفسجي', Color(0xFFB49CFB), Color(0xFF121019), true),
];

/// أشكال القائمة الجانبية
const List<List<String>> kNavStyles = [
  ['match', 'مطابقة', 'نفس لون الواجهة'],
  ['contrast', 'داكنة', 'قائمة جانبية داكنة'],
  ['slim', 'مصغّرة', 'أيقونات فقط'],
];

/// كثافات العرض
const List<List<String>> kDensities = [
  ['comfortable', 'مريح', 'مسافات متوازنة'],
  ['compact', 'مضغوط', 'صفوف أكثر في الشاشة'],
  ['large', 'كبير', 'خط أكبر للقراءة'],
];

/// عروض الصفحة
const List<List<String>> kWidths = [
  ['normal', 'معتدل', 'تركيز أوضح'],
  ['wide', 'واسع', 'مناسب للشاشات الكبيرة'],
  ['full', 'كامل', 'أقصى عرض للجداول'],
];

/// الخطوط
const List<List<String>> kFonts = [
  ['cairo', 'القاهرة', 'نص عربي'],
  ['tajawal', 'تجوال', 'نص عربي'],
  ['almarai', 'المراعي', 'نص عربي'],
  ['plex', 'بلكس', 'نص عربي'],
  ['kufi', 'كوفي', 'نص عربي'],
  ['naskh', 'نسخ', 'نص عربي'],
  ['system', 'النظام', 'خط الجهاز'],
];

/// أقسام التصدير
const List<List<String>> kExportEmpSecs = [
  ['basic', 'البيانات الأساسية'],
  ['salary', 'الرواتب والبدلات'],
  ['bonus', 'إضافي الشهر السابق'],
  ['att', 'الحضور والاستقطاعات'],
  ['ss', 'الضمان الاجتماعي'],
  ['notes', 'الملاحظات'],
  ['photos', 'الصور والمستمسكات'],
];

const List<List<String>> kExportVehSecs = [
  ['vbasic', 'بيانات العجلة'],
  ['vreg', 'السنوية وحالتها'],
  ['vnotes', 'الملاحظات'],
  ['vphotos', 'الصور والمستمسكات'],
];

/// نماذج التصدير الجاهزة
const List<List<String>> kExportEmpTpls = [
  [
    'payroll',
    'كشف الرواتب والحضور (53 عموداً)',
    'النموذج الكامل: أيام الدورة عمودياً + الأعداد + الرواتب + الاستقطاعات + الضمان + الصافي',
  ],
  [
    'summary',
    'جدول بيانات مختصر',
    'صف واحد لكل موظف يضم الأقسام التي حددتها فقط (مناسب لـ Excel و Word)',
  ],
  [
    'cards',
    'ملفات وبطاقات فردية',
    'صفحة مستقلة لكل موظف مع تفاصيله وصوره ومستمسكاته',
  ],
  [
    'ss_only',
    'كشف الضمان الاجتماعي',
    'الموظفون المشمولون بالضمان مع الراتب والاستقطاع والصافي',
  ],
];

const List<List<String>> kExportVehTpls = [
  [
    'summary',
    'جدول بيانات الآليات',
    'صف واحد لكل عجلة يضم الأقسام التي حددتها فقط',
  ],
  [
    'cards',
    'بطاقات وملفات فردية',
    'صفحة مستقلة لكل عجلة مع صورها ومستمسكاتها',
  ],
];
