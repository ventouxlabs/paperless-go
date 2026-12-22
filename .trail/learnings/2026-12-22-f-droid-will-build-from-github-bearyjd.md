---
title: "F-Droid will build from GitHub instead of a GitLab copy, which stays until F-Droid merges the change"
author: Bearyjd
date: 2026-12-22
branch: release/v1.7.0
cost: { minutes: 1, tokens: 20765 }
id: l-84388499
scope: repo
status: active
src: agent
touches:
  - ".github/workflows/release.yml"
  - ".github/workflows/mirror-gitlab.yml"
  - metadata/README.md
---

## Decided
The owner chose on 2026-12-22 to point F-Droid's build recipe at the GitHub repository. The GitLab copy existed only because the recipe named it, and keeping it current needed a write token whose failure silently stopped F-Droid updates.

Until F-Droid merges the recipe change, every release still has to reach GitLab. Remove the mirroring only after the live recipe shows GitHub.

In the code: the recipe is metadata/com.ventouxlabs.paperlessgo.nogoogle.yml in gitlab.com/fdroid/fdroiddata (SourceCode, IssueTracker, Repo). To remove afterwards: the mirror-tag-to-gitlab job in .github/workflows/release.yml, .github/workflows/mirror-gitlab.yml, the GITLAB_MIRROR_TOKEN secret, and the mirror sections of metadata/README.md.

## Tried and ruled out
Keeping the mirror with a renewed token as the permanent setup: the token can fail again. Copying by hand each release: easy to forget, which has stranded F-Droid users before.

## Watch out
The older learning about pushing to both GitHub and GitLab still applies until the recipe change is merged.
