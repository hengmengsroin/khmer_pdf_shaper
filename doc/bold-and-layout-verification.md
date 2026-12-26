# Battambang Bold and layout regression evidence

Baseline: `251d84cb2e053d510534f6cad0babd067efc45de`.

- The original wrap loop emitted 91.0137 pt of content into a 60, 70 or 80 pt line after carrying a suffix past a preferred break. The fixed loop rechecks the pending cluster. It preserves indivisible over-wide atoms and source text.
- Normalizing CRLF before counting offsets previously shifted every following paragraph by one UTF-16 code unit per CRLF. The layout now advances over original line terminators, including empty paragraphs.
- Bold uses the unmodified [Battambang-Bold 8.002 release](https://github.com/google/fonts/blob/4f5dbdb58/ofl/battambang/Battambang-Bold.ttf) (OFL-1.1) with SHA-256 `4cd10f7a56a7d9d1fb4184b2219821f8ad6f425be290243ef73c4ef3a80c86ff`. Regular bytes and default weight remain unchanged. Each face has separate parsed metrics and per-document PDF font resources/CIDs.

## Verification

- On Linux, Dart 3.14.4, `pdf` 3.14.0 and 3.11.3: the same 246 package test cases ran through a disposable pure-Dart harness replacing only the `flutter_test` import with `test` and retaining the source, assets and fixture data. The original baseline was 239 passing tests. Neither Flutter nor Apple PDFKit was available in this environment.
- New bold oracle: 206 existing golden and 805 stress samples regenerated independently using HarfBuzz 10.2.0, Khmer/LTR/km, UTF-16 clusters. All 1,011 Bold and 1,011 Regular comparisons passed for glyph IDs, order, cluster and both advance and offset axes. Existing frozen Regular 14.2.1 fixtures also passed the suite.
- New layout matrix tests cover 600 sample/width combinations; CRLF, CR, LF and a UTF-16 supplementary character are checked. The prior loop and CRLF offset defects reproduced before editing.
- Actual two-page PDF generated using the public widget. FontTools validated separate embedded weight 400 and weight 700 subsets; pypdf extracted both pages exactly. Poppler rendered the preview and visually distinct bold was inspected. PDFPlumber's geometry-based mixed-script extraction can still insert spaces or reorder runs; no claim is made of exact text extraction in every viewer.
- No new runtime dependency, network font loading, or API break. No pub.dev publication at this stage; v1.1.0 is prepared separately with the pagination milestone.

Reproduce the native oracle with `python3 tool/generate_bold_oracle.py` (requires HarfBuzz; 10.2.0 reproduces the checked-in fixture byte for byte). Run the portable PDF gate with `dart run tool/bold_preview.dart && python3 tool/validate_bold_pdf.py` after normal package dependency setup. The release runner includes this gate. Full Flutter, web browser and macOS PDFKit acceptance remain prerequisites to declaring a release verified.
