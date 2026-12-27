# Khmer PDF Shaper — capability roadmap

Keep the pure-Dart runtime and the existing Battambang Regular/Bold shaping
oracles. Do not weaken the exact-font validation merely to accept arbitrary
inputs. Do not silently corrupt Khmer or other complex scripts.

## T1 — typography (this proposal, not part of published 1.1.0)

- Space-based `pw.TextAlign.justify` expands existing internal U+0020 gaps
  on nonfinal wrapped lines only. No injected characters, no division between
  Khmer clusters, no expansion of NBSP or ZWSP. Unspaced lines stay left.
- `maxLines`, bounded-height opt-in and `KhmerTextOverflow.ellipsis`. Marker
  measured in the actual Latin font; fallback to three periods if supported.
  Complete Khmer clusters remain atomic. ASCII product-code prefixes may be
  shortened. Ellipsis is synthetic and consumes zero source units. No hidden
  suffix emitted into PDF operators. When even the marker cannot fit, render
  an empty line. Existing non-ellipsized behavior remains the default.
- Compatible with opt-in page spanning: the limit is global, not per page.
- Independent actual PDF preview/semantic validation and regression tests.

### T1 evidence (local)
- 267/267 package tests passed on pdf 3.14.0 and 3.11.3 using Dart 3.14.4.
  The existing 254 tests plus 13 new focused tests ran in a disposable
  pure-Dart harness (only `flutter_test` imports changed to `test`).
  Full runtime/test analysis with flutter_lints 6.0.0 reports zero issues.
- A 404-case width matrix (four texts, each width from 0 to 100 points)
  passed. The new PDF semantic gate produced and independently extracted a
  real A5 preview for both dependency versions: the justified and left
  paragraphs retain their logical text, two ellipsized examples preserve
  visible prefixes, and the omitted text does not appear in pypdf extraction.
  Poppler rendering was inspected: the first justified line reaches the
  box's right edge, final lines stay left, and both truncated examples fit.
- Existing frozen font and pagination tests passed unchanged. No runtime
  dependency, version bump, new hosted CI or publication. Full Flutter
  device/native PDFKit acceptance remains outside the local Dart harness.

## T2 — rich inline style spans

A new explicit rich-text API accepting normal/bold/color/size spans with
one logical UTF-16 source. Establish how style changes on the inside of a
Khmer syllable are rejected or normalized to the whole cluster; never shape
subscripts/vowels in separate fragments. Preserve one line baseline with the
maximum participating ascent/descent. Tests: mixed weights in one word and
line, span boundaries, source mapping, clipping/ellipsis, and pagination.
Do not claim drop-in compatibility with every `pw.RichText` feature.

## T3 — Khmer word boundaries

Add validated caller-supplied linguistic break offsets first (UTF-16,
sorted, inside source, aligned to complete Khmer shaping clusters). Then
evaluate a deterministic pure-Dart Khmer dictionary/segmenter, with license,
unknown-word fallback, and Khmer SME corpus benchmarking. Preserve original
text (no permanent ZWSP injection for extraction). Verify punctuation,
prices, names, no-space Khmer, mixed scripts and boundary compliance.
[Unicode line breaking](https://www.unicode.org/reports/tr14/) and
[ICU boundary analysis](https://unicode-org.github.io/icu/userguide/boundaryanalysis/)
are reference points. Dictionary quality cannot be assumed.

## F1 — audited Khmer font selection

Canonical designer Siemreap Regular and Bold are now candidates, with an explicit selector and separately verified exact artifacts. See [Siemreap font audit](siemreap-regular-audit.md). Other fonts remain research-only.

Keep `style.font` as the backwards-compatible non-Khmer face selection.
Introduce a distinct Khmer face configuration and audit static font binaries,
one family/weight at a time. Start with a widely used Khmer font only after
checking its license and actual GSUB/GPOS/metrics. The current frozen shaper
assumes the Battambang behavior; other fonts may require positioning and
additional OpenType lookup support. See
[OpenType Khmer shaping](https://learn.microsoft.com/en-us/typography/script-development/khmer).
Compare the full 1,011-case corpus per face to independent HarfBuzz, including
all placement offsets, cluster identity, subset/font embedding and mixed-font
extraction. Cache by validated face and document. Arbitrary font ingestion is
not safe until parser limits, table support and rejection tests exist.

Initial independent probe (research only): [Noto Sans Khmer Regular 2.002](https://github.com/notofonts/noto-fonts/blob/main/hinted/ttf/NotoSansKhmer/NotoSansKhmer-Regular.ttf),
SHA-256 `5c1ec068352f1e1fe8e7a3218230360d054e104d377ef40c0423b17c34c3c259`.
FontTools reports 1000 UPM, ascent 1069, descent -293 (vs Battambang
2048/2500/-1200); the font contains GPOS single/context/mark-to-base,
mark-to-ligature and mark-to-mark lookups. Native HarfBuzz 10.2.0 on the
same 1,011 strings produced nonzero placement offsets in **850/1,011**
cases (969 glyphs). Example `កិ`: the mark moves -23 horizontally and
-29 vertically in font units. The current Battambang shaper emits zero
offsets and uses frozen vertical metrics. Disabling its font validator
would therefore be incorrect. The probe did not add the font or modify
the package's shaping contract.

## L1 — bidi, RTL and non-Khmer script fallback

Implement logical/visual order as a distinct layer based on
[Unicode UAX #9](https://www.unicode.org/reports/tr9/), retaining source offsets
and reading order. Arabic shaping is separate from visual reordering; do not
reverse strings naively. Extend font fallback only for scripts with a verified
rendering path; test mixed Arabic/Khmer/English, punctuation/numbers, isolates,
emoji, combining marks and supported supplementary code points. Explicitly
report unsupported font/script pairs rather than claim arbitrary script support.
Validate PDF copy/search in multiple extractors and native viewers.

## P1 — nested pagination

Explore the upstream pdf widget spanning contracts for table rows and columns.
Current direct-body spanning does not guarantee splitting across nested layout
boundaries. Require continuation state at every parent level and tests for
repeated headers, rows spanning multiple pages, independent sibling state,
no-progress and exact once-only source coverage. If upstream cannot support
safe cell continuation, provide documented table-friendly chunking rather than
fake nested support.

## Release discipline

One reviewable milestone at a time. Native HarfBuzz remains test-only; no
runtime FFI or network dependencies. Retain 1.1.0 until maintainer approves
the next version. A passing visual screenshot alone is not correctness
evidence: retain independent PDF extraction and shaping tests.
