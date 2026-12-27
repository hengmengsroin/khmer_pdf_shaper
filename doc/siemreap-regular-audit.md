# Optional Siemreap Regular and Bold: audited font contract

This change retains the existing Battambang Regular/Bold contract, GSUB
scheduler, extraction pipeline and default layout. The selector adds the designer's canonical Siemreap Regular and Bold artifacts, version 8.00, at
[danhhong/Siemreap cdb13f16](https://github.com/danhhong/Siemreap/tree/cdb13f1666da779d77e0036f22eea35e97cbb69e).
Font SHA-256: `e6582234923d0274ddad612c74ffb8795f33bfe31ca58381b9713913f47a6c7b`;
Git blob `7593fdaf9efd023b12381dab233f8d484d72c23b`, 65,380 bytes.
The exact author's OFL 1.1 accompanies both binaries. Bold: SHA-256 `c30449b67a5cc6fba9d8d67912c88bd3b6f464dda1c89aa745ed126f090246d4`, Git blob `cda1008637e89ac29712dfbf9b0fa2310b87b4ea`, 58,056 bytes; independently audited with the full same corpus.

## Why this exact face

| Artifact | Finding |
|---|---|
| Google Fonts v6.00, SHA 4e7a446d49fbaa7578ebf0f0f5743092c18c423856350218350c4ce2686b82ab | AAT morx (181 subtables: 174 contextual, 6 ligature, 1 noncontextual). A scratch OpenType-only scheduler matched just 252/1,011 official native HarfBuzz results. Diagnostic removal of AAT tables changed 735 results; modified font not distributed. |
| Founder's existing khmer_pdf_fixer v1.00 asset, SHA 07f9ee9f596b7e297221cb134b20ec4e9f1e961a1a0f573ce418f0039cf5fdc6 | Older LGPL-2.1+ licensed font, GPOS mark-to-base/ligature/mark; not bundled here. |
| Canonical designer v8.00 Regular (this change) | No AAT. GSUB lookup types 1, 4, 6 format 3 already supported. GPOS pair kerning's left coverage is exclusively Latin/ASCII punctuation; public layout uses a distinct Latin font. Zero placement offsets on the 1,011-case native Khmer oracle. Metrics 2048 UPM; hhea 2150/-1050/0. |

The unmodified canonical font's existing GSUB scheduler matches 1,000 of
1,011 cases before the explicit missing-glyph guard. All 11 mismatches
produce .notdef due to broken clusters and missing dotted-circle glyph, and
one additional corpus fixture contains missing obsolete Khmer symbols. The
new contract accepts **999 exact cases** and rejects **12** explicitly. No
unsupported cases are counted as shaping passes, and no fallback is silently
applied. The exact authentic Bold independently accepts 999 and explicitly rejects the same 12 unsupported cases. No simulated weight.

## Reproduce
From the repository root, with test-only Python native HarfBuzz available:
```sh
python3 tool/generate_siemreap_oracle.py
python3 tool/generate_siemreap_oracle.py --bold
flutter test test/siemreap_regular_test.dart
```
The checked-in fixture was generated with HarfBuzz 10.2.0; glyph IDs,
UTF-16 clusters, x/y advances and x/y placement offsets are compared.
Runtime uses pure Dart only, no font download, external assets at runtime,
native HarfBuzz or FFI. The font is stored unchanged and separately cached
by its document and family; font data are derived from the exact binary.
No arbitrary font ingestion.

## Publication
No package version or default face change. Verification with Dart 3.14.4,
pdf 3.14.0 (both the currently declared minimum and resolver-selected
version): 272/272 tests passed in a disposable pure-Dart harness replacing
only flutter_test imports with test; strict copied-source analyzer clean.
Both faces independently match 999 native HarfBuzz cases and reject 12
unsupported cases, 2,022 checks total. Real three-page A5 PDF generated,
all three rendered and inspected, and independent pypdf extraction exactly
preserves mixed text and both faces, all 120 repeated spanning phrases,
and ellipsis with omitted suffix absent. Poppler reports embedded Unicode
CID TrueType fonts for both Siemreap and both Battambang faces; its
layout-based text extraction may insert inferred spaces (same existing
PDF extractor limitation). No Flutter device/native PDFKit acceptance claim.

