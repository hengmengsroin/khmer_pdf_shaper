import 'dart:math' as math;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../layout/khmer_word_dictionary.dart';
import 'khmer_text.dart';

/// A text table with shaped Khmer cells and a repeating header.
///
/// Place this table directly in a [pw.MultiPage] build list. Entire rows move
/// to the next page; cells wrap at legal Khmer cluster boundaries. A header
/// and one body row must fit on a fresh page. Oversized rows fail explicitly
/// rather than silently dropping content or generating unlimited pages.
class KhmerTable extends pw.Table {
  KhmerTable({
    required List<String> headers,
    required List<List<String>> rows,
    KhmerFontFamily khmerFontFamily = KhmerFontFamily.battambang,
    KhmerFontFamily? headerFontFamily,
    KhmerWordDictionary? wordDictionary,
    pw.TextStyle? cellStyle,
    pw.TextStyle? headerStyle,
    pw.EdgeInsets cellPadding = const pw.EdgeInsets.all(5),
    Map<int, pw.TextAlign> columnAlignments = const {},
    Map<int, pw.TableColumnWidth>? columnWidths,
    super.border,
    pw.BoxDecoration? headerDecoration,
    pw.BoxDecoration? rowDecoration,
    pw.BoxDecoration? oddRowDecoration,
  }) : super(
         children: _buildRows(
           headers,
           rows,
           khmerFontFamily,
           headerFontFamily ?? khmerFontFamily,
           wordDictionary,
           cellStyle,
           headerStyle,
           cellPadding,
           columnAlignments,
           headerDecoration,
           rowDecoration,
           oddRowDecoration,
         ),
         columnWidths: columnWidths == null
             ? null
             : Map.unmodifiable(columnWidths),
         defaultColumnWidth: const pw.FlexColumnWidth(),
       );

  static List<pw.TableRow> _buildRows(
    List<String> headers,
    List<List<String>> rows,
    KhmerFontFamily family,
    KhmerFontFamily headerFamily,
    KhmerWordDictionary? dictionary,
    pw.TextStyle? cellStyle,
    pw.TextStyle? headerStyle,
    pw.EdgeInsets padding,
    Map<int, pw.TextAlign> alignments,
    pw.BoxDecoration? headerDecoration,
    pw.BoxDecoration? rowDecoration,
    pw.BoxDecoration? oddRowDecoration,
  ) {
    if (headers.isEmpty) {
      throw ArgumentError.value(
        headers,
        'headers',
        'At least one column is required.',
      );
    }
    for (var i = 0; i < rows.length; i++) {
      if (rows[i].length != headers.length) {
        throw ArgumentError(
          'Row ${i + 1} must contain exactly ${headers.length} cells.',
        );
      }
    }
    List<pw.Widget> cells(List<String> values, bool header) => [
      for (var i = 0; i < values.length; i++)
        pw.Padding(
          padding: padding,
          child: KhmerText(
            values[i],
            khmerFontFamily: header ? headerFamily : family,
            wordDictionary: dictionary,
            style: header
                ? (cellStyle ?? const pw.TextStyle())
                      .merge(const pw.TextStyle(fontWeight: pw.FontWeight.bold))
                      .merge(headerStyle)
                : cellStyle,
            textAlign: alignments[i] ?? pw.TextAlign.left,
          ),
        ),
    ];

    return [
      pw.TableRow(
        repeat: true,
        children: cells(headers, true),
        decoration: headerDecoration,
      ),
      for (var i = 0; i < rows.length; i++)
        pw.TableRow(
          children: cells(rows[i], false),
          decoration: i.isOdd
              ? oddRowDecoration ?? rowDecoration
              : rowDecoration,
        ),
    ];
  }

  bool _previousEmpty = false;
  bool _emptyFragment = false;
  bool _spanningStarted = false;

  pw.TableContext get _tableContext => super.saveContext() as pw.TableContext;

  @override
  bool get hasMoreWidgets => _tableContext.lastLine < children.length;

  @override
  pw.WidgetContext saveContext() {
    _spanningStarted = true;
    final current = _tableContext;
    return _KhmerTableContext(
        previousEmpty: _previousEmpty,
        emptyFragment: _emptyFragment,
      )
      ..firstLine = current.firstLine
      ..lastLine = current.lastLine;
  }

  @override
  void restoreContext(pw.TableContext context) {
    final saved = context as _KhmerTableContext;
    super.restoreContext(saved);
    _previousEmpty = saved.emptyFragment;
    _emptyFragment = false;
  }

  @override
  void applyContext(pw.WidgetContext context) {
    final saved = context as _KhmerTableContext;
    _tableContext.apply(saved);
    _previousEmpty = saved.previousEmpty;
    _emptyFragment = saved.emptyFragment;
  }

  @override
  void layout(
    pw.Context context,
    pw.BoxConstraints constraints, {
    bool parentUsesSize = false,
  }) {
    if (!constraints.hasBoundedWidth || constraints.maxWidth <= 0) {
      throw StateError('KhmerTable needs a finite positive table width.');
    }
    final state = _tableContext;
    final start = state.firstLine;
    super.layout(context, constraints, parentUsesSize: parentUsesSize);
    _emptyFragment = false;
    if (!constraints.hasBoundedHeight || state.lastLine >= children.length) {
      return;
    }
    if (!_spanningStarted) {
      throw StateError(
        'A multi-page KhmerTable must be a direct pw.MultiPage body child.',
      );
    }
    if (state.lastLine <= math.max(start, 1)) {
      // The header alone is not useful; defer both header and row together.
      // Store this on the fragment context so layout replay is deterministic.
      if (_previousEmpty) {
        throw StateError(
          'KhmerTable header and row cannot fit on the available PDF page.',
        );
      }
      state.lastLine = start;
      _emptyFragment = true;
      box = PdfRect.zero;
    }
  }

  @override
  void paint(pw.Context context) {
    if (!_emptyFragment) super.paint(context);
  }
}

class _KhmerTableContext extends pw.TableContext {
  _KhmerTableContext({
    required this.previousEmpty,
    required this.emptyFragment,
  });

  final bool previousEmpty;
  final bool emptyFragment;

  @override
  pw.WidgetContext clone() =>
      _KhmerTableContext(
          previousEmpty: previousEmpty,
          emptyFragment: emptyFragment,
        )
        ..firstLine = firstLine
        ..lastLine = lastLine;
}
