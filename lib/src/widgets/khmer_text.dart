import 'dart:math' as math;
import 'dart:typed_data';

import 'package:meta/meta.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../layout/khmer_layout_model.dart';
import '../layout/khmer_line_breaker.dart';
import '../layout/khmer_line_metrics.dart';
import '../layout/khmer_text_typography.dart';
import '../layout/khmer_word_dictionary.dart';
import '../pdf/khmer_font_cache.dart';
import '../pdf/khmer_pdf_font.dart';
import '../shaper/battambang_shaper.dart';

/// Audited Khmer font family; Battambang remains the compatible default.
/// Siemreap supports the exact audited Regular and Bold faces.
/// Moul has one authentic display face, reused when bold is requested.
enum KhmerFontFamily { battambang, siemreap, moul }

/// Controls how a limited text layout displays omitted content.
enum KhmerTextOverflow {
  /// Preserve the original horizontal behavior; [KhmerText.maxLines]
  /// omits extra lines without a marker.
  visible,

  /// Show a measured ellipsis on a truncated or over-wide line.
  ellipsis,
}

/// A `package:pdf` widget that lays out and renders correctly shaped Khmer,
/// Latin, and mixed-script text in PDF documents.
///
/// ### Font Contract & Shaping
/// Khmer text runs use the audited family (Battambang by default) and Regular or Bold face
/// OpenType shaping engine and embedded with document-scoped CID/ToUnicode
/// structures ensuring visual rendering fidelity, copy-paste extraction,
/// and PDF searchability.
///
/// Non-Khmer text runs (Latin, numbers, symbols) are rendered using [pw.TextStyle.font]
/// when supplied by the caller, or the default `package:pdf` Latin font (Helvetica).
/// Use `pw.TextStyle(fontWeight: pw.FontWeight.bold)` for real Khmer bold.
/// Note: `style.font` does NOT replace the Khmer shaping font.
///
/// ### Line Breaking & Layout
/// Text wraps at natural space boundaries (`SPACE`, `ZWSP`) and falls back
/// to cluster-safe boundaries. The layout engine guarantees that line breaks
/// NEVER occur inside a complex shaping syllable cluster.
///
/// ### MultiPage Behavior
/// Set [spanPages] to true on a direct child of `pw.MultiPage` to split its
/// wrapped lines across page boundaries. The default remains non-spanning,
/// suitable for table cells, headers, and fixed-layout pages.
///
/// ### Non-Khmer Fallback
/// Non-Khmer characters that cannot be encoded by the default Latin Type1 font
/// (e.g., emojis, Cyrillic, Arabic) deterministically fall back to `'?'`.
/// To render non-Latin scripts alongside Khmer, supply a Unicode `PdfFont` in [style].
class KhmerText extends pw.Widget with pw.SpanningWidget {
  /// Text string to render.
  final String text;

  final KhmerFontFamily khmerFontFamily;

  /// Optional dictionary for preferred word breaks; null preserves legacy wrapping.
  final KhmerWordDictionary? wordDictionary;

  /// Optional typography styling.
  ///
  /// Supported properties:
  /// - [pw.TextStyle.fontSize]: font size in points (default: 12.0). Must be positive.
  /// - [pw.TextStyle.color]: fill color of the text.
  /// - [pw.TextStyle.font]: font used for non-Khmer (Latin/numeric/punctuation) runs.
  ///   Note: `style.font` does NOT replace the Khmer shaping font.
  /// - [pw.TextStyle.fontWeight]: selects the authentic Regular or Bold face of the chosen Khmer family.
  /// - [pw.TextStyle.height]: line height factor (if [lineHeightFactor] is not provided).
  final pw.TextStyle? style;

  /// Text alignment (left, center, right, start, end).
  ///
  /// Defaults to [pw.TextAlign.left]. Under LTR reading direction,
  /// [pw.TextAlign.start] aligns left and [pw.TextAlign.end] aligns right.
  /// [pw.TextAlign.justify] expands existing internal U+0020 spaces on
  /// wrapped, non-final paragraph lines. Unspaced lines remain left-aligned.
  final pw.TextAlign textAlign;

  /// Line height scaling factor.
  ///
  /// Overrides [pw.TextStyle.height] if provided.
  final double? lineHeightFactor;

  /// Opt in to whole-line pagination as a direct `pw.MultiPage` body child.
  /// Use a separate instance for each paragraph; nested table/flex cells are
  /// not supported by the PDF engine's spanning protocol.
  final bool spanPages;

  /// Optional positive line limit for the entire paragraph, across pages.
  /// A fixed-height non-spanning box may further reduce the visible count.
  final int? maxLines;

