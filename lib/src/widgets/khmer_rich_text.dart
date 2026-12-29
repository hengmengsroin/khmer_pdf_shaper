import 'dart:math' as math;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../layout/khmer_layout_model.dart';
import '../layout/khmer_line_breaker.dart';
import '../layout/khmer_line_metrics.dart';
import '../layout/khmer_run_segmenter.dart';
import '../layout/khmer_layout_token.dart';
import '../layout/khmer_word_dictionary.dart';
import '../pdf/khmer_font_cache.dart';
import '../pdf/khmer_pdf_font.dart';
import '../shaper/battambang_shaper.dart';
import 'khmer_text.dart';

/// An immutable inline text and style pair.
class KhmerTextSpan {
  final String text;
  final pw.TextStyle? style;
  const KhmerTextSpan(this.text, {this.style});
}

/// Styled inline text with real Khmer font weights, mixed scripts, and one
/// shared paragraph wrapping pass. A style boundary must not split a Khmer
/// shaping cluster. This widget is non-spanning (like ordinary KhmerText).
class KhmerRichText extends pw.Widget {
  final List<KhmerTextSpan> spans;
  final pw.TextStyle? style;
  final KhmerFontFamily khmerFontFamily;
  final pw.TextAlign textAlign;
  final KhmerWordDictionary? wordDictionary;
  final double? lineHeightFactor;
  List<KhmerLayoutLine> _lines = [];
  List<_ResolvedSpan> _styles = [];
  double _lineHeight = 0;
  double _baseline = 0;

  KhmerRichText({
    required List<KhmerTextSpan> spans,
    this.style,
    this.khmerFontFamily = KhmerFontFamily.battambang,
    this.textAlign = pw.TextAlign.left,
    this.wordDictionary,
    this.lineHeightFactor,
  }) : spans = List.unmodifiable(spans);

  @override
  void layout(
    pw.Context context,
    pw.BoxConstraints constraints, {
    bool parentUsesSize = false,
  }) {
    final base = pw.Theme.of(context).defaultTextStyle.merge(style);
    final doc = context.page.pdfDocument;
    final siemreap = khmerFontFamily == KhmerFontFamily.siemreap;
    final metrics = siemreap
        ? const KhmerLineMetrics(fontAscent: 2150, fontDescent: -1050)
        : const KhmerLineMetrics();
    final breaker = KhmerLineBreaker(lineMetrics: metrics);
    final factor = lineHeightFactor ?? base.height ?? 1.0;
    if (!factor.isFinite || factor <= 0) {
      throw ArgumentError.value(factor, 'lineHeightFactor');
    }
    _styles = [];
    var offset = 0;
    var ascent = 0.0;
    var descent = 0.0;
    for (final span in spans) {
      if (span.text.isEmpty) continue;
      final resolved = base.merge(span.style);
      final size = resolved.fontSize ?? 12.0;
      if (!size.isFinite || size <= 0) {
        throw ArgumentError.value(size, 'fontSize');
      }
      final bold = resolved.fontWeight == pw.FontWeight.bold;
      final shaper = switch (khmerFontFamily) {
        KhmerFontFamily.moul => KhmerFontCache.getOrCreateMoulShaper(),
        KhmerFontFamily.siemreap =>
          bold
              ? KhmerFontCache.getOrCreateSiemreapBoldShaper()
              : KhmerFontCache.getOrCreateSiemreapShaper(),
        KhmerFontFamily.battambang =>
          bold
              ? KhmerFontCache.getOrCreateBoldShaper()
              : KhmerFontCache.getOrCreateShaper(),
      };
      final font = switch (khmerFontFamily) {
        KhmerFontFamily.moul => KhmerFontCache.getOrCreateMoulFont(doc),
        KhmerFontFamily.siemreap =>
          bold
              ? KhmerFontCache.getOrCreateSiemreapBoldFont(doc)
              : KhmerFontCache.getOrCreateSiemreapFont(doc),
        KhmerFontFamily.battambang =>
          bold
              ? KhmerFontCache.getOrCreateBoldFont(doc)
              : KhmerFontCache.getOrCreateFont(doc),
      };
      final latin =
          resolved.font?.getFont(context) ??
          (bold ? PdfFont.helveticaBold(doc) : PdfFont.helvetica(doc));
      _styles.add(
        _ResolvedSpan(
          offset,
          offset + span.text.length,
          shaper,
          font,
          latin,
          size,
          resolved.color,
        ),
      );
      offset += span.text.length;
      ascent = math.max(ascent, metrics.calculateLineAscent(size, latin));
      descent = math.max(descent, metrics.calculateLineDescent(size, latin));
    }
    _lineHeight = (ascent + descent) * factor;
    _baseline = ascent + (_lineHeight - ascent - descent) / 2;
    _lines = [];
    final text = spans.map((s) => s.text).join();
    var paragraphOffset = 0;
    final maxWidth = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : double.infinity;
    if (text.isNotEmpty) {
      for (final paragraph in KhmerRunSegmenter.splitParagraphs(text)) {
        final end = paragraphOffset + paragraph.length;
        // Validate style boundaries against full unstyled Khmer runs before
        // shaping individual style slices. Never split a combining cluster.
        for (final token in KhmerRunSegmenter.segmentParagraph(
          paragraph,
          paragraphOffset,
        )) {
          if (token.type != KhmerLayoutTokenType.khmer) continue;
          final boundaries = _styles.where(
            (s) => s.end > token.sourceStart && s.end < token.sourceEnd,
          );
          if (boundaries.isEmpty) continue;
          // Check both audited weights to preserve cluster integrity.
          final shapers = _styles
              .where(
                (s) => s.start < token.sourceEnd && s.end > token.sourceStart,
              )
              .map((s) => s.shaper)
              .toSet();
          for (final shaper in shapers) {
            final ends = shaper
                .shapeText(token.text)
                .clusters
                .map((c) => c.sourceEnd + token.sourceStart)
                .toSet();
            if (boundaries.any((s) => !ends.contains(s.end))) {
              throw ArgumentError(
                'A KhmerTextSpan boundary splits a Khmer shaping cluster.',
              );
            }
          }
        }
        final clusters = <KhmerLayoutCluster>[];
        for (final span in _styles) {
          final from = math.max(span.start, paragraphOffset);
          final to = math.min(span.end, end);
          if (from >= to) continue;
          // Never split a UTF-16 surrogate pair (e.g. an emoji).
          if (from > 0 &&
              text.codeUnitAt(from) >= 0xDC00 &&
              text.codeUnitAt(from) <= 0xDFFF &&
              text.codeUnitAt(from - 1) >= 0xD800 &&
              text.codeUnitAt(from - 1) <= 0xDBFF) {
            throw ArgumentError(
              'A KhmerTextSpan boundary splits a Unicode character.',
            );
          }
          final layout = breaker.layout(
            text: text.substring(from, to),
            shaper: span.shaper,
            fontSize: span.size,
            latinFont: span.latin,
          );
          for (final line in layout.lines) {
            clusters.addAll(line.clusters.map((c) => c.shifted(from)));
          }
        }
        if (clusters.isEmpty) {
          _lines.add(
            KhmerLayoutLine(
              clusters: const [],
              visualWidth: 0,
              totalWidth: 0,
              height: _lineHeight,
              baseline: _baseline,
              sourceStart: paragraphOffset,
              sourceEnd: paragraphOffset,
            ),
          );
        } else {
          _lines.addAll(
            breaker.wrapParagraphClusters(
              wordDictionary?.preferWordBreaks(clusters) ?? clusters,
              maxWidth: maxWidth,
              lineHeight: _lineHeight,
              baselineOffset: _baseline,
            ),
          );
        }
        paragraphOffset = end + (text.startsWith('\r\n', end) ? 2 : 1);
      }
    }
    final width = _lines.fold(0.0, (w, line) => math.max(w, line.visualWidth));
    final justify =
        textAlign == pw.TextAlign.justify &&
        constraints.hasBoundedWidth &&
        _lines.any((l) => !l.isParagraphEnd && l.justificationGapCount > 0);
    box = PdfRect.fromPoints(
      PdfPoint.zero,
      constraints.constrain(
        PdfPoint(justify ? maxWidth : width, _lines.length * _lineHeight),
      ),
    );
  }

