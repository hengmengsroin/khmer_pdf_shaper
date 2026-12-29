import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:khmer_pdf_shaper/khmer_pdf_shaper.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  const page = PdfPageFormat(220, 240, marginAll: 15);

  test('multi-page Khmer table wraps rows and repeats the header', () async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: page,
        build: (_) => [
          KhmerTable(
            headers: const ['ឈ្មោះ HEADER', 'តម្លៃ'],
            rows: [
              for (var i = 1; i <= 35; i++)
                [
                  'ROW-${i.toString().padLeft(3, '0')} កម្ពុជាសួស្តីពិភពលោកការលក់ទំនិញ',
                  '$i.00',
                ],
            ],
            headerFontFamily: KhmerFontFamily.moul,
            wordDictionary: KhmerWordDictionary.icu,
            columnWidths: const {
              0: pw.FlexColumnWidth(3),
              1: pw.FlexColumnWidth(),
            },
            columnAlignments: const {1: pw.TextAlign.right},
            headerStyle: const pw.TextStyle(fontSize: 10),
            cellStyle: const pw.TextStyle(fontSize: 10),
            border: pw.TableBorder.all(width: .3),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
          ),
        ],
      ),
    );
    final bytes = await doc.save();
    expect(bytes.length, greaterThan(1000));
    final output = Platform.environment['KHMER_TABLE_PDF_OUTPUT'];
    if (output != null) File(output).writeAsBytesSync(bytes);
  });

  test('defers a header when no body row fits remaining page space', () async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: page,
        build: (_) => [
          pw.Text('PREFACE'),
          pw.SizedBox(height: 170),
          KhmerTable(
            headers: const ['HEADER'],
            rows: const [
              ['BODY សួស្តី'],
            ],
            cellStyle: const pw.TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
    final bytes = await doc.save();
    expect(bytes.length, greaterThan(1000));
    final output = Platform.environment['KHMER_TABLE_DEFER_OUTPUT'];
    if (output != null) File(output).writeAsBytesSync(bytes);
  });

  test('oversized row fails deterministically instead of looping', () {
    final doc = pw.Document();
    expect(
      () => doc.addPage(
        pw.MultiPage(
          pageFormat: page,
          build: (_) => [
            KhmerTable(
              headers: const ['HEADER'],
              rows: [
                [List.filled(40, 'សួស្តី').join('\n')],
              ],
            ),
          ],
        ),
      ),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('cannot fit'),
        ),
      ),
    );
  });

  test('header-only table and empty cells render', () async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: page,
        build: (_) => [
          KhmerTable(headers: const ['ឈ្មោះ'], rows: const []),
          KhmerTable(
            headers: const ['Name', 'ឈ្មោះ'],
            rows: const [
              ['', ''],
            ],
          ),
        ],
      ),
    );
    expect(await doc.save(), isNotEmpty);
  });

  test('rejects malformed rows and missing columns', () {
    expect(
      () => KhmerTable(headers: const [], rows: const []),
      throwsArgumentError,
    );
    expect(
      () => KhmerTable(
        headers: const ['A', 'B'],
        rows: const [
          ['one'],
        ],
      ),
      throwsArgumentError,
    );
  });
}