  /// How to indicate omitted lines or a horizontally over-wide atomic token.
  /// Default preserves existing non-ellipsized behavior.
  final KhmerTextOverflow overflow;

  final KhmerPdfFont? _font;
  final ByteData? _fontBytes;
  final BattambangShaper? _shaper;

  /// Creates a [KhmerText] widget for rendering Khmer and mixed-script text.
  KhmerText(
    this.text, {
    this.style,
    this.wordDictionary,
    this.khmerFontFamily = KhmerFontFamily.battambang,
    this.textAlign = pw.TextAlign.left,
    this.lineHeightFactor,
    this.spanPages = false,
    this.maxLines,
    this.overflow = KhmerTextOverflow.visible,
  }) : _font = null,
       _fontBytes = null,
       _shaper = null;

  /// Internal constructor used for testing and dependency injection.
  @internal
  KhmerText.internal(
    this.text, {
    this.style,
    this.wordDictionary,
    this.textAlign = pw.TextAlign.left,
    this.lineHeightFactor,
    this.spanPages = false,
    this.maxLines,
    this.overflow = KhmerTextOverflow.visible,
    KhmerPdfFont? font,
    ByteData? fontBytes,
    BattambangShaper? shaper,
  }) : khmerFontFamily = KhmerFontFamily.battambang,
       _font = font,
       _fontBytes = fontBytes,
       _shaper = shaper;

  KhmerTextLayout? _layout;
  late pw.TextStyle _effectiveStyle;
  late BattambangShaper _effectiveShaper;
  PdfFont? _effectiveLatinFont;
  final _spanContext = _KhmerSpanContext();
  bool _spanLifecycleStarted = false;
  double? _spanWidth;
  double? _spanHeightFactor;
  PdfDocument? _spanDocument;
  pw.FontWeight? _spanWeight;

  @override
  bool get canSpan => spanPages;

  @override
  bool get hasMoreWidgets =>
      spanPages && _spanContext.endLine < (_layout?.lines.length ?? 0);

  @override
  pw.WidgetContext saveContext() {
    _spanLifecycleStarted = true;
    return _spanContext;
  }

  @override
  void restoreContext(pw.WidgetContext context) {
    // MultiPage advances the continuation only after committing a fragment.
    // Its post-processing passes instead apply the saved start/end directly.
    final saved = context as _KhmerSpanContext;
    final previousStart = saved.startLine;
    final previousEnd = saved.endLine;
    _spanContext
      ..startLine = previousEnd
      ..endLine = previousEnd
      ..previousEmpty = previousStart == previousEnd;
  }

