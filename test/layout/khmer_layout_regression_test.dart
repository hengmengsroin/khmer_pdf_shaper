import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:khmer_pdf_shaper/src/layout/khmer_line_breaker.dart';
import 'package:khmer_pdf_shaper/src/shaper/battambang_shaper.dart';
import 'package:pdf/pdf.dart';

void main() {
  late BattambangShaper shaper;
  const breaker = KhmerLineBreaker();

  setUpAll(() {
    shaper = BattambangShaper.fromBytes(
      File('assets/fonts/Battambang-Regular.ttf').readAsBytesSync(),
    );
  });

  test('rechecks remaining width after taking a preferred break', () {
    const text = 'A កខគឃងabcdefgh';
    for (final font in [null, PdfFont.helvetica(PdfDocument())]) {
      for (final width in [60.0, 70.0, 80.0]) {
        final layout = breaker.layout(
          text: text,
          shaper: shaper,
          fontSize: 12,
          latinFont: font,
          maxWidth: width,
        );
        expect(
          layout.lines.expand((l) => l.clusters).map((c) => c.text).join(),
          text,
        );
        for (final line in layout.lines) {
          expect(line.visualWidth, lessThanOrEqualTo(width + 0.000001));
        }
      }
    }
  });

  test(
    'mixed invoice strings preserve atomic clusters across narrow widths',
    () {
      final font = PdfFont.helvetica(PdfDocument());
      const samples = [
        'សួស្តី កម្ពុជា123456789',
        'ឈ្មោះទំនិញ Paracetamol500mg កញ្ចប់',
        'SKU-1042 កម្ពុជា\u200B12.3456 USD',
        'A កខគឃងabcdefgh',
        'A\u00a0កម្ពុជា 123456789',
      ];
      for (final text in samples) {
        for (var width = 1.0; width <= 120; width += 1) {
          final layout = breaker.layout(
            text: text,
            shaper: shaper,
            fontSize: 12,
            latinFont: font,
            maxWidth: width,
          );
          expect(
            layout.lines.expand((l) => l.clusters).map((c) => c.text).join(),
            text,
          );
          for (final line in layout.lines) {
            if (line.visualWidth > width + 0.000001) {
              final visible = line.clusters.where(
                (c) => c.isVisible && !c.isWhitespace,
              );
              expect(
                visible.length,
                1,
                reason: 'Unexpected overflow at width=$width: $line',
              );
              expect(visible.single.width, greaterThan(width));
            }
            for (final c in line.clusters) {
              expect(text.substring(c.sourceStart, c.sourceEnd), c.text);
            }
          }
        }
      }
    },
  );

  test(
    'CRLF, CR, LF and empty paragraphs preserve original UTF-16 offsets',
    () {
      const text = 'A😀\r\nសួស្តី\r\n\r\nកម្ពុជា\rលក់\n';
      final layout = breaker.layout(text: text, shaper: shaper, fontSize: 12);
      expect(layout.lines.length, 6);
      expect(layout.lines.map((l) => l.sourceStart), [0, 5, 13, 15, 23, 27]);
      for (final line in layout.lines) {
        expect(
          text.substring(line.sourceStart, line.sourceEnd),
          line.clusters.map((c) => c.text).join(),
        );
        for (final cluster in line.clusters) {
          expect(
            text.substring(cluster.sourceStart, cluster.sourceEnd),
            cluster.text,
          );
        }
      }
    },
  );
}
