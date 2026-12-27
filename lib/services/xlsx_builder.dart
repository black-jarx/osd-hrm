import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import '../core/constants.dart';
import '../core/formatters.dart';
import '../models/attendance.dart';
import '../models/employee.dart';
import '../models/vehicle.dart';
import 'image_service.dart';

const String _xh = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n';

class XlsxCell {
  final dynamic value;
  final int style;
  const XlsxCell(this.value, this.style);
}

class XlsxPic {
  final EncodedImage img;
  final int col;
  final int row;
  final double widthPx;
  const XlsxPic({
    required this.img,
    required this.col,
    required this.row,
    required this.widthPx,
  });
}

class XlsxSheet {
  final String name;
  final bool landscape;
  final int freezeX;
  final int freezeY;
  final String? filter;
  final List<double> cols;
  final List<String> merges;
  final List<XlsxPic> pics;
  final Map<int, double> rowHeights;
  final List<List<XlsxCell>> rows;

  const XlsxSheet({
    required this.name,
    this.landscape = true,
    this.freezeX = 0,
    this.freezeY = 0,
    this.filter,
    required this.cols,
    this.merges = const [],
    this.pics = const [],
    this.rowHeights = const {},
    required this.rows,
  });
}

/// بيانات سجل جاهزة لتصدير Word / Excel / PDF
class ExportRecord {
  final String title;
  final String subtitle;
  final bool isEmp;
  /// كل صف: [التسمية, النص المنسق, القيمة الخام (num أو String)]
  final List<List<dynamic>> rows;
  final EncodedImage? photo;
  final List<EncodedImage> gallery;

  const ExportRecord({
    required this.title,
    required this.subtitle,
    required this.isEmp,
    required this.rows,
    this.photo,
    this.gallery = const [],
  });
}

class XlsxBuilder {
  static String _xcell(int r, int c, dynamic v, int s) {
    final ref = '${colL(c)}${r + 1}';
    if (v == null || v == '') return '<c r="$ref" s="$s"/>';
    if (v is num) return '<c r="$ref" s="$s"><v>$v</v></c>';
    return '<c r="$ref" s="$s" t="inlineStr"><is><t xml:space="preserve">${xmlEsc(v)}</t></is></c>';
  }

  static void _addTextFile(Archive archive, String path, String content) {
    final bytes = utf8.encode(content);
    archive.addFile(ArchiveFile(path, bytes.length, bytes));
  }

