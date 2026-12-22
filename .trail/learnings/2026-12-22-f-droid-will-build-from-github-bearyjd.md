---
title: "F-Droid will build from GitHub instead of a GitLab copy, which stays until F-Droid merges the change"
author: Bearyjd
date: 2026-12-22
branch: release/v1.7.0
cost: { minutes: 24, tokens: 56989 }
id: l-84388499
scope: repo
status: active
src: agent
touches:
  - ".github/workflows/release.yml"
  - ".github/workflows/mirror-gitlab.yml"
  - metadata/README.md
  - DESIGN-IS-2026-06-20/29-handoff.md
---

## Decided
The owner chose on 2026-12-22 to point F-Droid's build recipe at the GitHub repository. The GitLab copy existed only because the recipe named it, and keeping it current needed a write token whose failure silently stopped F-Droid updates.

Until F-Droid merges the recipe change, every release still has to reach GitLab. Remove the mirroring only after the live recipe shows GitHub.

In the code: the recipe is metadata/com.ventouxlabs.paperlessgo.nogoogle.yml in gitlab.com/fdroid/fdroiddata (SourceCode, IssueTracker, Repo). To remove afterwards: the mirror-tag-to-gitlab job in .github/workflows/release.yml, .github/workflows/mirror-gitlab.yml, the GITLAB_MIRROR_TOKEN secret, and the mirror sections of metadata/README.md.
The merge request moving the F-Droid source to GitHub should gain build entries for the next release once it is tagged, instead of listing the previous one.

In the code: fdroiddata merge request 63489, pipeline 3231059471, 2026-12-22. The checkupdates job failed because it rewrote the recipe to add v1.6.0 (codes 231-233) while the recipe still said 1.1.7.

## Tried and ruled out
Keeping the mirror with a renewed token as the permanent setup: the token can fail again. Copying by hand each release: easy to forget, which has stranded F-Droid users before.
Changing only the source address: the update check fails. Adding v1.6.0 entries: that tag cannot pass the enforced dependency check.

## Watch out
The older learning about pushing to both GitHub and GitLab still applies until the recipe change is merged.
The green "fdroid build" job built nothing on a change that adds no build entries, so it is no evidence that the app builds on F-Droid.
