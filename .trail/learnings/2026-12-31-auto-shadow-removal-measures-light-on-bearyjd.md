---
title: Auto shadow removal measures light on paper only
author: Bearyjd
date: 2026-12-31
branch: fix/auto-washes-dark-areas
id: l-f759597c
scope: repo
status: active
src: agent
touches:
  - lib/features/scanner/processing/filters/shadow_removal.dart
  - lib/features/scanner/processing/presets.dart
---

## Decided
- applyShadowRemoval(keepDarkAreas: true) in Auto averages the light over paper cells only (at least 0.45 of the page's 95th percentile in every channel), because a plain blur takes a solid block wider than itself for its own background and bleaches it. One gain per block, so no rim inside it and no halo beside it. Receipt does not pass it and is unchanged.

## Ruled out
- Capping the gain under the same plain blur: the estimate is still dragged down near block edges, so a cap alone cannot keep a block evenly dark.
- A max filter before the blur: it only fills dark areas narrower than its window, and these blocks can cover most of a page.

## Limits
- Telling shade from print is by level only: shadows below about 0.45 of the lit paper stay, and panels paler than that (mid grey 130 on paper 230) are still bleached.