  static Uint8List build(List<XlsxSheet> sheets) {
    final archive = Archive();
    const ns = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
    const rn = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
    final drawings = <int>[];
    var mediaIdx = 0;

    for (var i = 0; i < sheets.length; i++) {
      final s = sheets[i];
      final n = i + 1;
      final rowsXml = StringBuffer();
      for (var ri = 0; ri < s.rows.length; ri++) {
        final r = s.rows[ri];
        final h = s.rowHeights[ri];
        rowsXml.write('<row r="${ri + 1}"${h != null ? ' ht="$h" customHeight="1"' : ''}>');
        for (var ci = 0; ci < r.length; ci++) {
          rowsXml.write(_xcell(ri, ci, r[ci].value, r[ci].style));
        }
        rowsXml.write('</row>');
      }

      String pane = '';
      if (s.freezeX > 0 || s.freezeY > 0) {
        final activePane = (s.freezeX > 0 && s.freezeY > 0)
            ? 'bottomRight'
            : (s.freezeY > 0 ? 'bottomLeft' : 'topRight');
        pane = '<pane'
            '${s.freezeX > 0 ? ' xSplit="${s.freezeX}"' : ''}'
            '${s.freezeY > 0 ? ' ySplit="${s.freezeY}"' : ''}'
            ' topLeftCell="${colL(s.freezeX)}${s.freezeY + 1}"'
            ' activePane="$activePane" state="frozen"/>';
      }

      final colsXml = StringBuffer();
      for (var j = 0; j < s.cols.length; j++) {
        colsXml.write('<col min="${j + 1}" max="${j + 1}" width="${s.cols[j]}" customWidth="1"/>');
      }

      final filterXml = s.filter != null ? '<autoFilter ref="${s.filter}"/>' : '';
      final mergesXml = s.merges.isNotEmpty
          ? '<mergeCells count="${s.merges.length}">${s.merges.map((m) => '<mergeCell ref="$m"/>').join()}</mergeCells>'
          : '';
      final drawingRef = s.pics.isNotEmpty ? '<drawing r:id="rId1"/>' : '';

      _addTextFile(
        archive,
        'xl/worksheets/sheet$n.xml',
        '$_xh<worksheet xmlns="$ns" xmlns:r="$rn">'
            '<sheetPr><pageSetUpPr fitToPage="1"/></sheetPr>'
            '<sheetViews><sheetView rightToLeft="1" workbookViewId="0">$pane</sheetView></sheetViews>'
            '<sheetFormatPr defaultRowHeight="15"/>'
            '<cols>$colsXml</cols>'
            '<sheetData>$rowsXml</sheetData>'
            '$filterXml$mergesXml'
            '<pageMargins left="0.5" right="0.5" top="0.6" bottom="0.6" header="0.3" footer="0.3"/>'
            '<pageSetup paperSize="9" orientation="${s.landscape ? 'landscape' : 'portrait'}" fitToHeight="0"/>'
            '$drawingRef</worksheet>',
      );

      if (s.pics.isNotEmpty) {
        drawings.add(n);
        final anchors = StringBuffer();
        final drRels = StringBuffer();
        for (var j = 0; j < s.pics.length; j++) {
          final p = s.pics[j];
          mediaIdx++;
          final cx = (p.widthPx * 9525).round();
          final cy = (p.widthPx * p.img.height / (p.img.width == 0 ? 1 : p.img.width) * 9525).round();
          archive.addFile(ArchiveFile('xl/media/img$mediaIdx.jpeg', p.img.bytes.length, p.img.bytes));
          drRels.write(
            '<Relationship Id="rId${j + 1}" '
            'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" '
            'Target="../media/img$mediaIdx.jpeg"/>',
          );
          anchors.write(
            '<xdr:oneCellAnchor>'
            '<xdr:from><xdr:col>${p.col}</xdr:col><xdr:colOff>0</xdr:colOff>'
            '<xdr:row>${p.row}</xdr:row><xdr:rowOff>0</xdr:rowOff></xdr:from>'
            '<xdr:ext cx="$cx" cy="$cy"/>'
            '<xdr:pic><xdr:nvPicPr><xdr:cNvPr id="${j + 2}" name="Picture ${j + 1}"/>'
            '<xdr:cNvPicPr/></xdr:nvPicPr>'
            '<xdr:blipFill><a:blip r:embed="rId${j + 1}"/><a:stretch><a:fillRect/></a:stretch></xdr:blipFill>'
            '<xdr:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$cx" cy="$cy"/></a:xfrm>'
            '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></xdr:spPr></xdr:pic>'
            '<xdr:clientData/></xdr:oneCellAnchor>',
          );
        }
        _addTextFile(
          archive,
          'xl/drawings/drawing$n.xml',
          '$_xh<xdr:wsDr xmlns:xdr="http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing" '
              'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="$rn">$anchors</xdr:wsDr>',
        );
        _addTextFile(
          archive,
          'xl/drawings/_rels/drawing$n.xml.rels',
          '$_xh<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">$drRels</Relationships>',
        );
        _addTextFile(
          archive,
          'xl/worksheets/_rels/sheet$n.xml.rels',
          '$_xh<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
              '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/drawing" '
              'Target="../drawings/drawing$n.xml"/></Relationships>',
        );
      }
    }

    final bd = ['left', 'right', 'top', 'bottom']
        .map((s) => '<$s style="thin"><color rgb="FFC9CED9"/></$s>')
        .join();
    final bdk = ['left', 'right', 'top', 'bottom']
        .map((s) => '<$s style="thin"><color rgb="FF4A5568"/></$s>')
        .join();
    String fill(String c) =>
        '<fill><patternFill patternType="solid"><fgColor rgb="FF$c"/><bgColor indexed="64"/></patternFill></fill>';
    String xf(int num, int font, int fl, int b, String al) =>
        '<xf numFmtId="$num" fontId="$font" fillId="$fl" borderId="$b" xfId="0" '
        'applyFont="1" applyFill="1" applyBorder="1" applyNumberFormat="1" applyAlignment="1">'
        '<alignment $al/></xf>';

    const cAl = 'horizontal="center" vertical="center"';
    const vAl = 'vertical="center" wrapText="1"';
    const cwAl = '$cAl wrapText="1"';
    const crAl = '$cAl textRotation="90"';

    const baseFills = [
      '4A63C7', 'EEF1FB', 'FBD5DC', 'FDE4C8', 'FFF3C4', 'E6DBFB', 'FFD6EC', 'E0F3EA',
    ];
    const extraFills = [
      'F4E6D8', 'F5B77E', 'DCE6F2', 'FADADD', 'D9E1F2', 'FFF2CC',
      'BDD7EE', 'E2F0D9', 'FCE4D6', 'EDF2F8', 'E2EFDA', 'B4C6E7', 'FFF9E6',
    ];
    final fillsXml = '<fills count="${2 + baseFills.length + extraFills.length}">'
        '<fill><patternFill patternType="none"/></fill>'
        '<fill><patternFill patternType="gray125"/></fill>'
        '${[...baseFills, ...extraFills].map(fill).join()}'
        '</fills>';
    const curFmt =
        '<numFmts count="1"><numFmt numFmtId="164" formatCode="#,##0&quot; د.ع&quot;"/></numFmts>';
    const fontsXml = '<fonts count="8">'
        '<font><sz val="11"/><name val="Arial"/></font>'
        '<font><b/><sz val="11"/><name val="Arial"/></font>'
        '<font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Arial"/></font>'
        '<font><b/><sz val="16"/><color rgb="FF4A63C7"/><name val="Arial"/></font>'
        '<font><b/><sz val="9"/><color rgb="FF111827"/><name val="Arial"/></font>'
        '<font><b/><sz val="9"/><color rgb="FF9C0006"/><name val="Arial"/></font>'
        '<font><sz val="9"/><color rgb="FF111827"/><name val="Arial"/></font>'
        '<font><b/><sz val="9"/><color rgb="FF1F5C2E"/><name val="Arial"/></font>'
        '</fonts>';

    final xfs = [
      xf(0, 0, 0, 0, vAl),
      xf(0, 2, 2, 1, cwAl),
      xf(0, 1, 3, 1, vAl),
      xf(0, 0, 0, 1, vAl),
      xf(3, 0, 0, 1, 'vertical="center"'),
      xf(0, 3, 0, 0, 'vertical="center"'),
      xf(0, 0, 0, 1, cAl),
      xf(0, 1, 4, 1, cAl),
      xf(0, 1, 5, 1, cAl),
      xf(0, 1, 6, 1, cAl),
      xf(0, 1, 7, 1, cAl),
      xf(0, 1, 8, 1, cAl),
      xf(0, 0, 9, 1, cAl),
      xf(3, 1, 3, 1, 'vertical="center"'),
      xf(0, 4, 10, 2, cwAl),
      xf(0, 4, 11, 2, crAl),
      xf(0, 4, 12, 2, cwAl),
      xf(0, 5, 13, 2, cwAl),
      xf(0, 4, 14, 2, cwAl),
      xf(0, 4, 15, 2, cwAl),
      xf(0, 4, 16, 2, cwAl),
      xf(0, 6, 0, 2, cwAl),
      xf(0, 6, 0, 2, vAl),
      xf(0, 7, 17, 2, cAl),
      xf(164, 6, 0, 2, cAl),
      xf(164, 4, 14, 2, cAl),
      xf(0, 4, 16, 2, cAl),
      xf(0, 4, 14, 2, cAl),
      xf(164, 4, 16, 2, cAl),
      xf(0, 6, 0, 2, cAl),
      xf(0, 5, 18, 2, vAl),
      xf(164, 4, 19, 2, cAl),
      xf(164, 4, 20, 2, cAl),
      xf(0, 4, 20, 2, cwAl),
      xf(164, 4, 22, 2, cAl),
    ];

    _addTextFile(
      archive,
      'xl/styles.xml',
      '$_xh<styleSheet xmlns="$ns">$curFmt$fontsXml$fillsXml'
          '<borders count="3"><border><left/><right/><top/><bottom/><diagonal/></border>'
          '<border>$bd<diagonal/></border><border>$bdk<diagonal/></border></borders>'
          '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
          '<cellXfs count="${xfs.length}">${xfs.join()}</cellXfs>'
          '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
          '</styleSheet>',
    );

    final sheetsMeta = List.generate(
      sheets.length,
      (i) => '<sheet name="${xmlEsc(sheets[i].name).replaceAll('"', '&quot;')}" sheetId="${i + 1}" r:id="rId${i + 1}"/>',
    ).join();
    _addTextFile(
      archive,
      'xl/workbook.xml',
      '$_xh<workbook xmlns="$ns" xmlns:r="$rn"><sheets>$sheetsMeta</sheets></workbook>',
    );

    final wbRels = List.generate(
      sheets.length,
      (i) => '<Relationship Id="rId${i + 1}" '
          'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" '
          'Target="worksheets/sheet${i + 1}.xml"/>',
    ).join();
    _addTextFile(
      archive,
      'xl/_rels/workbook.xml.rels',
      '$_xh<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '$wbRels<Relationship Id="rId${sheets.length + 1}" '
          'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" '
          'Target="styles.xml"/></Relationships>',
    );

    final sheetOverrides = List.generate(
      sheets.length,
      (i) => '<Override PartName="/xl/worksheets/sheet${i + 1}.xml" '
          'ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
    ).join();
    final drawingOverrides = drawings
        .map((n) => '<Override PartName="/xl/drawings/drawing$n.xml" '
            'ContentType="application/vnd.openxmlformats-officedocument.drawing+xml"/>')
        .join();
    _addTextFile(
      archive,
      '[Content_Types].xml',
      '$_xh<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
          '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
          '<Default Extension="xml" ContentType="application/xml"/>'
          '<Default Extension="jpeg" ContentType="image/jpeg"/>'
          '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
          '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
          '$sheetOverrides$drawingOverrides</Types>',
    );

    _addTextFile(
      archive,
      '_rels/.rels',
      '$_xh<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" '
          'Target="xl/workbook.xml"/></Relationships>',
    );

    return Uint8List.fromList(ZipEncoder().encode(archive) ?? []);
  }

