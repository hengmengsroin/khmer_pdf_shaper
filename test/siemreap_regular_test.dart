import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:khmer_pdf_shaper/src/font/font_binary_validator.dart';
import 'package:khmer_pdf_shaper/src/font/siemreap_font_data.dart';
import 'package:khmer_pdf_shaper/src/font/siemreap_bold_font_data.dart';
import 'package:khmer_pdf_shaper/src/shaper/battambang_shaper.dart';
import 'package:khmer_pdf_shaper/src/pdf/khmer_font_cache.dart';
import 'package:khmer_pdf_shaper/khmer_pdf_shaper.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

void main() {
  test('exact 1011-case native oracle or explicit unsupported rejection', () {
    final json = jsonDecode(File('test/fixtures/siemreap_regular_oracle.json')
        .readAsStringSync()) as Map;
    final shaper = KhmerFontCache.getOrCreateSiemreapShaper();
    int matched = 0, rejected = 0;
    for (final row in json['fixtures'] as List) {
      final text = row['text'] as String;
      if (row['reject'] as bool) {
        expect(() => shaper.shapeText(text),
            throwsA(isA<UnsupportedFontException>()),
            reason: text);
        rejected++;
      } else {
        final shaped = shaper.shapeText(text);
        expect(
            shaped.glyphs
                .map((g) => [
                      g.glyphId,
                      g.cluster,
                      g.xAdvance,
                      g.yAdvance,
                      g.xOffset,
                      g.yOffset
                    ])
                .toList(),
            row['glyphs'],
            reason: text);
        for (final c in shaped.clusters) {
          expect(c.sourceStart, inInclusiveRange(0, text.length));
          expect(c.sourceEnd, inInclusiveRange(c.sourceStart, text.length));
        }
        matched++;
      }
    }
    expect(matched, 999);
    expect(rejected, 12);
  });
  test('exact 1011-case native Bold oracle or explicit unsupported rejection',
      () {
    final json = jsonDecode(
            File('test/fixtures/siemreap_bold_oracle.json').readAsStringSync())
        as Map;
    final shaper = KhmerFontCache.getOrCreateSiemreapBoldShaper();
    int matched = 0, rejected = 0;
    for (final row in json['fixtures'] as List) {
      final text = row['text'] as String;
      if (row['reject'] as bool) {
        expect(() => shaper.shapeText(text),
            throwsA(isA<UnsupportedFontException>()),
            reason: text);
        rejected++;
      } else {
        final shaped = shaper.shapeText(text);
        expect(
            shaped.glyphs
                .map((g) => [
                      g.glyphId,
                      g.cluster,
                      g.xAdvance,
                      g.yAdvance,
                      g.xOffset,
                      g.yOffset
                    ])
                .toList(),
            row['glyphs'],
            reason: text);
        for (final c in shaped.clusters) {
          expect(c.sourceStart, inInclusiveRange(0, text.length));
          expect(c.sourceEnd, inInclusiveRange(c.sourceStart, text.length));
        }
        matched++;
      }
    }
    expect(matched, 999);
    expect(rejected, 12);
  });
  test('legacy font contract remains strict and corrupted Siemreap rejects',
      () {
    final bytes = getBundledSiemreapBytes();
    expect(() => BattambangShaper.fromBytes(bytes),
        throwsA(isA<UnsupportedFontException>()));
    final corrupt = File('assets/fonts/Siemreap-Regular.ttf').readAsBytesSync()
      ..[40] ^= 1;
    expect(() => BattambangShaper.fromSiemreapBytes(corrupt),
        throwsA(isA<UnsupportedFontException>()));
  });
  test('regular font mixed PDF, default face and Siemreap cache independent',
      () async {
    final doc = pw.Document();
    doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.a5,
        build: (_) => pw.Column(children: [
              KhmerText('វិក្កយបត្រ',
                  khmerFontFamily: KhmerFontFamily.siemreap),
              KhmerText('Invoice 123 សួស្តី 15.00 រៀល',
                  khmerFontFamily: KhmerFontFamily.siemreap),
              KhmerText('អរគុណ',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ])));
    final bytes = await doc.save();
    expect(bytes, isNotEmpty);
  });
  test('authentic Bold is independent and exact face mismatch rejects',
      () async {
    final regular = getBundledSiemreapBytes();
    final bold = getBundledSiemreapBoldBytes();
    expect(
        regular, File('assets/fonts/Siemreap-Regular.ttf').readAsBytesSync());
    expect(bold, File('assets/fonts/Siemreap-Bold.ttf').readAsBytesSync());
    expect(() => BattambangShaper.fromSiemreapBytes(regular, bold: true),
        throwsA(isA<UnsupportedFontException>()));
    expect(() => BattambangShaper.fromSiemreapBytes(bold),
        throwsA(isA<UnsupportedFontException>()));
    final doc = pw.Document();
    doc.addPage(pw.Page(
        build: (_) => KhmerText('កម្ពុជា',
            khmerFontFamily: KhmerFontFamily.siemreap,
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold))));
    expect(await doc.save(), isNotEmpty);
  });
}
