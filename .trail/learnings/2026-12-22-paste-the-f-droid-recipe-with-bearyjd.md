---
title: "Paste the F-Droid recipe with its blank lines intact, and run the test suite as one process"
author: Bearyjd
date: 2026-12-22
branch: docs/roadmap-closeout
id: l-121d4a39
scope: repo
status: active
src: agent
---

## Decided
The F-Droid merge request must carry the recipe exactly as F-Droid's formatter writes it, including the blank lines between entries and the final newline. The build itself was fine: all three v1.7.0 variants built.

Run the whole test suite in one process next to the analyzer, not split into shards.

In the code: fdroiddata merge request 63489, pipeline 3231333671. Only the "fdroid rewritemeta" job failed; its log prints the wanted diff (nine blank lines and a newline at the end of the file).

## Tried and ruled out
Four parallel test shards in separate containers took 3m08s for the same 880 tests, against 2m27s for one process beside the analyzer. Both ran while the machine was heavily loaded, so the times are rough. The likely reason is that every shard compiles the app again.

In the code: flutter test --total-shards 4 --shard-index N compared with flutter test -j 10.

## Watch out
Blank lines were missing from the version in the merge request although the local copy had them, so compare the two after editing on the GitLab site.