  /// كشف الرواتب والحضور (53 عموداً) مطابق 1:1 لـ payrollSheet()
  static XlsxSheet payrollSheet(List<EmpPayRow> payRows, List<String> days) {
    final head = <XlsxCell>[
      const XlsxCell('ت', 14),
      const XlsxCell('تسلسل البصمة', 14),
      const XlsxCell('الاسم الثلاثي', 14),
      const XlsxCell('العنوان الوظيفي', 14),
      const XlsxCell('مركز الكلفة', 14),
      const XlsxCell('تاريخ المباشرة', 14),
      ...days.map((d) => XlsxCell(dMon(d), 15)),
      const XlsxCell('عدد الغياب', 17),
      const XlsxCell('عدد الحضور', 16),
      const XlsxCell('الزمنية', 16),
      const XlsxCell('تأخيرية', 16),
      const XlsxCell('إجازة براتب', 16),
      const XlsxCell('إجازة بدون راتب', 16),
      const XlsxCell('الراتب الاسمي', 18),
      const XlsxCell('المخصصات', 18),
      const XlsxCell('الراتب الشهري', 18),
      const XlsxCell('الاستحقاق اليومي', 18),
      const XlsxCell('عقوبات', 19),
      const XlsxCell('الاستقطاع', 19),
      const XlsxCell('إضافي الشهر السابق', 33),
      const XlsxCell('الراتب قبل استقطاع الضمان', 20),
      const XlsxCell('الضمان الاجتماعي', 20),
      const XlsxCell('صافي الراتب بعد استقطاع الضمان', 20),
      const XlsxCell('الملاحظات', 14),
    ];

    final rows = <List<XlsxCell>>[head];
    int tAbs = 0, tPres = 0, tZman = 0, tLate = 0, tPaidL = 0, tUnpaidL = 0;
    num tNom = 0, tAllow = 0, tTot = 0, tDaily = 0, tPen = 0, tDed = 0, tBon = 0, tPreSS = 0, tSS = 0, tNet = 0;

    for (var i = 0; i < payRows.length; i++) {
      final r = payRows[i];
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

      rows.add([
        XlsxCell(i + 1, 21),
        XlsxCell(r.emp.fp, 21),
        XlsxCell(r.emp.name, 22),
        XlsxCell(r.emp.spec.isNotEmpty ? r.emp.spec : r.emp.dept, 22),
        XlsxCell(r.emp.cc, 21),
        XlsxCell(r.emp.start, 21),
        ...r.cells.map((c) {
          if (c.ch == 'ح') return const XlsxCell('ح', 23);
          if (c.ch.isNotEmpty) return XlsxCell(c.ch, kAttXlsxStyle[c.st] ?? 29);
          return const XlsxCell('', 29);
        }),
        XlsxCell(r.abs, 29),
        XlsxCell(r.pres, 29),
        XlsxCell(r.zman, 29),
        XlsxCell(r.late, 29),
        XlsxCell(r.paidL, 29),
        XlsxCell(r.unpaidL, 29),
        XlsxCell(r.nom, 24),
        XlsxCell(r.allow, 24),
        XlsxCell(r.tot, 31),
        XlsxCell(r.daily, 24),
        XlsxCell(r.pen > 0 ? r.pen : '-', r.pen > 0 ? 24 : 29),
        XlsxCell(r.ded > 0 ? r.ded : '-', r.ded > 0 ? 24 : 29),
        XlsxCell(r.bonus > 0 ? r.bonus : '-', r.bonus > 0 ? 32 : 29),
        XlsxCell(r.preSS, 31),
        XlsxCell(r.ss > 0 ? r.ss : '', r.ss > 0 ? 24 : 29),
        XlsxCell(r.net, 28),
        XlsxCell(r.note, r.note.isNotEmpty ? 30 : 22),
      ]);
    }

    final lastDayCol = colL(5 + days.length);
    rows.add([
      const XlsxCell('المجموع :', 26),
      ...List.filled(5 + days.length, const XlsxCell('', 26)),
      XlsxCell(tAbs, 27),
      XlsxCell(tPres, 27),
      XlsxCell(tZman, 27),
      XlsxCell(tLate, 27),
      XlsxCell(tPaidL, 27),
      XlsxCell(tUnpaidL, 27),
      XlsxCell(tNom, 25),
      XlsxCell(tAllow, 25),
      XlsxCell(tTot, 25),
      XlsxCell(tDaily, 25),
      XlsxCell(tPen, 25),
      XlsxCell(tDed, 25),
      XlsxCell(tBon, 25),
      XlsxCell(tPreSS, 25),
      XlsxCell(tSS > 0 ? tSS : '', 25),
      XlsxCell(tNet, 28),
      const XlsxCell('', 26),
    ]);

    final ht = <int, double>{0: 54};
    for (var i = 0; i < payRows.length; i++) {
      ht[i + 1] = 20;
    }
    ht[payRows.length + 1] = 24;

    final cols = <double>[
      4.5, 10, 24, 18, 12, 11,
      ...List.filled(days.length, 3.2),
      6.5, 6.5, 6, 6, 6.5, 7.5,
      13, 12, 13, 12, 11, 12, 12,
      14, 12, 15, 28,
    ];

    return XlsxSheet(
      name: 'كشف الرواتب والحضور',
      landscape: true,
      freezeX: 3,
      freezeY: 1,
      cols: cols,
      rowHeights: ht,
      merges: ['A${payRows.length + 2}:$lastDayCol${payRows.length + 2}'],
      rows: rows,
    );
  }