  @override
  void layout(
    pw.Context context,
    pw.BoxConstraints constraints, {
    bool parentUsesSize = false,
  }) {
    if (maxLines != null && maxLines! <= 0) {
      throw ArgumentError.value(maxLines, 'maxLines', 'Must be positive.');
    }
    final defaultStyle = pw.Theme.of(context).defaultTextStyle;
    _effectiveStyle = defaultStyle.merge(style);
    final fontSize = _effectiveStyle.fontSize ?? 12.0;
    if (fontSize <= 0 || !fontSize.isFinite) {
      throw ArgumentError.value(
        fontSize,
        'fontSize',
        'Font size must be positive and finite.',
      );
    }

    final effectiveHeightFactor = lineHeightFactor ?? _effectiveStyle.height;
    if (effectiveHeightFactor != null &&
        (effectiveHeightFactor <= 0 || !effectiveHeightFactor.isFinite)) {
      throw ArgumentError.value(
        effectiveHeightFactor,
        'lineHeightFactor',
        'Line height factor must be positive and finite.',
      );
    }

    final latinFont = _resolveLatinFont(context);
    final maxWidth = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : double.infinity;

    if (spanPages && !_spanLifecycleStarted) {
      throw StateError(
        'KhmerText(spanPages: true) must be a direct pw.MultiPage body child.',
      );
    }

    // The span is always measured against the same page width and style.
    // Cache the full logical layout once rather than reshaping the entire
    // paragraph for every page and every MultiPage replay pass.
    if (spanPages && _layout != null) {
      if (!identical(_spanDocument, context.page.pdfDocument) ||
          _spanWidth != maxWidth ||
          _layout!.fontSize != fontSize ||
          _spanHeightFactor != effectiveHeightFactor ||
          _spanWeight != _effectiveStyle.fontWeight ||
          !identical(_effectiveLatinFont, latinFont)) {
        throw StateError(
          'A spanning KhmerText requires a consistent document, width and font.',
        );
      }
    } else {
      _effectiveShaper = _resolveShaper();
      _effectiveLatinFont = latinFont;
      final breaker = khmerFontFamily == KhmerFontFamily.siemreap
          ? const KhmerLineBreaker(
              lineMetrics: KhmerLineMetrics(
                fontAscent: 2150,
                fontDescent: -1050,
                unitsPerEm: 2048,
              ),
            )
          : const KhmerLineBreaker();
      _layout = breaker.layout(
        text: text,
        shaper: _effectiveShaper,
        fontSize: fontSize,
        latinFont: latinFont,
        maxWidth: maxWidth,
        lineHeightFactor: effectiveHeightFactor,
        wordDictionary: wordDictionary,
      );
      if (maxLines != null || overflow == KhmerTextOverflow.ellipsis) {
        var limit = maxLines;
        final natural = _layout!;
        // Page height is a fragment constraint for a spanning widget, not
        // a truncation constraint. A fixed box can instead limit whole lines.
        if (!spanPages &&
            constraints.hasBoundedHeight &&
            natural.height > constraints.maxHeight) {
          final lineHeight = natural.lineHeight;
          if (!lineHeight.isFinite || lineHeight <= 0) {
            throw StateError(
              'KhmerText line height must be positive and finite.',
            );
          }
          var fit = math.max(0, (constraints.maxHeight / lineHeight).floor());
          if (fit > 0 && fit * lineHeight > constraints.maxHeight) fit--;
          limit = limit == null ? fit : math.min(limit, fit);
        }
        _layout = limitKhmerLayout(
          layout: natural,
          source: text,
          latinFont: latinFont!,
          unitsPerEm: _effectiveShaper.metrics.unitsPerEm,
          maxWidth: maxWidth,
          maxLines: limit,
          ellipsis: overflow == KhmerTextOverflow.ellipsis,
        );
      }
      if (spanPages) {
        _spanDocument = context.page.pdfDocument;
        _spanWidth = maxWidth;
        _spanHeightFactor = effectiveHeightFactor;
        _spanWeight = _effectiveStyle.fontWeight;
      }
    }

    final layoutResult = _layout!;
    var height = layoutResult.height;
    if (spanPages) {
      final remaining = layoutResult.lines.length - _spanContext.startLine;
      final lineHeight = layoutResult.lineHeight;
      if (!lineHeight.isFinite || lineHeight <= 0) {
        throw StateError('KhmerText line height must be positive and finite.');
      }
      var count = remaining;
      if (constraints.hasBoundedHeight &&
          remaining * lineHeight > constraints.maxHeight) {
        count = math.max(0, (constraints.maxHeight / lineHeight).floor());
        // Floating-point rounding must not place a line outside the box.
        if (count > 0 && count * lineHeight > constraints.maxHeight) count--;
      }
      if (remaining > 0 && count == 0 && _spanContext.previousEmpty) {
        // No full line fits on two successive pages. Do not rely on
        // MultiPage.maxPages (which is debug-only in some pdf versions).
        throw StateError(
          'A KhmerText line cannot fit on the available PDF page.',
        );
      }
      _spanContext.endLine = _spanContext.startLine + count;
      height = count * lineHeight;
    }
    final justifyWidth =
        textAlign == pw.TextAlign.justify &&
        constraints.hasBoundedWidth &&
        layoutResult.lines.any(
          (line) => !line.isParagraphEnd && line.justificationGapCount > 0,
        );
    final naturalSize = PdfPoint(
      justifyWidth ? maxWidth : layoutResult.width,
      height,
    );
    box = PdfRect.fromPoints(PdfPoint.zero, constraints.constrain(naturalSize));
  }

