import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:khmer_pdf_shaper/src/layout/khmer_layout_model.dart';
import 'package:khmer_pdf_shaper/src/layout/khmer_line_breaker.dart';
import 'package:khmer_pdf_shaper/src/layout/khmer_text_typography.dart';
import 'package:khmer_pdf_shaper/src/shaper/battambang_shaper.dart';
import 'package:pdf/pdf.dart';

void main() {
  late BattambangShaper shaper;
  late PdfFont font;

  setUpAll(() {
    shaper = BattambangShaper.fromBytes(
        File('assets/fonts/Battambang-Regular.ttf').readAsBytesSync());
    font = PdfFont.helvetica(PdfDocument());
  });

  KhmerTextLayout layout(String text, double width) =>
      const KhmerLineBreaker().layout(
          text: text,
          shaper: shaper,
          fontSize: 12,
          latinFont: font,
          maxWidth: width);

  KhmerTextLayout limited(String text, double width,
          {int? maxLines, bool ellipsis = true}) =>
      limitKhmerLayout(
          layout: layout(text, width),
          source: text,
          latinFont: font,
          unitsPerEm: shaper.metrics.unitsPerEm,
          maxWidth: width,
          maxLines: maxLines,
          ellipsis: ellipsis);

  String lineText(KhmerLayoutLine line) =>
      line.clusters.map((c) => c.text).join();
  String marker() => font.isRuneSupported(0x2026) ? '\u2026' : '...';

  test('marks paragraph endings and justifies only existing internal spaces',
      () {
    const text = 'A កម្ពុជា B គ្រែ C សួស្តី D\nចប់';
    final l = layout(text, 85);
    expect(l.lines.length, greaterThan(2));
    expect(l.lines.last.isParagraphEnd, isTrue);
    expect(l.lines[l.lines.length - 2].isParagraphEnd, isTrue);
    final line = l.lines
        .firstWhere((x) => !x.isParagraphEnd && x.justificationGapCount > 0);
    final extra = (85 - line.visualWidth) / line.justificationGapCount;
    final runs = line.getVisualRuns(shaper.metrics.unitsPerEm,
        latinFont: font, extraSpaceWidth: extra);
    final ordinary =
        line.getVisualRuns(shaper.metrics.unitsPerEm, latinFont: font);
    expect(runs.map((r) => r.text).join(), ordinary.map((r) => r.text).join());
    expect(runs.fold(0.0, (sum, r) => sum + r.extraSpaceAfter),
        closeTo(85 - line.visualWidth, 0.00001));
    expect(runs.where((r) => r.extraSpaceAfter > 0).length,
        line.justificationGapCount);
    for (final r in runs.where((r) => r.extraSpaceAfter > 0)) {
      expect(r.text.endsWith(' '), isTrue);
    }
  });

  test('NBSP, ZWSP, leading/trailing spaces are never expanded', () {
    final l = layout(' A\u00a0B\u200bC D ', 200);
    final line = l.lines.single;
    expect(line.justificationGapCount, 1);
    final runs = line.getVisualRuns(shaper.metrics.unitsPerEm,
        extraSpaceWidth: 5, latinFont: font);
    expect(runs.where((r) => r.extraSpaceAfter > 0).length, 1);
    expect(runs.map((r) => r.text).join(), ' A\u00a0BC D ');
  });

  test('maxLines retains exact complete lines when no ellipsis selected', () {
    const text = 'កម្ពុជា សួស្តី គ្រែ\n123ABC\nBOTTOM';
    final original = layout(text, 500);
    final actual = limited(text, 500, maxLines: 2, ellipsis: false);
    expect(actual.lines.length, 2);
    expect(actual.lines.map(lineText), original.lines.take(2).map(lineText));
    expect(actual.height, 2 * original.lineHeight);
    expect(actual.lines.last.isParagraphEnd, isTrue);
  });

  test('ellipsis retains complete Khmer clusters and zero source width marker',
      () {
    const text = 'សួស្តីអ្នកទាំងអស់គ្នាកម្ពុជា\nBOTTOM';
    final original = layout(text, 55);
    final actual = limited(text, 55, maxLines: 1);
    final line = actual.lines.single;
    expect(lineText(line), endsWith(marker()));
    expect(line.visualWidth, lessThanOrEqualTo(55.000001));
    final kept = line.clusters.take(line.clusters.length - 1);
    expect(kept.map((c) => c.text),
        original.lines.first.clusters.take(kept.length).map((c) => c.text));
    expect(line.clusters.last.sourceStart, line.clusters.last.sourceEnd);
  });

  test('long ASCII product codes retain the largest fitting prefix', () {
    const text = 'SKU1234567890123456789';
    final l = limited(text, 60, maxLines: 1);
    final value = lineText(l.lines.single);
    expect(value, startsWith('SKU'));
    expect(value, endsWith(marker()));
    expect(l.width, lessThanOrEqualTo(60.000001));
    expect(value.length, lessThan(text.length + marker().length));
  });

  test('a marker too wide yields an empty line, not overflow', () {
    final l = limited('កម្ពុជា ABC', 0.1, maxLines: 1);
    expect(l.lines.single.clusters, isEmpty);
    expect(l.width, 0.0);
  });

  test('wholly fitting input never adds ellipsis', () {
    const text = 'កម្ពុជា ABC';
    final l = limited(text, 500, maxLines: 3);
    expect(lineText(l.lines.single), text);
  });

  test('width matrix never exceeds bound after ellipsis', () {
    for (final text in [
      'ABC12345678901234567890',
      'សួស្តីអ្នកទាំងអស់គ្នាកម្ពុជា',
      'ABC កម្ពុជា\u00a0គ្រែ 12.3456',
      'សួស្តី\r\nកម្ពុជា\nខ្ញុំ'
    ]) {
      for (var w = 0; w <= 100; w++) {
        final l = limited(text, w.toDouble(), maxLines: 2);
        expect(l.lines.length, lessThanOrEqualTo(2));
        for (final line in l.lines) {
          expect(line.visualWidth, lessThanOrEqualTo(w + 0.000001),
              reason: '$text width $w');
        }
      }
    }
  });
}
