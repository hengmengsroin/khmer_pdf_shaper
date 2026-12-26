import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:khmer_pdf_shaper/khmer_pdf_shaper.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

const _page = PdfPageFormat(280, 260);
const _margin = pw.EdgeInsets.all(16);

String _rows(String prefix, int count) => List.generate(
      count,
      (index) =>
          '$prefix${(index + 1).toString().padLeft(3, '0')} កម្ពុជា គ្រែ សួស្តី',
    ).join('\n');

void main() {
  test('spanning is opt-in and normal fixed layout is unchanged', () async {
    expect(KhmerText('កម្ពុជា').canSpan, isFalse);
    expect(KhmerText('កម្ពុជា', spanPages: true).canSpan, isTrue);
    final doc = pw.Document();
    doc.addPage(pw.Page(build: (_) => KhmerText('កម្ពុជា')));
    expect(await doc.save(), isNotEmpty);
    expect(doc.document.pdfPageList.pages.length, 1);
  });

  test('multi-page paragraph uses remaining room, then resumes in order',
      () async {
    final doc = pw.Document(compress: false);
    doc.addPage(pw.MultiPage(
      pageFormat: _page,
      margin: _margin,
      header: (c) => pw.Text('HEADER ${c.pageNumber}'),
      footer: (c) => pw.Text('FOOTER ${c.pageNumber}'),
      maxPages: 30,
      build: (_) => [
        pw.Text('BEFORE'),
        pw.SizedBox(height: 160),
        KhmerText(
          _rows('ROW', 80),
          spanPages: true,
          style:
              const pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
        ),
        pw.Text('AFTER'),
      ],
    ));
    final pdf = latin1.decode(await doc.save(), allowInvalid: true);
    expect(doc.document.pdfPageList.pages.length, 10);
    // Inspect actual PDF operators, not the source widget state.
    final markers =
        RegExp(r'ROW\d{3}').allMatches(pdf).map((m) => m.group(0)).toList();
    expect(markers,
        List.generate(80, (i) => 'ROW${(i + 1).toString().padLeft(3, '0')}'));
    expect(RegExp('AFTER').allMatches(pdf).length, 1);
  });

  test('zero remaining lines moves to the next page and does not lose content',
      () async {
    final doc = pw.Document(compress: false);
    doc.addPage(pw.MultiPage(
      pageFormat: _page,
      margin: _margin,
      build: (_) => [
        pw.SizedBox(height: 222),
        KhmerText(_rows('ZERO', 3), spanPages: true),
      ],
    ));
    final pdf = latin1.decode(await doc.save(), allowInvalid: true);
    expect(doc.document.pdfPageList.pages.length, 2);
    expect(RegExp(r'ZERO\d{3}').allMatches(pdf).map((m) => m.group(0)),
        ['ZERO001', 'ZERO002', 'ZERO003']);
  });

  test('separate spans do not share progress and blank lines consume height',
      () async {
    final doc = pw.Document(compress: false);
    doc.addPage(pw.MultiPage(
      pageFormat: _page,
      margin: _margin,
      build: (_) => [
        KhmerText('', spanPages: true),
        KhmerText(_rows('REG', 20).replaceAll('\n', '\r\n\r\n'),
            spanPages: true, textAlign: pw.TextAlign.center),
        KhmerText(_rows('BLD', 20),
            spanPages: true,
            textAlign: pw.TextAlign.right,
            style: const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.Text('END'),
      ],
    ));
    final pdf = latin1.decode(await doc.save(), allowInvalid: true);
    final actual =
        RegExp(r'(?:REG|BLD)\d{3}').allMatches(pdf).map((m) => m.group(0));
    expect(actual, [
      ...List.generate(20, (i) => 'REG${(i + 1).toString().padLeft(3, '0')}'),
      ...List.generate(20, (i) => 'BLD${(i + 1).toString().padLeft(3, '0')}'),
    ]);
    expect(doc.document.pdfPageList.pages.length, greaterThan(4));
  });

  test('a line taller than every page fails instead of endlessly adding pages',
      () {
    final doc = pw.Document();
    expect(
      () => doc.addPage(pw.MultiPage(
        pageFormat: const PdfPageFormat(120, 70),
        margin: _margin,
        maxPages: 30,
        build: (_) => [
          KhmerText('កម្ពុជា',
              spanPages: true, style: const pw.TextStyle(fontSize: 100)),
        ],
      )),
      throwsA(isA<StateError>()
          .having((error) => error.message, 'message', contains('cannot fit'))),
    );
  });

  test('opt-in in an ordinary Page fails clearly instead of silently clipping',
      () async {
    final doc = pw.Document();
    doc.addPage(pw.Page(build: (_) => KhmerText('កម្ពុជា', spanPages: true)));
    await expectLater(
        doc.save(),
        throwsA(isA<StateError>().having((error) => error.message, 'message',
            contains('direct pw.MultiPage'))));
  });

  test('unbroken mixed paragraph wraps across pages without duplicated markers',
      () async {
    final doc = pw.Document(compress: false);
    doc.addPage(pw.MultiPage(
      pageFormat: const PdfPageFormat(170, 180),
      margin: _margin,
      maxPages: 50,
      build: (_) => [
        KhmerText(_rows('WRAP', 40).replaceAll('\n', ' '), spanPages: true),
      ],
    ));
    final pdf = latin1.decode(await doc.save(), allowInvalid: true);
    expect(doc.document.pdfPageList.pages.length, greaterThan(4));
    expect(RegExp(r'WRAP\d{3}').allMatches(pdf).map((m) => m.group(0)),
        List.generate(40, (i) => 'WRAP${(i + 1).toString().padLeft(3, '0')}'));
  });

  test('exact line-height boundary creates no extra empty page', () async {
    final doc = pw.Document();
    const lineHeight = 12 * 3700 / 2048;
    doc.addPage(pw.MultiPage(
      pageFormat: const PdfPageFormat(280, 3 * lineHeight + 32),
      margin: _margin,
      build: (_) => [
        KhmerText(_rows('EXACT', 6),
            spanPages: true, style: const pw.TextStyle(fontSize: 12))
      ],
    ));
    expect(await doc.save(), isNotEmpty);
    expect(doc.document.pdfPageList.pages.length, 2);
  });
}
