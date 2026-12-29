import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:khmer_pdf_shaper/khmer_pdf_shaper.dart';
import 'package:khmer_pdf_shaper/src/layout/khmer_line_breaker.dart';
import 'package:khmer_pdf_shaper/src/pdf/khmer_font_cache.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  test('Dictionary prefers complete words with exact original clusters', () {
    final shaper = KhmerFontCache.getOrCreateShaper();
    const breaker = KhmerLineBreaker();
    const first = 'សួស្តី';
    const second = 'ពិភពលោក';
    const phrase = first + second;
    final full = breaker.layout(text: phrase, shaper: shaper, fontSize: 16);
    final clusters = full.lines.single.clusters;
    final width = clusters
            .where((c) => c.sourceEnd <= first.length)
            .fold(0.0, (w, c) => w + c.width) +
        clusters.firstWhere((c) => c.sourceStart == first.length).width +
        .01;
    final wrapped = breaker.layout(
      text: phrase,
      shaper: shaper,
      fontSize: 16,
      wordDictionary: KhmerWordDictionary([first, second]),
      maxWidth: width,
    );
    expect(wrapped.lines.first.sourceEnd, first.length);
    final actual = wrapped.lines.expand((l) => l.clusters).toList();
    expect(actual.map((c) => c.text).join(), phrase);
    expect(
      actual.map((c) => (c.sourceStart, c.sourceEnd)),
      clusters.map((c) => (c.sourceStart, c.sourceEnd)),
    );
  });

  test('Unknown vocabulary keeps the original cluster fallback', () {
    const text = 'កម្ពុជាសួស្តីពិភពលោក';
    final shaper = KhmerFontCache.getOrCreateShaper();
    const breaker = KhmerLineBreaker();
    final plain =
        breaker.layout(text: text, shaper: shaper, fontSize: 14, maxWidth: 40);
    final fallback = breaker.layout(
        text: text,
        shaper: shaper,
        fontSize: 14,
        maxWidth: 40,
        wordDictionary: KhmerWordDictionary([]));
    expect(fallback.lines.map((l) => (l.sourceStart, l.sourceEnd)),
        plain.lines.map((l) => (l.sourceStart, l.sourceEnd)));
  });

  test('Full ICU dictionary decodes and preserves original source', () {
    final dictionary = KhmerWordDictionary.icu;
    expect(dictionary.length, greaterThan(81000));
    final shaper = KhmerFontCache.getOrCreateShaper();
    final layout = const KhmerLineBreaker().layout(
      text: 'សួស្តីពិភពលោក',
      shaper: shaper,
      fontSize: 14,
      maxWidth: 50,
      wordDictionary: dictionary,
    );
    expect(
      layout.lines.expand((l) => l.clusters).map((c) => c.text).join(),
      'សួស្តីពិភពលោក',
    );
  });

  test('Rich text emits mixed styles and both audited families', () async {
    final doc = pw.Document(compress: false);
    doc.addPage(
      pw.Page(
        build: (_) => pw.Column(
          children: [
            for (final family in KhmerFontFamily.values)
              pw.Container(
                width: 200,
                child: KhmerRichText(
                  khmerFontFamily: family,
                  wordDictionary: KhmerWordDictionary.icu,
                  spans: const [
                    KhmerTextSpan('វិក្កយបត្រ '),
                    KhmerTextSpan(
                      'សួស្តី',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue,
                        fontSize: 18,
                      ),
                    ),
                    KhmerTextSpan(' Invoice 123'),
                    KhmerTextSpan('\r\nអរគុណ'),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    final bytes = await doc.save();
    expect(bytes.length, greaterThan(1000));
    final output = Platform.environment['KHMER_RICH_PDF_OUTPUT'];
    if (output != null) File(output).writeAsBytesSync(bytes);
  });

  test('Rich text rejects a style boundary within a Khmer cluster', () async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        build: (_) => KhmerRichText(
          spans: const [
            KhmerTextSpan('ក'),
            KhmerTextSpan(
              'ា',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      ),
    );
    await expectLater(doc.save(), throwsArgumentError);
  });

  test('Empty rich text and style-spanning newlines render', () async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        build: (_) => pw.Column(
          children: [
            KhmerRichText(spans: const []),
            KhmerRichText(
              spans: const [KhmerTextSpan('a\r'), KhmerTextSpan('\nb')],
            ),
          ],
        ),
      ),
    );
    expect((await doc.save()).isNotEmpty, isTrue);
  });
}