  @override
  void paint(pw.Context context) {
    super.paint(context);
    for (var i = 0; i < _lines.length; i++) {
      final line = _lines[i];
      final diff = math.max(0.0, box!.width - line.visualWidth);
      var x =
          box!.left +
          (textAlign == pw.TextAlign.center
              ? diff / 2
              : textAlign == pw.TextAlign.right || textAlign == pw.TextAlign.end
              ? diff
              : 0);
      final y = box!.top - i * _lineHeight - _baseline;
      final gaps = !line.isParagraphEnd && textAlign == pw.TextAlign.justify
          ? line.justificationGapCount
          : 0;
      final extra = gaps > 0 ? diff / gaps : 0.0;
      final first = line.clusters.indexWhere((c) => !c.isWhitespace);
      final last = line.clusters.lastIndexWhere((c) => !c.isWhitespace);
      var from = 0;
      while (from < line.clusters.length) {
        final span = _styles.firstWhere(
          (s) =>
              line.clusters[from].sourceStart >= s.start &&
              line.clusters[from].sourceStart < s.end,
        );
        var to = from + 1;
        while (to < line.clusters.length &&
            line.clusters[to].sourceStart < span.end) {
          to++;
        }
        // Split at gaps so the original requested space is preserved.
        final group = line.clusters.sublist(from, to);
        var groupStart = 0;
        for (var j = 0; j < group.length; j++) {
          final gap =
              extra > 0 &&
              from + j > first &&
              from + j < last &&
              group[j].type == KhmerLayoutTokenType.space;
          if (!gap && j != group.length - 1) continue;
          final chunk = group.sublist(groupStart, j + 1);
          final width = chunk.fold(0.0, (w, c) => w + c.width);
          final fragment = KhmerLayoutLine(
            clusters: chunk,
            visualWidth: width,
            totalWidth: width,
            height: _lineHeight,
            baseline: _baseline,
            sourceStart: chunk.first.sourceStart,
            sourceEnd: chunk.last.sourceEnd,
          );
          context.canvas.setFillColor(span.color ?? PdfColors.black);
          for (final run in fragment.getVisualRuns(
            span.shaper.metrics.unitsPerEm,
            latinFont: span.latin,
          )) {
            if (run.kind == KhmerVisualRunKind.khmer) {
              span.font.drawShapedRun(
                context.page,
                context.canvas,
                run.shapedRun!,
                x: x,
                y: y,
                fontSize: span.size,
              );
            } else if (run.text.isNotEmpty) {
              context.canvas.drawString(span.latin, span.size, run.text, x, y);
            }
            x += run.width;
          }
          if (gap) x += extra;
          groupStart = j + 1;
        }
        from = to;
      }
    }
  }
}

class _ResolvedSpan {
  final int start, end;
  final BattambangShaper shaper;
  final KhmerPdfFont font;
  final PdfFont latin;
  final double size;
  final PdfColor? color;
  const _ResolvedSpan(
    this.start,
    this.end,
    this.shaper,
    this.font,
    this.latin,
    this.size,
    this.color,
  );
}
