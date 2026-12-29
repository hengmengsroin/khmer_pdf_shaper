import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import '../font/battambang_font_data.dart';
import '../font/battambang_bold_font_data.dart';
import '../font/font_binary_validator.dart';
import '../font/siemreap_font_data.dart';
import '../font/moul_font_data.dart';
import '../font/siemreap_bold_font_data.dart';
import '../shaper/battambang_shaper.dart';
import 'khmer_pdf_font.dart';

/// Document-scoped cache for [KhmerPdfFont] instances and immutable shaper cache.
class KhmerFontCache {
  KhmerFontCache._();

  static final Expando<KhmerPdfFont> _documentFonts = Expando<KhmerPdfFont>();
  static final Expando<KhmerPdfFont> _documentBoldFonts =
      Expando<KhmerPdfFont>();
  static BattambangShaper? _cachedBattambangShaper;
  static BattambangShaper? _cachedBoldShaper;
  static final Expando<KhmerPdfFont> _documentSiemreapFonts =
      Expando<KhmerPdfFont>();
  static BattambangShaper? _cachedSiemreapShaper;

  static BattambangShaper getOrCreateSiemreapShaper() =>
      _cachedSiemreapShaper ??=
          BattambangShaper.fromSiemreapBytes(getBundledSiemreapBytes());

  static KhmerPdfFont getOrCreateSiemreapFont(PdfDocument document) =>
      _documentSiemreapFonts[document] ??= KhmerPdfFont(
        document,
        ByteData.sublistView(getBundledSiemreapBytes()),
      );

  static final Expando<KhmerPdfFont> _documentSiemreapBoldFonts =
      Expando<KhmerPdfFont>();
  static BattambangShaper? _cachedSiemreapBoldShaper;

  static BattambangShaper getOrCreateSiemreapBoldShaper() =>
      _cachedSiemreapBoldShaper ??= BattambangShaper.fromSiemreapBytes(
          getBundledSiemreapBoldBytes(),
          bold: true);

  static KhmerPdfFont getOrCreateSiemreapBoldFont(PdfDocument document) =>
      _documentSiemreapBoldFonts[document] ??= KhmerPdfFont(
        document,
        ByteData.sublistView(getBundledSiemreapBoldBytes()),
      );

  static final Expando<KhmerPdfFont> _documentMoulFonts =
      Expando<KhmerPdfFont>();
  static BattambangShaper? _cachedMoulShaper;

  static BattambangShaper getOrCreateMoulShaper() => _cachedMoulShaper ??=
      BattambangShaper.fromMoulBytes(getBundledMoulBytes());

  static KhmerPdfFont getOrCreateMoulFont(PdfDocument document) =>
      _documentMoulFonts[document] ??= KhmerPdfFont(
        document,
        ByteData.sublistView(getBundledMoulBytes()),
      );

  /// Returns the bundled Battambang font bytes (decoded once and cached in memory).
  static Uint8List get bundledFontBytes => getBundledBattambangBytes();

  /// Returns the cached immutable [BattambangShaper], initializing it if needed.
  static BattambangShaper getOrCreateShaper([Uint8List? fontBytes]) {
    final bytes = fontBytes ?? bundledFontBytes;
    if (fontBytes == null || identical(bytes, bundledFontBytes)) {
      return _cachedBattambangShaper ??= BattambangShaper.fromBytes(bytes);
    }
    return BattambangShaper.fromBytes(bytes);
  }

  /// Lazily initializes the independent bold shaper with its own metrics.
  static BattambangShaper getOrCreateBoldShaper() => _cachedBoldShaper ??=
      BattambangShaper.fromBytes(getBundledBattambangBoldBytes());

  /// Returns or creates a document-scoped [KhmerPdfFont] strictly tied to [document].
  static KhmerPdfFont getOrCreateFont(PdfDocument document,
      [ByteData? fontBytes]) {
    if (fontBytes != null) {
      final bytes = fontBytes.buffer
          .asUint8List(fontBytes.offsetInBytes, fontBytes.lengthInBytes);
      if (FontBinaryValidator.identifySupportedFont(bytes) ==
          BattambangFace.bold) {
        return getOrCreateBoldFont(document);
      }
    }
    var font = _documentFonts[document];
    if (font == null) {
      final bytes = fontBytes ?? ByteData.sublistView(bundledFontBytes);
      font = KhmerPdfFont(document, bytes);
      _documentFonts[document] = font;
    }
    return font;
  }

  /// Each document has a separate bold CID registry and subset.
  static KhmerPdfFont getOrCreateBoldFont(PdfDocument document) =>
      _documentBoldFonts[document] ??= KhmerPdfFont(
        document,
        ByteData.sublistView(getBundledBattambangBoldBytes()),
      );
}
