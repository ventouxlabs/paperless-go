---
title: "Deleted ids in a template are found by asking the server, not the list providers"
author: Bearyjd
date: 2026-12-23
branch: fix/stale-template-ids-scan-quality
id: l-9ddeeed0
scope: repo
status: active
src: agent
touches:
  - lib/features/scanner/upload_screen.dart
---

post_document rejects the whole upload (400) if correspondent, document_type, storage_path or any tag id does not exist (PrimaryKeyRelatedField, v2.16.0 to main). checkTemplate calls PaperlessApi directly because tagsProvider and the others fall back to the offline cache, which cannot prove a deletion, and they are keepAlive so may be old. A failed or partial (next != null) list keeps the ids. Limit: the server lists only objects the account may view, yet accepts any existing id on upload, so an existing but hidden item is left out too; the lists cannot tell the two apart, hence the wording 'not found on the server'. The saved template is not rewritten, because templates are not tied to a server profile. Read in the source, not on a live server.