  /// بناء ورقة الآليات أو المولدات (vSheet)
  static XlsxSheet vehicleSheet(List<Vehicle> items, {required bool isGen}) {
    final colsDef = isGen ? kGenColumns : kVehColumns;
    final labels = ['ت', ...colsDef.map((c) => c[1])];
    final sorted = [...items]..sort((a, b) => a.ord.compareTo(b.ord));
    final rows = <List<XlsxCell>>[
      labels.map((l) => XlsxCell(l, 1)).toList(),
      ...List.generate(sorted.length, (i) {
        final v = sorted[i];
        return [
          XlsxCell(i + 1, 3),
          ...colsDef.map((c) => XlsxCell(v.field(c[0]), 3)),
        ];
      }),
    ];
    final widths = List.generate(labels.length, (i) {
      if (i == 0) return 6.0;
      final l = labels[i];
      if (RegExp(r'العائدية$|معلومات|الشاصي|نوع').hasMatch(l)) return 30.0;
      return 16.0;
    });
    return XlsxSheet(
      name: isGen ? 'المولدات' : 'العجلات',
      landscape: true,
      freezeY: 1,
      filter: 'A1:${colL(labels.length - 1)}${sorted.length + 1}',
      cols: widths,
      rows: rows,
    );
  }

  /// بناء ملف Excel جدول أو جدول + أوراق تفصيلية مع الصور (mkXlsx)
  static Uint8List fromExportRecords(
    String kind,
    List<ExportRecord> records, {
    required bool tableOnly,
  }) {
    if (records.isEmpty) return build([]);
    bool isNumLabel(String l) => RegExp(r'راتب|مخصصات|مجموع').hasMatch(l);
    final labels = records.first.rows.map((r) => r[0].toString()).toList();
    final sheets = <XlsxSheet>[
      XlsxSheet(
        name: kind == 'emp' ? 'الموظفون' : 'الآليات',
        landscape: true,
        freezeY: 1,
        filter: 'A1:${colL(labels.length - 1)}${records.length + 1}',
        cols: labels
            .map((l) => RegExp(r'ملاحظات|العنوان|الاختصاص').hasMatch(l) ? 32.0 : 18.0)
            .toList(),
        rows: [
          labels.map((l) => XlsxCell(l, 1)).toList(),
          ...records.map((d) => d.rows
              .map((r) => (r[2] is num && isNumLabel(r[0].toString()))
                  ? XlsxCell(r[2], 4)
                  : XlsxCell(r[1], 3))
              .toList()),
        ],
      ),
    ];

    if (!tableOnly) {
      for (var i = 0; i < records.length; i++) {
        final d = records[i];
        final rows = <List<XlsxCell>>[
          [XlsxCell(d.title, 5), const XlsxCell('', 5)],
          ...d.rows.map((r) {
            final numCell = r[2] is num && isNumLabel(r[0].toString());
            return [
              XlsxCell(r[0], 2),
              XlsxCell(numCell ? r[2] : r[1], numCell ? 4 : 3),
            ];
          }),
        ];
        final pics = <XlsxPic>[];
        if (d.photo != null) {
          pics.add(XlsxPic(img: d.photo!, col: 3, row: 0, widthPx: 130));
        }
        if (d.gallery.isNotEmpty) {
          rows.add([]);
          rows.add([const XlsxCell('الصور والمستمسكات', 5), const XlsxCell('', 5)]);
          var r0 = rows.length + 1;
          for (final g in d.gallery) {
            const wp = 340.0;
            final hp = (wp * g.height / (g.width == 0 ? 1 : g.width)).round();
            pics.add(XlsxPic(img: g, col: 0, row: r0, widthPx: wp));
            r0 += (hp / 20).ceil() + 1;
          }
        }
        final cleanTitle = (d.title.isNotEmpty ? d.title : 'ملف')
            .replaceAll(RegExp(r'[\[\]:*?\/\\]'), ' ');
        final sheetTitle = cleanTitle.length > 24 ? cleanTitle.substring(0, 24) : cleanTitle;
        sheets.add(XlsxSheet(
          name: '$sheetTitle ${i + 1}',
          landscape: false,
          cols: const [26, 44, 3, 22],
          merges: const ['A1:B1'],
          pics: pics,
          rowHeights: const {0: 28},
          rows: rows,
        ));
      }
    }
    return build(sheets);
  }

