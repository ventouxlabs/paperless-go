---
title: Text contrast tests run without the app fonts
author: Bearyjd
date: 2026-12-23
branch: fix/screen-reader-accessibility
id: l-e5964659
scope: repo
status: active
src: agent
touches:
  - lib/core/theme.dart
---

textContrastGuideline screenshots at 1x logical pixels, so with the bundled Inter loaded the thin strokes are all anti-aliasing and it reports ratios like 1.10 for text that is really above 5:1. test/widget/accessibility/contrast_test.dart therefore does not call loadAppFonts: the default test font draws solid blocks and the two real colours are measured. It also only measures the merged semantics node, so chips and list rows with several colours need a computed-ratio test (screen_reader_actions_test.dart). Keep the layout tests with the real fonts, since the test font is wider and reports false overflows.
