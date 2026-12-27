import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import '../core/formatters.dart';
import 'image_service.dart';
import 'xlsx_builder.dart';

const String _xh = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n';
const String _xn =
    'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
    'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" '
    'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
    'xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture"';

/// مولد ملفات Word (.docx) أصلي مطابق 1:1 لدالة mkDocx في نسخة الويب
class DocxBuilder {
  static String _wR(String t, {bool b = false, String? c, int s = 11}) {
    return '<w:r><w:rPr>'
        '<w:rFonts w:ascii="Arial" w:hAnsi="Arial" w:cs="Arial"/>'
        '${b ? '<w:b/><w:bCs/>' : ''}'
        '${c != null ? '<w:color w:val="$c"/>' : ''}'
        '<w:sz w:val="${s * 2}"/><w:szCs w:val="${s * 2}"/><w:rtl/>'
        '</w:rPr><w:t xml:space="preserve">${xmlEsc(t)}</w:t></w:r>';
  }

  static String _wP(String content, {String? shd, int bf = 0, int af = 0, String jc = 'left'}) {
    return '<w:p><w:pPr>'
        '${shd != null ? '<w:shd w:val="clear" w:color="auto" w:fill="$shd"/>' : ''}'
        '<w:bidi/><w:spacing w:before="$bf" w:after="$af"/><w:jc w:val="$jc"/>'
        '</w:pPr>$content</w:p>';
  }

  static String _wC(int width, String content, {String? shd}) {
    return '<w:tc><w:tcPr><w:tcW w:w="$width" w:type="dxa"/>'
        '${shd != null ? '<w:shd w:val="clear" w:color="auto" w:fill="$shd"/>' : ''}'
        '<w:vAlign w:val="center"/></w:tcPr>${content.isNotEmpty ? content : _wP('')}</w:tc>';
  }

  static String _wT(List<int> grid, List<String> rows, {bool bordered = false}) {
    final total = grid.fold<int>(0, (a, b) => a + b);
    final borders = bordered
        ? '<w:tblBorders>${['top', 'left', 'bottom', 'right', 'insideH', 'insideV'].map((s) => '<w:$s w:val="single" w:sz="4" w:space="0" w:color="C9CED9"/>').join()}</w:tblBorders>'
        : '';
    return '<w:tbl><w:tblPr><w:bidiVisual/><w:tblW w:w="$total" w:type="dxa"/>'
        '$borders<w:tblLayout w:type="fixed"/>'
        '<w:tblCellMar><w:top w:w="60" w:type="dxa"/><w:left w:w="110" w:type="dxa"/>'
        '<w:bottom w:w="60" w:type="dxa"/><w:right w:w="110" w:type="dxa"/></w:tblCellMar>'
        '</w:tblPr><w:tblGrid>${grid.map((x) => '<w:gridCol w:w="$x"/>').join()}</w:tblGrid>'
        '${rows.map((r) => '<w:tr>$r</w:tr>').join()}</w:tbl>';
  }

  static void _addText(Archive archive, String path, String content) {
    final bytes = utf8.encode(content);
    archive.addFile(ArchiveFile(path, bytes.length, bytes));
  }

  static Uint8List build(List<ExportRecord> records) {
    final archive = Archive();
    final rels = <String>[];
    var imgCount = 0;

    String addImg(EncodedImage g, double widthCm, double maxHeightCm) {
      final id = ++imgCount;
      final rid = 'rId${id + 1}';
      archive.addFile(ArchiveFile('word/media/img$id.jpeg', g.bytes.length, g.bytes));
      rels.add(
        '<Relationship Id="$rid" '
        'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" '
        'Target="media/img$id.jpeg"/>',
      );
      double cx = widthCm * 360000;
      double cy = cx * g.height / (g.width == 0 ? 1 : g.width);
      if (cy > maxHeightCm * 360000) {
        cy = maxHeightCm * 360000;
        cx = cy * g.width / (g.height == 0 ? 1 : g.height);
      }
      final icx = cx.round();
      final icy = cy.round();
      return '<w:r><w:drawing><wp:inline distT="0" distB="0" distL="0" distR="0">'
          '<wp:extent cx="$icx" cy="$icy"/><wp:docPr id="$id" name="Picture $id"/>'
          '<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
          '<pic:pic><pic:nvPicPr><pic:cNvPr id="$id" name="img$id.jpeg"/><pic:cNvPicPr/></pic:nvPicPr>'
          '<pic:blipFill><a:blip r:embed="$rid"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
          '<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$icx" cy="$icy"/></a:xfrm>'
          '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic>'
          '</a:graphicData></a:graphic></wp:inline></w:drawing></w:r>';
    }

    final body = StringBuffer();
    for (var i = 0; i < records.length; i++) {
      final d = records[i];
      final headerText = _wP(_wR(d.title, b: true, s: 20, c: 'FFFFFF'), shd: '4A63C7', af: 60) +
          _wP(_wR(d.subtitle, s: 12, c: 'FFFFFF'), shd: '4A63C7');
      if (d.photo != null) {
        body.write(_wT(
          const [2300, 7906],
          [
            _wC(2300, _wP(addImg(d.photo!, 2.9, 3.6), jc: 'center'), shd: 'EEF1FB') +
                _wC(7906, headerText, shd: '4A63C7'),
          ],
        ));
      } else {
        body.write(_wT(const [10206], [_wC(10206, headerText, shd: '4A63C7')]));
      }
      body.write(_wP('', af: 140));
      body.write(_wT(
        const [3000, 7206],
        d.rows
            .map((r) =>
                _wC(3000, _wP(_wR(r[0].toString(), b: true)), shd: 'EEF1FB') +
                _wC(7206, _wP(_wR(r[1].toString()))))
            .toList(),
        bordered: true,
      ));

      if (d.gallery.isNotEmpty) {
        body.write(_wP(_wR('الصور والمستمسكات', b: true, s: 14, c: '4A63C7'), bf: 280, af: 120));
        final galRows = <String>[];
        for (var j = 0; j < d.gallery.length; j += 2) {
          final c1 = _wC(5103, _wP(addImg(d.gallery[j], 8.4, 10.5), jc: 'center'));
          final c2 = (j + 1 < d.gallery.length)
              ? _wC(5103, _wP(addImg(d.gallery[j + 1], 8.4, 10.5), jc: 'center'))
              : _wC(5103, '');
          galRows.add('$c1$c2');
        }
        body.write(_wT(const [5103, 5103], galRows, bordered: true));
      }

      body.write(
        i < records.length - 1 ? _wP('<w:r><w:br w:type="page"/></w:r>') : _wP(''),
      );
    }

    _addText(
      archive,
      '[Content_Types].xml',
      '$_xh<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
          '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
          '<Default Extension="xml" ContentType="application/xml"/>'
          '<Default Extension="jpeg" ContentType="image/jpeg"/>'
          '<Override PartName="/word/document.xml" '
          'ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>',
    );
    _addText(
      archive,
      '_rels/.rels',
      '$_xh<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" '
          'Target="word/document.xml"/></Relationships>',
    );
    _addText(
      archive,
      'word/_rels/document.xml.rels',
      '$_xh<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">${rels.join()}</Relationships>',
    );
    _addText(
      archive,
      'word/document.xml',
      '$_xh<w:document $_xn><w:body>$body'
          '<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
          '<w:pgMar w:top="850" w:right="850" w:bottom="850" w:left="850" w:header="400" w:footer="400" w:gutter="0"/>'
          '<w:bidi/></w:sectPr></w:body></w:document>',
    );

    return Uint8List.fromList(ZipEncoder().encode(archive) ?? []);
  }
}
