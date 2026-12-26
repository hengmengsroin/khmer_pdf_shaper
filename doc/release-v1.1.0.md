# Release v1.1.0 — maintainer handoff

Version in pubspec and changelog: **1.1.0**. This release includes actual
Battambang Bold, opt-in whole-line pagination, cluster-safe wrapping fixes, and
original UTF-16 newline offsets. The maintainer will publish manually.

## Release checks

- [x] 254 package tests passed locally on pdf 3.11.3 and 3.14.0 before the
  maintainer updated the package minimum to pdf 3.14.0, with native
  HarfBuzz parity (1,011 cases per face).
- [x] Real Bold and pagination PDFs independently verified; 80 exact lines
  across 10 pages; legacy portable semantic and font checks pass.
- [x] Linux Flutter analysis, formatting, tests, release checks and Web build
  passed on PR #2 run 51888205849.
- [x] Release packaging regression reproduced and fixed: pub dry-run had
  included a 61 MB test cache (20 MB compressed archive) and detected Flutter's
  tracked example-analysis configuration migration. The `.pubignore` now
  excludes generated directories throughout the repository; CI validates a
  separate clean worktree at the tested commit rather than the mutated build
  workspace. Local archive-only verification excluded synthetic generated
  cache files and retained both audited fonts and runtime source.
- [ ] Green final clean-worktree dry-run and required macOS PDFKit gate.
- [ ] Confirm dependency minimums: the maintainer updated pdf to ^3.14.0,
  which raises the effective Dart SDK requirement. Consider retaining the prior
  supported minimums if older Flutter/Dart consumers must install v1.1.0.
- [ ] Maintainer publishes 1.1.0 to pub.dev and verifies the public version.
- [ ] Tag the published source revision and create release notes.

Do not publish an unverified revision. The new package version is not live
until pub.dev confirms it.

## Publish locally (after all release checks are green)

From the existing Git checkout, with the Flutter SDK's Dart on PATH:

```bash
git fetch origin main
git worktree add --detach ../khmer_pdf_shaper-release-1.1.0 origin/main
cd ../khmer_pdf_shaper-release-1.1.0
git status --short
git rev-parse HEAD
dart pub publish --dry-run
dart pub publish
```

The clean worktree protects existing local changes and avoids bundling
generated artifacts or Flutter tool migrations. Check that status is empty,
the commit matches the verified release candidate and dry-run reports zero
warnings/errors. Use the package owner's Google account when prompted.
If the Flutter SDK environment must be initialized, run `flutter pub get`
from the package root, then recheck the clean worktree. Do not use
`--ignore-warnings` or `--skip-validation` for publication.

After checking [pub.dev](https://pub.dev/packages/khmer_pdf_shaper) lists 1.1.0,
tag the exact published commit (`git tag v1.1.0 <commit>`) and push that tag
if it does not already exist. Remove the temporary worktree only after use
and only when it has no local edits.
