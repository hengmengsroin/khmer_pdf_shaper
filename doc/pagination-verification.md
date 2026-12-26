# KhmerText pagination — v1.1.0 release candidate

## Contract

`KhmerText(text, spanPages: true)` is an opt-in direct child of `pw.MultiPage`.
The default remains false for compatibility with fixed pages, invoice table
cells, headers, and every existing call site. Direct body children have stable
width and font metrics; nested spanning and reuse of a single widget instance
as multiple independent body children are not supported. The PDF engine plans,
saves and later replays each fragment. Only the restored continuation advances
the starting line; painting never consumes the paragraph.

The full logical layout is shaped once, cached by the document/width/font
configuration, and sliced into whole lines. A page with no remaining line
capacity yields zero height and resumes on the next page. Two consecutive
no-progress fragments fail with a descriptive error, including in release mode.
Horizontal over-wide atoms retain the existing behavior.

## Verified locally

Dart 3.14.4, actual pinned pdf library 3.14.0 and lower supported 3.11.3.
All 254 test cases passed on each using the same disposable pure-Dart test
harness (only flutter_test imports were exchanged for package:test).
New 8 tests cover opt-in backwards compatibility, exact 80-row ordering,
zero remaining space, independent Regular/Bold paragraphs, blank lines and
CRLF, impossible page, Page misuse, unbroken wrapped paragraph, exact page fit.
Analyzer reported no issues on the full runtime and tests with the actual flutter_lints 6.0.0 configuration. The initial pagination CI detected a private context type in the public override; the override now accepts the public pw.WidgetContext and casts internally, preserving encapsulation and the upstream signature.

Independent `tool/validate_pagination_pdf.py` checks the actual 10-page PDF,
not layout state: every one of 80 Khmer lines appears once in exact order,
and preceding/following content, header and footer are preserved.
Both pdf versions pass. All legacy pypdf (203 exact, 3 documented differences), PDFPlumber (178 exact, 28 spatial spacing differences, zero corrupted characters) and FontTools checks also passed. The existing Regular/Bold PDF extraction gate and
2,022 HarfBuzz oracle comparisons remain in the release gates.

The earlier PR run Linux analyzer failed solely on an upstream deprecation
of Flutter's Material import in the example. An exact-line compatibility
ignore retains support for older Flutter. Do not treat this as CI green
until the new head's full Linux/macOS verification succeeds.

Version 1.1.0 is proposed. No pub.dev publication until full release gates,
including dry-run, are verified and an authorized publisher is available.