  /// كشف الضمان الاجتماعي
  static Uint8List socialSecuritySheet(List<Employee> included, num ssAmount) {
    num tt = 0, cc = 0, nn = 0;
    final rows = <List<XlsxCell>>[
      [
        'ت', 'الاسم الكامل', 'كود البصمة', 'مركز الكلفة',
        'القسم', 'الراتب الكلي', 'استقطاع الضمان', 'الصافي بعد الضمان',
      ].map((h) => XlsxCell(h, 1)).toList(),
    ];
    for (var i = 0; i < included.length; i++) {
      final e = included[i];
      final t = e.totalSalary;
      tt += t;
      cc += ssAmount;
      nn += t - ssAmount;
      rows.add([
        XlsxCell(i + 1, 6),
        XlsxCell(e.name, 3),
        XlsxCell(e.fp, 6),
        XlsxCell(e.cc, 3),
        XlsxCell(e.dept, 3),
        XlsxCell(t, 4),
        XlsxCell(ssAmount, 4),
        XlsxCell(t - ssAmount, 4),
      ]);
    }
    rows.add([
      const XlsxCell('المجموع', 2),
      const XlsxCell('', 2),
      const XlsxCell('', 2),
      const XlsxCell('', 2),
      const XlsxCell('', 2),
      XlsxCell(tt, 13),
      XlsxCell(cc, 13),
      XlsxCell(nn, 13),
    ]);
    return build([
      XlsxSheet(
        name: 'الضمان الاجتماعي',
        landscape: true,
        freezeY: 1,
        cols: const [6, 28, 12, 15, 18, 16, 16, 18],
        rows: rows,
      ),
    ]);
  }
}
