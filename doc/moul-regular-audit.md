# Khmer Moul Regular font audit

The original designer's single display face, version 8.001, comes from
[danhhong/Moul at 9bd37b4c](https://github.com/danhhong/Moul/tree/9bd37b4c66a42ed6f78619c305a59fe13aee2316).
The unmodified binary is 166,200 bytes. SHA-256:
`49831474ee7dd3035ef02a1933c6882d8c15e1e950e8afd7e799cc5aa61f623a`.
The upstream SIL OFL 1.1 notice accompanies it. There is no separate
authentic Bold face in the pinned release; bold requests reuse Moul Regular
for Khmer, with ordinary Latin styling unchanged.

## Shaping contract

- No AAT tables; GSUB 1, 4, 6 format 3 are already supported.
- Lookup index 1 is type 3, referenced only by the non-default `aalt`
  feature, and no contextual lookup calls it. The exact-hash-validated Moul
  parser reserves that index but refuses to execute it. Legacy fonts and all
  other unsupported lookup types retain strict parsing.
- GPOS `dist` and `kern` share one pair adjustment lookup with Latin/ASCII
  punctuation coverage only. Khmer runs use the existing Khmer shaping
  scheduler and separate Latin layout. No GPOS behavior is guessed.
- Line metrics: 2048 UPM, hhea ascent 2500, descent -1200, gap 0 (same
  vertical metrics as Battambang). Moul has its own shaper and document font
  cache. Unsupported Khmer glyphs fail explicitly.

Independent native HarfBuzz 10.2.0 oracle: 1,010 exact matches across glyph
IDs, UTF-16 cluster indices, both advances and both placement offsets.
One fixture of obsolete Khmer numeric symbols has .notdef and is explicitly
rejected; no unsupported cases are counted as exact matches.

Reproduce:
```sh
python3 tool/generate_moul_oracle.py
dart run tool/generate_font_data.dart --moul
flutter test test/moul_regular_test.dart
```

The pure-Dart public API retains the default Battambang family, existing
Siemreap weight selection and all previous layout options. An independent
PDF extractor recovered the exact five sample lines, including the rich
Khmer color span and mixed Latin text. A separate two-page Moul document
preserved all 120 repeating phrases, the visible ASCII ellipsis and no
hidden suffix. Poppler reported embedded Moul-Regular with ToUnicode.

Release qualification: Dart 3.14.5 and pdf 3.14.0 in an isolated harness
using package:test for the existing Flutter test imports; no repository
dependency change for testing. Flutter device and full Flutter release
gates still require an installed Flutter SDK.
