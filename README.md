# Khmer PDF Shaper

A pure Dart package for rendering complex Khmer Unicode text correctly in PDF documents (`package:pdf`), featuring OpenType GSUB shaping, mixed-script layout, cluster-safe wrapping, TrueType glyph subsetting, and searchable/copyable `ToUnicode` PDF embedding.

---

## 🎯 What Problem This Solves

Khmer is an Indic-derived Brahmic script with complex rendering rules:

- Subscript consonants (*Coeng* / ជើង) reorder or transform into distinct below-base/post-base glyph forms.
- Pre-base vowels (e.g. `U+17C1` េ) must reorder visually to the left of base consonants.
- Multi-part split vowels (e.g. `U+17C4` ោ) decompose into separate pre-base and post-base glyphs.
- Above/below marks stack and reposition dynamically.

Standard PDF generators like `package:pdf` lack an OpenType shaping engine. Passing raw Khmer Unicode to `pw.Text` results in broken glyph sequences, missing subscripts, un-reordered vowels, and illegible text.

`khmer_pdf_shaper` solves this completely in pure Dart with **zero external native dependencies** (no `harfbuzz_ffi`, no `dart:ffi`, no `dart:io` in runtime code paths).

---

## 🚀 Quick Start

Add `khmer_pdf_shaper` and `pdf` to your `pubspec.yaml`:

```yaml
dependencies:
  pdf: ^3.14.0
  khmer_pdf_shaper: ^1.3.0
```

Use `KhmerText` directly in place of `pw.Text`:

```dart
import 'package:khmer_pdf_shaper/khmer_pdf_shaper.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<Uint8List> generatePdf() async {
  final pdf = pw.Document();

  pdf.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (context) => pw.Center(
        child: KhmerText(
          'សួស្តី ពិភពលោក',
          style: const pw.TextStyle(
            fontSize: 24,
            color: PdfColors.indigo900,
          ),
        ),
      ),
    ),
  );

  return await pdf.save();
}
```

No async font loaders, no asset initialization, and no manual font setup required. The bundled **Battambang Regular and Bold** fonts is automatically configured and embedded.

---

## 💡 Features & Usage

### 1. Mixed Khmer + Latin / Numeric Text

`KhmerText` automatically segments mixed text runs into Khmer and Latin/numeric clusters, measuring each with proper font metrics and aligning them along a unified baseline:

```dart
KhmerText(
  'Invoice សួស្តី 123 — Price: \$10.50 កម្ពុជា',
  style: pw.TextStyle(
    fontSize: 14,
    font: pw.Font.helveticaBold(), // Custom font for Latin/digits
  ),
)
```

> **Note on `pw.TextStyle.font`:** `style.font` sets the font for non-Khmer runs (Latin letters, numbers, punctuation). Khmer runs use the audited family selected by `khmerFontFamily` (Battambang by default) and the authentic face selected by `fontWeight` (Moul is single-face).

### Real Khmer Bold

```dart
KhmerText(
  'វិក្កយបត្រ Invoice 1042',
  style: const pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
)
```

This uses the actual Battambang-Bold font, not synthetic strokes. Both faces
have independent shaping metrics and document-scoped font subsets and remain
searchable. Normal weight retains the original Regular face.

### 2. Cluster-Safe Multi-Line Wrapping

Khmer words are traditionally written without spaces. `KhmerText` implements cluster-safe line breaking:

- **Preferred break points:** Space (`U+0020`), Zero-Width Space (`U+200B`), and explicit newlines (`\n`).
- **Fallback break points:** Safely breaks between shaping clusters when text exceeds container width.
- **Integrity guarantee:** Never breaks inside a complex consonant-vowel-subscript cluster.

```dart
pw.Container(
  width: 250,
  child: KhmerText(
    'ភាសាខ្មែរ គឺជាភាសាផ្លូវការរបស់ប្រទេសកម្ពុជា '
    'ហើយត្រូវបានប្រើប្រាស់ដោយប្រជាជនខ្មែរទូទាំងពិភពលោក។',
    style: const pw.TextStyle(fontSize: 12),
    lineHeightFactor: 1.5,
  ),
)
```

