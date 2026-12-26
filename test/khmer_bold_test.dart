import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:khmer_pdf_shaper/khmer_pdf_shaper.dart';
import 'package:khmer_pdf_shaper/src/font/battambang_bold_font_data.dart';
import 'package:khmer_pdf_shaper/src/font/font_binary_validator.dart';
import 'package:khmer_pdf_shaper/src/pdf/khmer_font_cache.dart';
import 'package:khmer_pdf_shaper/src/shaper/battambang_shaper.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  test('bold font bytes match the pinned asset and reject corruption', () {
    final bytes = File('assets/fonts/Battambang-Bold.ttf').readAsBytesSync();
    expect(getBundledBattambangBoldBytes(), bytes);
    expect(
        FontBinaryValidator.identifySupportedFont(bytes), BattambangFace.bold);
    expect(
      () => FontBinaryValidator.verifySupportedFont(
        bytes,
        expectedFace: BattambangFace.regular,
      ),
      throwsA(isA<UnsupportedFontException>()),
    );
    bytes[100] ^= 0xff;
    expect(() => FontBinaryValidator.verifySupportedFont(bytes),
        throwsA(isA<UnsupportedFontException>()));
  });

  test('all 1011 bold shaping fixtures match the independent HarfBuzz oracle',
      () {
    final fixtures = jsonDecode(
      File('test/fixtures/khmer_bold_oracle.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(fixtures['oracle']['font_sha256'],
        FontBinaryValidator.battambangBoldSha256);
    final shaper = BattambangShaper.fromBytes(getBundledBattambangBoldBytes());
    final cases = fixtures['fixtures'] as List;
    expect(cases.length, 1011);
    for (final row in cases) {
      final shaped = shaper.shapeText(row[1] as String);
      expect(
        shaped.glyphs
            .map((g) => [
                  g.glyphId,
                  g.cluster,
                  g.xAdvance,
                  g.yAdvance,
                  g.xOffset,
                  g.yOffset,
                ])
            .toList(),
        row[2],
        reason: row[0] as String,
      );
    }
  });

  test('regular and bold shapers and document fonts are independently cached',
      () {
    final a = PdfDocument();
    final b = PdfDocument();
    final regular = KhmerFontCache.getOrCreateFont(a);
    final bold = KhmerFontCache.getOrCreateBoldFont(a);
    expect(bold, isNot(same(regular)));
    expect(bold.fontName, 'Battambang-Bold');
    expect(regular.fontName, 'Battambang-Regular');
    expect(KhmerFontCache.getOrCreateBoldFont(a), same(bold));
    expect(
        KhmerFontCache.getOrCreateFont(
            a, ByteData.sublistView(getBundledBattambangBoldBytes())),
        same(bold));
    expect(KhmerFontCache.getOrCreateBoldFont(b), isNot(same(bold)));
    final regularShaper = KhmerFontCache.getOrCreateShaper();
    final boldShaper = KhmerFontCache.getOrCreateBoldShaper();
    expect(boldShaper, isNot(same(regularShaper)));
    expect(KhmerFontCache.getOrCreateBoldShaper(), same(boldShaper));
    expect(
        boldShaper.shapeText('ឲ').glyphs.map((g) => g.xAdvance).toList(),
        isNot(regularShaper
            .shapeText('ឲ')
            .glyphs
            .map((g) => g.xAdvance)
            .toList()));
  });

  test('public PDF widget independently embeds regular, bold and Latin text',
      () async {
    final doc = pw.Document();
    doc.addPage(pw.Page(
        build: (_) => pw.Column(children: [
              KhmerText('វិក្កយបត្រ Invoice 1042',
                  style: const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              KhmerText('កម្ពុជា 12.34'),
              KhmerText('សរុប Total 12.34',
                  style: const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ])));
    final bytes = await doc.save();
    final pdf = latin1.decode(bytes, allowInvalid: true);
    expect(pdf, contains('/Battambang-Bold'));
    expect(pdf, contains('/Battambang-Regular'));
    expect(pdf, contains('/ToUnicode'));
    final regular = KhmerFontCache.getOrCreateFont(doc.document);
    final bold = KhmerFontCache.getOrCreateBoldFont(doc.document);
    expect(regular.registry.entries.values.any((e) => e.unicodeText.isNotEmpty),
        isTrue);
    expect(bold.registry.entries.values.any((e) => e.unicodeText.isNotEmpty),
        isTrue);
    expect(regular.registry.entries.values.map((e) => e.unicodeText).join(),
        isNot(contains('វិក្កយបត្រ')));
  });
}
