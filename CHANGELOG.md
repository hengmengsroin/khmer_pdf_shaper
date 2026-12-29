# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/)
and this project follows [Semantic Versioning](https://semver.org/).

## [1.3.0] - 2026-12-29

- Add audited Siemreap Regular/Bold and Moul Regular as optional font families; Battambang remains the default.
- Add opt-in ICU Khmer word dictionary and custom vocabulary for natural wrapping.
- Add styled inline `KhmerRichText` and `KhmerTextSpan` with cluster-safe boundaries.
- Moul uses the same authentic single display face for normal and bold requests; no simulated bold.
- Add multi-page Khmer tables with repeating headers, shaped wrapping cells, configurable columns and deterministic oversized-row rejection.
- Preserve searchable PDF Unicode mappings, pure Dart runtime and existing layout defaults.

## [1.2.0] - 2026-12-26

- Add space-based justification that keeps Khmer shaping clusters intact.
- Add optional `maxLines` and `KhmerTextOverflow.ellipsis`, with safe ASCII product-code shortening, whole Khmer clusters, and fixed-height limits.
- Retain existing behavior when neither option is specified.

## [1.1.0]

- Add opt-in page spanning for long `KhmerText` paragraphs, preserving all complete wrapped lines and avoiding stalled pagination.
- Add real Battambang Bold via `pw.TextStyle.fontWeight`, preserving Regular as the default.
- Keep independent font metrics and CID subsets for each face.
- Fix mixed-script overflow after wrapping at a preferred break.
- Preserve original UTF-16 source offsets across CRLF, CR and LF.
- Add independently generated HarfBuzz Bold oracle coverage for all 1,011 existing shaping cases.

## [1.0.0] - 2026-08-24

### Added

* Initial stable release of `khmer_pdf_shaper`.
- Zero-configuration `KhmerText` widget for `package:pdf` with bundled `Battambang-Regular.ttf` font.
- Pure Dart OpenType GSUB complex text shaping engine supporting Khmer syllable reordering, subscripts (*Coeng* / ជើង), split matras, and above/below mark positioning.
- Differential shaping verified with 100% exact parity against HarfBuzz 14.2.1 across all 206 golden fixtures and 805 stress cases.
- Document-scoped CID/ToUnicode PDF encoding with TrueType glyph subsetting, ensuring fully searchable, copyable, and extractable PDF text.
- Semantic text extraction verified with 100% exact character equality on Apple macOS PDFKit.
- Mixed Khmer and Latin / numeric text segmentation with unified baseline metric alignment.
- Cluster-safe multi-line text wrapping with support for `SPACE`, `NBSP`, `ZWSP`, and explicit newlines (`\n`).
- Pure Dart cross-platform compatibility: Flutter (iOS, Android, macOS, Windows, Linux, Web) and standalone Dart VM / CLI server backends.
