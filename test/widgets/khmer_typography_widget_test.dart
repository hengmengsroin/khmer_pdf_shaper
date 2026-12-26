import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:khmer_pdf_shaper/khmer_pdf_shaper.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  test('public widget enforces maxLines and omits the hidden text operators',
      () async {
    final doc = pw.Document(compress: false);
    doc.addPage(pw.Page(
        build: (_) => KhmerText(
              'FIRST កម្ពុជា\nSECOND គ្រែ\nHIDDEN123',
              maxLines: 2,
              overflow: KhmerTextOverflow.ellipsis,
            )));
    final content = latin1.decode(await doc.save(), allowInvalid: true);
    expect(content, contains('FIRST'));
    expect(content, contains('SECOND'));
    expect(content, isNot(contains('HIDDEN123')));
  });

  test('bounded container with ellipsis fits complete lines only', () async {
    final doc = pw.Document(compress: false);
    doc.addPage(pw.Page(
        build: (_) => pw.Container(
              width: 180,
              height: 24,
              child: KhmerText('ROW001 កម្ពុជា\nROW002 គ្រែ\nROW003 ខ្ញុំ',
                  overflow: KhmerTextOverflow.ellipsis,
                  style: const pw.TextStyle(fontSize: 12)),
            )));
    final content = latin1.decode(await doc.save(), allowInvalid: true);
    expect(content, contains('ROW001'));
    expect(content, isNot(contains('ROW002')));
    expect(content, isNot(contains('ROW003')));
  });

  test('global maxLines remains consistent when spanning pages', () async {
    final doc = pw.Document(compress: false);
    final text = List.generate(
            30, (i) => 'ROW${(i + 1).toString().padLeft(3, '0')} កម្ពុជា')
        .join('\n');
    doc.addPage(pw.MultiPage(
      pageFormat: const PdfPageFormat(220, 160),
      margin: const pw.EdgeInsets.all(16),
      build: (_) => [
        KhmerText(text,
            spanPages: true,
            maxLines: 10,
            overflow: KhmerTextOverflow.ellipsis),
      ],
    ));
    final content = latin1.decode(await doc.save(), allowInvalid: true);
    expect(RegExp(r'ROW\d{3}').allMatches(content).map((m) => m.group(0)),
        List.generate(10, (i) => 'ROW${(i + 1).toString().padLeft(3, '0')}'));
    expect(doc.document.pdfPageList.pages.length, 2);
  });

  test('maxLines rejects invalid values explicitly', () async {
    for (final n in [0, -1]) {
      final doc = pw.Document();
      doc.addPage(pw.Page(build: (_) => KhmerText('កម្ពុជា', maxLines: n)));
      await expectLater(doc.save(), throwsArgumentError);
    }
  });

  test('justify expands a wrapped mixed-script paragraph to available width',
      () async {
    final doc = pw.Document(compress: false);
    final widget = KhmerText('A កម្ពុជា B គ្រែ C សួស្តី D\nEND',
        textAlign: pw.TextAlign.justify,
        style: const pw.TextStyle(fontSize: 12));
    doc.addPage(pw.Page(build: (_) => pw.Container(width: 85, child: widget)));
    final content = latin1.decode(await doc.save(), allowInvalid: true);
    expect(widget.box!.width, closeTo(85, 0.000001));
    expect(content, contains('END'));
  });
}