### 3. Text Alignment and Overflow

Supports standard horizontal text alignments:

```dart
KhmerText('សួស្តី Left', textAlign: pw.TextAlign.left)
KhmerText('សួស្តី Center', textAlign: pw.TextAlign.center)
KhmerText('សួស្តី Right', textAlign: pw.TextAlign.right)
```

For wrapped paragraphs, `pw.TextAlign.justify` expands only existing
internal breakable spaces. Last lines of paragraphs, non-breaking spaces,
zero-width spaces, and unspaced Khmer clusters are not stretched.

For compact labels and table cells, use a line limit and optional ellipsis:

```dart
pw.Container(
  width: 120,
  child: KhmerText(
    'ផលិតផល ABC-12345678901234567890',
    maxLines: 2,
    overflow: KhmerTextOverflow.ellipsis,
  ),
)
```

`maxLines` limits the whole paragraph, including when spanning pages. In
a bounded non-spanning box, the opt-in limit or ellipsis also respects the
available height. Ellipsis preserves complete Khmer shaping clusters; a
printable ASCII product code can be shortened at a character boundary.
Other non-Khmer tokens remain atomic. If the marker cannot fit, the layout
emits no text for that line. Selectable PDF text contains only rendered
content, not the omitted source. Without these options, previous fixed-layout
behavior is unchanged.

### 4. MultiPage Document Support

For a long paragraph, opt in to page spanning with `spanPages: true`:

```dart
pdf.addPage(
  pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    maxPages: 100,
    header: (context) => KhmerText('របាយការណ៍'),
    footer: (context) => pw.Text('Page ${context.pageNumber}'),
    build: (context) => [
      KhmerText(
        longKhmerText,
        spanPages: true,
        style: const pw.TextStyle(fontSize: 14),
      ),
      KhmerText('ចប់'),
    ],
  ),
);
```

Whole laid-out lines resume on the next page without splitting Khmer clusters.
Remaining room, headers, footers, empty paragraphs and subsequent widgets are
respected. The same paragraph is shaped once rather than once per page.
The default `spanPages: false` retains existing fixed-layout behavior, including
table cells and header/footer widgets. Place the spanning text directly in
the `MultiPage.build` list; do not nest it inside a table, row, column or a
fixed-height container. Use distinct widget instances for separate paragraphs.
If a line cannot fit on successive pages, a descriptive error prevents an
infinite pagination loop. A single oversized horizontal atom can still exceed
its column (the preexisting wrapping limitation).

---

## 🌐 Platform Compatibility

| Platform | Supported | Notes |
| :--- | :---: | :--- |
| **Flutter Mobile (iOS & Android)** | ✅ | Zero configuration |
| **Flutter Desktop (macOS, Windows, Linux)** | ✅ | Zero configuration |
| **Flutter Web** | ✅ | Pure Dart (no `dart:io` or `dart:ffi` runtime dependencies) |
| **Dart CLI / Server Backend** | ✅ | Standalone PDF generation without Flutter engine |

---

## 📊 Feature Parity vs `pw.Text`

