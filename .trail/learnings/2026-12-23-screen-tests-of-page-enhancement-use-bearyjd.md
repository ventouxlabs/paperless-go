---
title: Screen tests of page enhancement use the Photo preset because the others need ML Kit
author: Bearyjd
date: 2026-12-23
branch: test/review-coverage-gaps
id: l-3224d39c
scope: repo
status: active
src: agent
touches:
  - test/unit/services/pdf_encryption/qpdf.dart
  - test/widget/documents/protect_pdf_share_test.dart
  - test/widget/scanner/scan_pipeline_screens_test.dart
  - test/widget/scanner/upload_screen_test.dart
  - lib/features/scanner/processing/image_enhancer.dart
---

## Decided
- Test the preset step of the scan review screen with the Photo preset. Every other preset except None calls ML Kit to deskew, which has no plugin under flutter test, and its unawaited close fails the test with MissingPluginException on closeTextRecognizer.

In the code: `test/widget/scanner/scan_pipeline_screens_test.dart`, `lib/features/scanner/processing/image_enhancer.dart`.