  @override
  void paint(pw.Context context) {
    super.paint(context);
    final layout = _layout;
    if (layout == null || layout.lines.isEmpty) return;
    final startLine = spanPages ? _spanContext.startLine : 0;
    final endLine = spanPages ? _spanContext.endLine : layout.lines.length;
    if (startLine == endLine) return;

    final effectiveKhmerFont = _resolveFont(context.page.pdfDocument);
    final latinFont =
        _effectiveLatinFont ?? PdfFont.helvetica(context.page.pdfDocument);

    if (_effectiveStyle.color != null) {
      context.canvas.setFillColor(_effectiveStyle.color!);
    }

    final unitsPerEm = _effectiveShaper.metrics.unitsPerEm;

    for (int i = startLine; i < endLine; i++) {
      final line = layout.lines[i];
      if (line.clusters.isEmpty) continue;

      final lineX = _calculateLineX(line.visualWidth);
      final lineY =
          box!.top -
          ((i - startLine) * layout.lineHeight) -
          layout.baselineOffset;

      final gapCount = textAlign == pw.TextAlign.justify && !line.isParagraphEnd
          ? line.justificationGapCount
          : 0;
      final extra = gapCount > 0 && box!.width > line.visualWidth
          ? (box!.width - line.visualWidth) / gapCount
          : 0.0;
      final visualRuns = line.getVisualRuns(
        unitsPerEm,
        latinFont: latinFont,
        extraSpaceWidth: extra,
      );
      double currentX = lineX;

      for (final run in visualRuns) {
        if (run.kind == KhmerVisualRunKind.khmer) {
          if (run.shapedRun != null && run.shapedRun!.glyphs.isNotEmpty) {
            effectiveKhmerFont.drawShapedRun(
              context.page,
              context.canvas,
              run.shapedRun!,
              x: currentX,
              y: lineY,
              fontSize: layout.fontSize,
            );
          }
        } else {
          if (run.text.isNotEmpty) {
            context.canvas.drawString(
              latinFont,
              layout.fontSize,
              run.text,
              currentX,
              lineY,
            );
          }
        }
        currentX += run.width + run.extraSpaceAfter;
      }
    }
  }

  double _calculateLineX(double visualWidth) {
    final availableWidth = box!.width;
    final diff = availableWidth - visualWidth;

    switch (textAlign) {
      case pw.TextAlign.right:
      case pw.TextAlign.end:
        return box!.left + (diff > 0 ? diff : 0.0);
      case pw.TextAlign.center:
        return box!.left + (diff > 0 ? diff / 2.0 : 0.0);
      case pw.TextAlign.left:
      case pw.TextAlign.start:
      case pw.TextAlign.justify:
        return box!.left;
    }
  }

  PdfFont? _resolveLatinFont(pw.Context context) {
    if (_effectiveStyle.font != null) {
      return _effectiveStyle.font!.getFont(context);
    }
    return PdfFont.helvetica(context.page.pdfDocument);
  }

  BattambangShaper _resolveShaper() {
    if (khmerFontFamily == KhmerFontFamily.moul) {
      return KhmerFontCache.getOrCreateMoulShaper();
    }
    if (khmerFontFamily == KhmerFontFamily.siemreap) {
      return _effectiveStyle.fontWeight == pw.FontWeight.bold
          ? KhmerFontCache.getOrCreateSiemreapBoldShaper()
          : KhmerFontCache.getOrCreateSiemreapShaper();
    }
    if (_shaper != null) return _shaper!;
    if (_fontBytes != null) {
      final uint8 = _fontBytes!.buffer.asUint8List(
        _fontBytes!.offsetInBytes,
        _fontBytes!.lengthInBytes,
      );
      return KhmerFontCache.getOrCreateShaper(uint8);
    }
    if (_font != null) {
      final uint8 = _font!.font.bytes.buffer.asUint8List();
      return KhmerFontCache.getOrCreateShaper(uint8);
    }
    return _effectiveStyle.fontWeight == pw.FontWeight.bold
        ? KhmerFontCache.getOrCreateBoldShaper()
        : KhmerFontCache.getOrCreateShaper();
  }

  KhmerPdfFont _resolveFont(PdfDocument document) {
    if (khmerFontFamily == KhmerFontFamily.moul) {
      return KhmerFontCache.getOrCreateMoulFont(document);
    }
    if (khmerFontFamily == KhmerFontFamily.siemreap) {
      return _effectiveStyle.fontWeight == pw.FontWeight.bold
          ? KhmerFontCache.getOrCreateSiemreapBoldFont(document)
          : KhmerFontCache.getOrCreateSiemreapFont(document);
    }
    if (_font != null) return _font!;
    if (_fontBytes != null) {
      return KhmerFontCache.getOrCreateFont(document, _fontBytes!);
    }
    return _effectiveStyle.fontWeight == pw.FontWeight.bold
        ? KhmerFontCache.getOrCreateBoldFont(document)
        : KhmerFontCache.getOrCreateFont(document);
  }
}

/// Snapshot of a logical paragraph fragment. The PDF engine first measures,
/// then replays saved fragments when painting; never advance during paint.
class _KhmerSpanContext extends pw.WidgetContext {
  int startLine = 0;
  int endLine = 0;
  bool previousEmpty = false;

  @override
  void apply(covariant _KhmerSpanContext other) {
    startLine = other.startLine;
    endLine = other.endLine;
    previousEmpty = other.previousEmpty;
  }

  @override
  pw.WidgetContext clone() => _KhmerSpanContext()..apply(this);
}