| Feature | `pw.Text` | `KhmerText` (v1) | Notes |
| :--- | :---: | :---: | :--- |
| `fontSize` | ✅ | ✅ | Fully supported (must be > 0) |
| `color` | ✅ | ✅ | Fill color applied to all runs |
| `font` (Latin / Numbers) | ✅ | ✅ | Configurable via `pw.TextStyle.font` |
| `font` (Khmer) | ❌ | ✅ | Default Battambang or explicit audited Siemreap face embedded |
| `textAlign` (`left`, `center`, `right`) | ✅ | ✅ | Fully supported |
| `textAlign` (`justify`) | ✅ | ✅ | Expands existing internal spaces on nonfinal wrapped lines |
| Cluster-safe wrapping | ❌ | ✅ | Wraps at Space, ZWSP, or cluster boundaries |
| Explicit newlines (`\n`) | ✅ | ✅ | Preserved and split correctly |
| Mixed Khmer / Latin / Numbers | ❌ | ✅ | Automatic segmentation & baseline alignment |
| MultiPage container | ✅ | ✅ | Renders inside `pw.MultiPage` |
| Page spanning (`SpanningWidget`) | ✅ | ✅ | Opt in with `spanPages: true` as a direct MultiPage body child |
| Searchable & Copyable PDF text | ❌ (broken) | ✅ | Complete `ToUnicode` CMap & CID mapping |

---

## 🔍 Why `pw.Text` Alone Fails for Khmer

When rendering `សួស្តី` (`U+179F U+17BD U+179F U+17D2 U+178F U+17B8`):

1. **Unshaped Subscripts:** `U+17D2` (Coeng) + `U+178F` (Ta) must be substituted with the subscript *Coeng Ta* glyph. `pw.Text` renders them as raw, disconnected characters.
2. **Missing Mark Positioning:** Above vowels (e.g. `U+17B8` ី) and below marks must attach to the cluster base.
3. **Missing PDF ToUnicode CMap:** Even if unshaped glyphs appear, PDF viewers cannot search or copy the original Unicode text without a conforming `ToUnicode` map.

`khmer_pdf_shaper` resolves all three by computing glyph indices via OpenType GSUB tables, calculating cluster advance metrics, and generating proper CID-keyed subsetted TrueType font structures.

---

## ⚠️ Scope & Limitations (v1.3.0)

- **Bundled Font Contract:** Only the exact audited Battambang and canonical Siemreap Regular/Bold and Moul Regular artifacts are supported. Arbitrary custom Khmer fonts are not supported.
- **Font Selection Semantics:** `style.font` applies to non-Khmer text runs only (Latin, numbers, punctuation); it does not alter the Khmer shaping font.
- **Text Direction:** Only Left-to-Right (LTR) reading direction is supported. Bidirectional (bidi) and Right-to-Left (RTL) text are not supported.
- **Layout & Typography:** Space-based justification and optional line limits/ellipsis are supported. `KhmerRichText` supports styled inline spans as a non-spanning widget; the native `pw.RichText` is not shaped. Khmer without spaces remains left-aligned when justification has no gaps.
- **Word Segmentation:** Cluster-safe wrapping breaks between legal layout units (`SPACE`, `ZWSP`) or between valid shaping clusters when unspaced. Opt in to the ICU dictionary or a custom dictionary for preferred word boundaries.
- **Cross-Page Spanning:** Opt-in `spanPages: true` supports direct `pw.MultiPage` body children. Use `KhmerTable` for separate row-based spanning with repeated headers. Individual cells cannot span across pages; the default KhmerText remains non-spanning.
- **Unsupported Characters:** Unsupported non-Khmer characters (e.g. emojis, Cyrillic, Arabic) deterministically fall back to `'?'` under the default Latin Type1 font. For non-Latin scripts, supply a Unicode-capable `PdfFont` in `style.font`.

---

## 📜 Licensing & Attribution

- **Software**: `khmer_pdf_shaper` is released under the [MIT License](LICENSE).
- **Battambang Font**: Bundled `Battambang-Regular.ttf` is licensed under the [SIL Open Font License, Version 1.1](THIRD_PARTY_NOTICES.md) (Copyright 2019 The Battambang Khmer Project Authors, designed by Danh Hong). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for full license terms.


### Optional Siemreap Regular and Bold

Select the audited designer's Siemreap family (SIL OFL 1.1) explicitly:

```dart
KhmerText(
  'វិក្កយបត្រ 123',
  khmerFontFamily: KhmerFontFamily.siemreap,
)
```

