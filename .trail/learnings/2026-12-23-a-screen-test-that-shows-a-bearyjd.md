---
title: A screen test that shows a thumbnail must use the fake thumbnail cache
author: Bearyjd
date: 2026-12-23
branch: fix/flaky-thumbnail-cache-timer
id: l-a5d1f982
scope: repo
status: active
src: agent
touches:
  - "lib/core/thumbnail_cache.dart#ThumbnailCacheManager"
---

Widget tests failed under load with 'A Timer is still pending' because the real flutter_cache_manager reads its JSON index from disk and only then starts CacheStore._scheduleCleanup (10 s) in the test's fake-async zone, so load decides whether the timer exists. Call useFakeThumbnailCache() in setUp. Pumping 11 s at the end was not used because it only drains a timer that already exists. To force the failure, loop tester.runAsync with a short real delay plus pump after the screen is shown.
