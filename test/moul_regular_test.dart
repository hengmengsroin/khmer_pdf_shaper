import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:khmer_pdf_shaper/khmer_pdf_shaper.dart';
import 'package:khmer_pdf_shaper/src/font/font_binary_validator.dart';
import 'package:khmer_pdf_shaper/src/font/byte_reader.dart';
import 'package:khmer_pdf_shaper/src/font/moul_font_data.dart';
import 'package:khmer_pdf_shaper/src/pdf/khmer_font_cache.dart';
import 'package:khmer_pdf_shaper/src/shaper/battambang_shaper.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

void main() {
  test('Moul matches independent native HarfBuzz oracle', () {
    final json = jsonDecode(
      File('test/fixtures/moul_regular_oracle.json').readAsStringSync(),
    ) as Map;
    expect(json['sha256'], FontBinaryValidator.moulRegularSha256);
    final shaper = KhmerFontCache.getOrCreateMoulShaper();
    expect(
      () => shaper.gsub.applyLookup(1, [], 0),
      throwsA(isA<FontParseException>()),
    );
    var matched = 0;
    var rejected = 0;
    for (final row in json['fixtures'] as List) {
      final text = row['text'] as String;
      if (row['reject'] as bool) {
        expect(
          () => shaper.shapeText(text),
          throwsA(isA<UnsupportedFontException>()),
          reason: text,
        );
        rejected++;
      } else {
        final shaped = shaper.shapeText(text);
        expect(
          shaped.glyphs
              .map(
                (g) => [
                  g.glyphId,
                  g.cluster,
                  g.xAdvance,
                  g.yAdvance,
                  g.xOffset,
                  g.yOffset,
                ],
              )
              .toList(),
          row['glyphs'],
          reason: text,
        );
        for (final cluster in shaped.clusters) {
          expect(cluster.sourceStart, inInclusiveRange(0, text.length));
          expect(
            cluster.sourceEnd,
            inInclusiveRange(cluster.sourceStart, text.length),
          );
        }
        matched++;
      }
    }
    expect(matched, 1010);
    expect(rejected, 1);
  });

  test(
    'Moul is unmodified, validates independently and caches per document',
    () {
      final bytes = getBundledMoulBytes();
      expect(bytes, File('assets/fonts/Moul-Regular.ttf').readAsBytesSync());
      expect(
        () => BattambangShaper.fromBytes(bytes),
        throwsA(isA<UnsupportedFontException>()),
      );
      final corrupt = File('assets/fonts/Moul-Regular.ttf').readAsBytesSync()
        ..[40] ^= 1;
      expect(
        () => BattambangShaper.fromMoulBytes(corrupt),
        throwsA(isA<UnsupportedFontException>()),
      );
      final first = PdfDocument();
      final second = PdfDocument();
      expect(
        KhmerFontCache.getOrCreateMoulFont(first),
        same(KhmerFontCache.getOrCreateMoulFont(first)),
      );
      expect(
        KhmerFontCache.getOrCreateMoulFont(first),
        isNot(same(KhmerFontCache.getOrCreateMoulFont(second))),
      );
      expect(
        KhmerFontCache.getOrCreateMoulFont(first),
        isNot(same(KhmerFontCache.getOrCreateFont(first))),
      );
    },
  );

  test('Moul supports spanning, wrapping and ellipsis', () async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a5,
        build: (_) => [
          KhmerText(
            List.filled(120, 'កម្ពុជា សួស្តី 123').join(' '),
            khmerFontFamily: KhmerFontFamily.moul,
            wordDictionary: KhmerWordDictionary.icu,
            spanPages: true,
          ),
          pw.Container(
            width: 80,
            child: KhmerText(
              'កម្ពុជា សួស្តី 123 លេខទូរស័ព្ទ',
              khmerFontFamily: KhmerFontFamily.moul,
              maxLines: 1,
              overflow: KhmerTextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
    final bytes = await doc.save();
    expect(bytes.length, greaterThan(1000));
    final output = Platform.environment['KHMER_MOUL_SPAN_OUTPUT'];
    if (output != null) File(output).writeAsBytesSync(bytes);
  });

  test(
    'Moul standalone and rich text render with one authentic face',
    () async {
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a5,
          build: (_) => pw.Column(
            children: [
              KhmerText(
                'ព្រះរាជាណាចក្រកម្ពុជា',
                khmerFontFamily: KhmerFontFamily.moul,
                style: const pw.TextStyle(fontSize: 20),
              ),
              KhmerText(
                'វិក្កយបត្រ Invoice 123',
                khmerFontFamily: KhmerFontFamily.moul,
                style: const pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              KhmerRichText(
                khmerFontFamily: KhmerFontFamily.moul,
                wordDictionary: KhmerWordDictionary.icu,
                spans: const [
                  KhmerTextSpan('សួស្តី '),
                  KhmerTextSpan(
                    'អរគុណ',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue,
                    ),
                  ),
                ],
              ),
              KhmerText('សួស្តី ពិភពលោក'),
              KhmerText(
                'សួស្តី កម្ពុជា',
                khmerFontFamily: KhmerFontFamily.siemreap,
              ),
            ],
          ),
        ),
      );
      final bytes = await doc.save();
      expect(bytes.length, greaterThan(1000));
      final output = Platform.environment['KHMER_MOUL_PDF_OUTPUT'];
      if (output != null) File(output).writeAsBytesSync(bytes);
    },
  );
}