The default remains Battambang Regular/Bold. `style.font` still only changes non-Khmer runs. Use `style: pw.TextStyle(fontWeight: pw.FontWeight.bold)` for the authentic independently audited Siemreap Bold. Both exact Siemreap artifacts lack a dotted-circle glyph and selected obsolete symbols; unsupported Khmer clusters raise a descriptive error rather than silently emitting missing or corrupt glyphs. Choose Battambang explicitly for an alternative. See [font audit](doc/siemreap-regular-audit.md).


### Optional dictionary-based wrapping

```dart
KhmerText(
  'សួស្តីពិភពលោក',
  wordDictionary: KhmerWordDictionary.icu,
)
```

The lazy built-in ICU 77.1 dictionary contains over 81,000 Khmer words.
A custom `KhmerWordDictionary([...])` can instead supply domain vocabulary.
Dictionary matches maximize recognized cluster coverage and prefer whole-word
line breaks; unknown words and words too wide for the line retain the original
cluster-safe fallback. Text, glyphs and UTF-16 offsets are not modified.
Existing applications keep their original layout unless opting in.

### Styled inline Khmer text

```dart
KhmerRichText(
  wordDictionary: KhmerWordDictionary.icu,
  spans: const [
    KhmerTextSpan('វិក្កយបត្រ '),
    KhmerTextSpan('សួស្តី', style: pw.TextStyle(
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.indigo,
      fontSize: 16,
    )),
    KhmerTextSpan(' Invoice 123'),
  ],
)
```

Supports per-span color, size, authentic Khmer weight, and non-Khmer font
selection within one wrapped paragraph. Use any audited font family.
Style boundaries cannot split a shaped Khmer cluster or UTF-16 character;
move formatting boundaries to whole clusters. The current rich-text widget
is non-spanning and does not yet implement line limits/ellipsis or nested
spans. Ordinary `KhmerText` retains these existing options.


### Optional Khmer Moul display font

Use Moul for Khmer headings, official documents and invoice titles:

```dart
KhmerText(
  'ព្រះរាជាណាចក្រកម្ពុជា',
  khmerFontFamily: KhmerFontFamily.moul,
  style: const pw.TextStyle(fontSize: 20),
)
```

Moul is the original designer's single Regular display face (already heavy);
requesting bold reuses the same authentic Khmer face, not synthetic bold.
The choice also works with `KhmerRichText`, dictionary wrapping and direct
MultiPage spanning. Battambang remains the default. Only the exact audited
font binary is bundled. Unsupported glyphs fail explicitly; see
[the Moul font audit](doc/moul-regular-audit.md).


### Multi-page Khmer tables

```dart
pdf.addPage(pw.MultiPage(
  maxPages: 100, // choose a limit suitable for the report
  build: (_) => [
    KhmerTable(
      headers: ['ឈ្មោះទំនិញ', 'ចំនួន', 'តម្លៃ'],
      rows: [
        ['ផលិតផល A', '2', '10.00'],
        // More rows...
      ],
      headerFontFamily: KhmerFontFamily.moul,
      wordDictionary: KhmerWordDictionary.icu,
      columnWidths: const {
        0: pw.FlexColumnWidth(3),
        1: pw.FlexColumnWidth(),
        2: pw.FlexColumnWidth(),
      },
      columnAlignments: const {1: pw.TextAlign.right, 2: pw.TextAlign.right},
      border: pw.TableBorder.all(width: 0.5),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
    ),
  ],
));
```

The table uses the native PDF table pagination and shaped, wrapped Khmer
cells. Headers repeat on every page containing data, and rows are not
split between pages. Use a direct `pw.MultiPage` body child, provide
rectangular string data, and choose column widths that can fit a whole
cluster. A single row plus its header must fit a fresh page; otherwise
the widget raises an explicit error rather than looping or dropping the
row. For oversized paragraphs use a separate spanning `KhmerText`.
Nested tables, cross-page individual cells, merged cells, and arbitrary
widgets are not part of this convenience API; use native widgets as
appropriate.
