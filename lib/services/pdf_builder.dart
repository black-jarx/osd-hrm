import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../core/formatters.dart';
import '../models/attendance.dart';
import '../models/vehicle.dart';
import 'image_service.dart';
import 'xlsx_builder.dart';

/// مولد ملفات PDF العربية (RTL) للطباعة والحفظ
class PdfBuilder {
  static Future<pw.ThemeData> _arabicTheme() async {
    final regular = await PdfGoogleFonts.cairoRegular();
    final bold = await PdfGoogleFonts.cairoBold();
    return pw.ThemeData.withFont(base: regular, bold: bold);
  }

  static PdfColor _hex(String h) {
    final clean = h.replaceAll('#', '');
    return PdfColor.fromInt(int.parse('FF$clean', radix: 16));
  }

  /// طباعة كشف الرواتب والحضور (53 عموداً) بالوضع الأفقي A4 Landscape
  static Future<Uint8List> payroll(
    List<EmpPayRow> payRows,
    List<String> days,
    AttPeriod period,
  ) async {
    final theme = await _arabicTheme();
    final doc = pw.Document(theme: theme);

    int tAbs = 0, tPres = 0, tZman = 0, tLate = 0, tPaidL = 0, tUnpaidL = 0;
    num tNom = 0, tAllow = 0, tTot = 0, tDaily = 0, tPen = 0, tDed = 0, tBon = 0, tPreSS = 0, tSS = 0, tNet = 0;
    for (final r in payRows) {
      tAbs += r.abs;
      tPres += r.pres;
      tZman += r.zman;
      tLate += r.late;
      tPaidL += r.paidL;
      tUnpaidL += r.unpaidL;
      tNom += r.nom;
      tAllow += r.allow;
      tTot += r.tot;
      tDaily += r.daily;
      tPen += r.pen;
      tDed += r.ded;
      tBon += r.bonus;
      tPreSS += r.preSS;
      tSS += r.ss;
      tNet += r.net;
    }

    String fm(num n) => n > 0 ? money(n) : '-';

    pw.Widget cell(
      String text, {
      PdfColor? bg,
      PdfColor? fg,
      bool bold = false,
      double fontSize = 5.2,
      pw.TextAlign align = pw.TextAlign.center,
    }) {
      return pw.Container(
        color: bg,
        padding: const pw.EdgeInsets.symmetric(horizontal: 1.5, vertical: 2),
        alignment: align == pw.TextAlign.right
            ? pw.Alignment.centerRight
            : pw.Alignment.center,
        child: pw.Text(
          text,
          textAlign: align,
          style: pw.TextStyle(
            fontSize: fontSize,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: fg ?? PdfColors.black,
          ),
        ),
      );
    }

    final headerChildren = <pw.Widget>[
      cell('ت', bg: _hex('#f4e6d8'), bold: true),
      cell('البصمة', bg: _hex('#f4e6d8'), bold: true),
      cell('الاسم الثلاثي', bg: _hex('#f4e6d8'), bold: true),
      cell('العنوان', bg: _hex('#f4e6d8'), bold: true),
      cell('مركز\nالكلفة', bg: _hex('#f4e6d8'), bold: true),
      cell('المباشرة', bg: _hex('#f4e6d8'), bold: true),
      ...days.map((d) => cell(dLab(d), bg: _hex('#f5b77e'), bold: true, fontSize: 4.5)),
      cell('غياب', bg: _hex('#fadadd'), fg: _hex('#9c0006'), bold: true),
      cell('حضور', bg: _hex('#dce6f2'), bold: true),
      cell('زمن', bg: _hex('#dce6f2'), bold: true),
      cell('تأخ', bg: _hex('#dce6f2'), bold: true),
      cell('إ.ب', bg: _hex('#dce6f2'), bold: true),
      cell('إ.بدون', bg: _hex('#dce6f2'), bold: true),
      cell('الاسمي', bg: _hex('#d9e1f2'), bold: true),
      cell('المخصصات', bg: _hex('#d9e1f2'), bold: true),
      cell('الشهري', bg: _hex('#d9e1f2'), bold: true),
      cell('اليومي', bg: _hex('#d9e1f2'), bold: true),
      cell('عقوبات', bg: _hex('#fff2cc'), bold: true),
      cell('الاستقطاع', bg: _hex('#fff2cc'), bold: true),
      cell('الإضافي', bg: _hex('#e2efda'), bold: true),
      cell('قبل الضمان', bg: _hex('#bdd7ee'), bold: true),
      cell('الضمان', bg: _hex('#bdd7ee'), bold: true),
      cell('الصافي', bg: _hex('#bdd7ee'), bold: true),
      cell('ملاحظات', bg: _hex('#f4e6d8'), bold: true),
    ];

    final tableRows = <pw.TableRow>[
      pw.TableRow(children: headerChildren),
      ...List.generate(payRows.length, (i) {
        final r = payRows[i];
        return pw.TableRow(
          children: [
            cell('${i + 1}'),
            cell(r.emp.fp),
            cell(r.emp.name, align: pw.TextAlign.right, bold: true),
            cell(r.emp.spec.isNotEmpty ? r.emp.spec : r.emp.dept, align: pw.TextAlign.right),
            cell(r.emp.cc),
            cell(r.emp.start),
            ...r.cells.map((c) => cell(
                  c.ch,
                  bg: c.bgHex.isNotEmpty ? _hex(c.bgHex) : null,
                  fg: c.fgHex.isNotEmpty ? _hex(c.fgHex) : null,
                  bold: c.ch.isNotEmpty,
                  fontSize: 4.8,
                )),
            cell('${r.abs}', fg: r.abs > 0 ? _hex('#9c0006') : null, bold: r.abs > 0),
            cell('${r.pres}'),
            cell('${r.zman}'),
            cell('${r.late}'),
            cell('${r.paidL}'),
            cell('${r.unpaidL}'),
            cell(fm(r.nom)),
            cell(fm(r.allow)),
            cell(fm(r.tot), bg: _hex('#edf2f8'), bold: true),
            cell(fm(r.daily)),
            cell(fm(r.pen)),
            cell(fm(r.ded)),
            cell(fm(r.bonus), bg: r.bonus > 0 ? _hex('#fff9e6') : null, bold: r.bonus > 0),
            cell(fm(r.preSS), bg: _hex('#edf2f8'), bold: true),
            cell(r.ss > 0 ? fm(r.ss) : ''),
            cell(fm(r.net), bg: _hex('#bdd7ee'), bold: true),
            cell(r.note, bg: r.note.isNotEmpty ? _hex('#fce4d6') : null, align: pw.TextAlign.right),
          ],
        );
      }),
      pw.TableRow(
        children: [
          cell('المج', bg: _hex('#d9e1f2'), bold: true),
          ...List.filled(5 + days.length, cell('', bg: _hex('#d9e1f2'))),
          cell('$tAbs', bg: _hex('#d9e1f2'), bold: true),
          cell('$tPres', bg: _hex('#d9e1f2'), bold: true),
          cell('$tZman', bg: _hex('#d9e1f2'), bold: true),
          cell('$tLate', bg: _hex('#d9e1f2'), bold: true),
          cell('$tPaidL', bg: _hex('#d9e1f2'), bold: true),
          cell('$tUnpaidL', bg: _hex('#d9e1f2'), bold: true),
          cell(fm(tNom), bg: _hex('#d9e1f2'), bold: true),
          cell(fm(tAllow), bg: _hex('#d9e1f2'), bold: true),
          cell(fm(tTot), bg: _hex('#d9e1f2'), bold: true),
          cell(fm(tDaily), bg: _hex('#d9e1f2'), bold: true),
          cell(fm(tPen), bg: _hex('#d9e1f2'), bold: true),
          cell(fm(tDed), bg: _hex('#d9e1f2'), bold: true),
          cell(fm(tBon), bg: _hex('#d9e1f2'), bold: true),
          cell(fm(tPreSS), bg: _hex('#d9e1f2'), bold: true),
          cell(tSS > 0 ? fm(tSS) : '', bg: _hex('#d9e1f2'), bold: true),
          cell(fm(tNet), bg: _hex('#bdd7ee'), bold: true),
          cell('', bg: _hex('#d9e1f2')),
        ],
      ),
    ];

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(12),
        build: (ctx) => [
          pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'كشف الحضور والرواتب — دورة ${period.name} (${period.range})',
                      style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(
                      'عدد الموظفين: ${payRows.length}',
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Table(
                  border: pw.TableBorder.all(color: _hex('#4a5568'), width: 0.4),
                  children: tableRows,
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return doc.save();
  }

  /// طباعة جدول مختصر (A4 Landscape)
  static Future<Uint8List> summaryTable(
    String title,
    String subtitle,
    List<ExportRecord> records,
  ) async {
    final theme = await _arabicTheme();
    final doc = pw.Document(theme: theme);
    if (records.isEmpty) {
      doc.addPage(pw.Page(build: (_) => pw.Center(child: pw.Text('لا توجد بيانات'))));
      return doc.save();
    }
    final labels = records.first.rows.map((r) => r[0].toString()).toList();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(16),
        build: (_) => [
          pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Text(title, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                pw.Text(subtitle, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                pw.SizedBox(height: 10),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.blueGrey300, width: 0.5),
                  children: [
                    pw.TableRow(
                      decoration: pw.BoxDecoration(color: _hex('#eff6ff')),
                      children: [
                        _th('ت'),
                        ...labels.map(_th),
                      ],
                    ),
                    ...List.generate(records.length, (i) {
                      final r = records[i];
                      return pw.TableRow(
                        children: [
                          _td('${i + 1}'),
                          ...r.rows.map((cell) => _td(cell[1].toString())),
                        ],
                      );
                    }),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return doc.save();
  }

  /// طباعة بطاقات وملفات فردية (صفحة لكل سجل مع الصور)
  static Future<Uint8List> recordCards(List<ExportRecord> records) async {
    final theme = await _arabicTheme();
    final doc = pw.Document(theme: theme);
    for (final d in records) {
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (_) => [
            pw.Directionality(
              textDirection: pw.TextDirection.rtl,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.all(14),
                    decoration: pw.BoxDecoration(
                      color: _hex('#2563eb'),
                      borderRadius: pw.BorderRadius.circular(8),
                    ),
                    child: pw.Row(
                      children: [
                        if (d.photo != null) ...[
                          pw.ClipRRect(
                            horizontalRadius: 6,
                            verticalRadius: 6,
                            child: pw.Image(
                              pw.MemoryImage(d.photo!.bytes),
                              width: 68,
                              height: 82,
                              fit: pw.BoxFit.cover,
                            ),
                          ),
                          pw.SizedBox(width: 12),
                        ],
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                d.title,
                                style: pw.TextStyle(
                                  fontSize: 16,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.white,
                                ),
                              ),
                              if (d.subtitle.isNotEmpty)
                                pw.Text(
                                  d.subtitle,
                                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.white),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(height: 12),
                  pw.Table(
                    border: pw.TableBorder.all(color: _hex('#cbd5e1'), width: 0.6),
                    columnWidths: {
                      0: const pw.FlexColumnWidth(1.2),
                      1: const pw.FlexColumnWidth(2.6),
                    },
                    children: d.rows
                        .map(
                          (r) => pw.TableRow(
                            children: [
                              pw.Container(
                                color: _hex('#eff6ff'),
                                padding: const pw.EdgeInsets.all(6),
                                child: pw.Text(
                                  r[0].toString(),
                                  style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                                ),
                              ),
                              pw.Container(
                                padding: const pw.EdgeInsets.all(6),
                                child: pw.Text(
                                  r[1].toString(),
                                  style: const pw.TextStyle(fontSize: 10),
                                ),
                              ),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                  if (d.gallery.isNotEmpty) ...[
                    pw.SizedBox(height: 14),
                    pw.Text(
                      'الصور والمستمسكات',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: _hex('#2563eb'),
                      ),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: d.gallery
                          .map((g) => pw.Container(
                                width: 245,
                                height: 220,
                                decoration: pw.BoxDecoration(
                                  border: pw.Border.all(color: _hex('#cbd5e1')),
                                  borderRadius: pw.BorderRadius.circular(6),
                                ),
                                child: pw.Image(pw.MemoryImage(g.bytes), fit: pw.BoxFit.contain),
                              ))
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }
    return doc.save();
  }

  /// تصدير صور السنوية PDF (صفحة لكل عجلة)
  static Future<Uint8List> registrationDocs(
    List<Vehicle> vehicles,
    String Function(String id) imgLookup,
  ) async {
    final theme = await _arabicTheme();
    final doc = pw.Document(theme: theme);
    for (final v in vehicles) {
      final front = ImageService.decodeDataUri(imgLookup(v.regFront));
      final back = ImageService.decodeDataUri(imgLookup(v.regBack));
      if (front == null && back == null) continue;
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (_) => pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  'رقم العجلة: ${v.plate.isNotEmpty ? v.plate : '—'}',
                  style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(v.type, style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                pw.SizedBox(height: 16),
                if (front != null) ...[
                  pw.Text('السنوية — الأمام', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: _hex('#2563eb'))),
                  pw.SizedBox(height: 6),
                  pw.Image(pw.MemoryImage(front), height: 290, fit: pw.BoxFit.contain),
                  pw.SizedBox(height: 16),
                ],
                if (back != null) ...[
                  pw.Text('السنوية — الخلف', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: _hex('#2563eb'))),
                  pw.SizedBox(height: 6),
                  pw.Image(pw.MemoryImage(back), height: 290, fit: pw.BoxFit.contain),
                ],
              ],
            ),
          ),
        ),
      );
    }
    return doc.save();
  }

  static pw.Widget _th(String t) => pw.Padding(
        padding: const pw.EdgeInsets.all(4),
        child: pw.Text(
          t,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold),
        ),
      );

  static pw.Widget _td(String t) => pw.Padding(
        padding: const pw.EdgeInsets.all(4),
        child: pw.Text(
          t,
          textAlign: pw.TextAlign.center,
          style: const pw.TextStyle(fontSize: 7),
        ),
      );

  /// فتح نافذة الطباعة/الحفظ الأصلية للنظام
  static Future<void> printOrShare(Uint8List bytes, String fileName) async {
    await Printing.layoutPdf(
      name: safeFileName(fileName),
      onLayout: (_) async => bytes,
    );
  }
}
