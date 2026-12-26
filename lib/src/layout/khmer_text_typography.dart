import 'package:pdf/pdf.dart';

import 'khmer_layout_model.dart';
import 'khmer_layout_token.dart';

/// Applies presentation-only limits to the already shaped logical layout.
/// It never mutates the original shaping clusters.
KhmerTextLayout limitKhmerLayout({
  required KhmerTextLayout layout,
  required String source,
  required PdfFont latinFont,
  required int unitsPerEm,
  required double maxWidth,
  required int? maxLines,
  required bool ellipsis,
}) {
  final count = maxLines == null || maxLines > layout.lines.length
      ? layout.lines.length
      : maxLines;
  final truncated = count < layout.lines.length;
  final lines = <KhmerLayoutLine>[];
  for (var i = 0; i < count; i++) {
    final line = layout.lines[i];
    final lastOmitted = truncated && i == count - 1;
    if (ellipsis && (lastOmitted || line.visualWidth > maxWidth)) {
      lines.add(_ellipsize(
          line, source, latinFont, layout.fontSize, unitsPerEm, maxWidth));
    } else if (lastOmitted) {
      // Do not justify the final visible line of a clipped paragraph.
      lines.add(_makeLine(line, line.clusters));
    } else {
      lines.add(line);
    }
  }
  return KhmerTextLayout(
    lines: lines,
    width: lines.fold(0.0, (w, l) => l.visualWidth > w ? l.visualWidth : w),
    height: lines.length * layout.lineHeight,
    fontSize: layout.fontSize,
    lineHeight: layout.lineHeight,
    naturalLineHeight: layout.naturalLineHeight,
    ascent: layout.ascent,
    descent: layout.descent,
    baselineOffset: layout.baselineOffset,
  );
}

KhmerLayoutLine _ellipsize(
  KhmerLayoutLine line,
  String source,
  PdfFont font,
  double fontSize,
  int unitsPerEm,
  double maxWidth,
) {
  final marker = font.isRuneSupported(0x2026)
      ? '\u2026'
      : font.isRuneSupported(0x2e)
          ? '...'
          : '';
  final markerWidth = _measure(marker, font, fontSize);
  // Never emit a marker outside its available width.
  if (markerWidth > maxWidth) return _makeLine(line, const []);

  final budget = maxWidth - markerWidth;
  final kept = <KhmerLayoutCluster>[];
  var used = 0.0;
  for (final cluster in line.clusters) {
    if (used + cluster.width <= budget) {
      kept.add(cluster);
      used += cluster.width;
      continue;
    }
    // Only split a verified printable ASCII token (e.g. a SKU). Khmer
    // shaping clusters and other scripts remain completely indivisible.
    if (cluster.type == KhmerLayoutTokenType.latin &&
        cluster.sourceEnd <= source.length &&
        source.substring(cluster.sourceStart, cluster.sourceEnd) ==
            cluster.text &&
        RegExp(r'^[!-~]+$').hasMatch(cluster.text)) {
      final prefix = StringBuffer();
      var prefixWidth = 0.0;
      for (final cp in cluster.text.codeUnits) {
        final width = font.glyphMetrics(cp).advanceWidth * fontSize;
        if (used + prefixWidth + width > budget) break;
        prefix.writeCharCode(cp);
        prefixWidth += width;
      }
      final value = prefix.toString();
      if (value.isNotEmpty) {
        kept.add(_latinCluster(value, prefixWidth, cluster.sourceStart,
            cluster.sourceStart + value.length, fontSize, unitsPerEm));
      }
    }
    break;
  }

  while (kept.isNotEmpty &&
      (kept.last.isWhitespace || kept.last.type == KhmerLayoutTokenType.nbsp)) {
    kept.removeLast();
  }
  if (marker.isNotEmpty) {
    // The ellipsis is presentation-only: it consumes zero source code units.
    final offset = kept.isEmpty ? line.sourceStart : kept.last.sourceEnd;
    kept.add(_latinCluster(
        marker, markerWidth, offset, offset, fontSize, unitsPerEm));
  }
  return _makeLine(line, kept);
}

double _measure(String text, PdfFont font, double fontSize) => text.runes.fold(
    0.0, (sum, cp) => sum + font.glyphMetrics(cp).advanceWidth * fontSize);

KhmerLayoutCluster _latinCluster(
        String text, double width, int start, int end, double size, int em) =>
    KhmerLayoutCluster.latin(
      glyphs: const [],
      text: text,
      advanceFontUnits: width * em / size,
      fontSize: size,
      unitsPerEm: em,
      sourceStart: start,
      sourceEnd: end,
    );

KhmerLayoutLine _makeLine(
    KhmerLayoutLine original, List<KhmerLayoutCluster> clusters) {
  final total = clusters.fold(0.0, (sum, c) => sum + c.width);
  var lastVisible = clusters.length - 1;
  while (lastVisible >= 0 && clusters[lastVisible].isWhitespace) {
    lastVisible--;
  }
  final visual =
      clusters.take(lastVisible + 1).fold(0.0, (sum, c) => sum + c.width);
  return KhmerLayoutLine(
    clusters: clusters,
    visualWidth: visual,
    totalWidth: total,
    height: original.height,
    baseline: original.baseline,
    sourceStart: original.sourceStart,
    sourceEnd:
        clusters.isEmpty ? original.sourceStart : clusters.last.sourceEnd,
    isParagraphEnd: true,
  );
}
