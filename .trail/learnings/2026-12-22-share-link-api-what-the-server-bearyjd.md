---
title: "share link API: what the server actually does"
author: Bearyjd
date: 2026-12-22
branch: feat/share-link-options
id: l-f1007cfd
scope: repo
status: active
src: agent
touches:
  - lib/core/api/paperless_api/share_links_api.dart
---

Read in the Paperless-ngx source (v3.6.3 era main, 2026-12):

- `GET /api/share_links/?document=<id>` does NOT filter by document: `ShareLinkFilterSet` (src/documents/filters.py) only has `created` and `expiration`, so `getShareLinks` receives every link the user can see. The web UI uses `GET /api/documents/<id>/share_links/` instead (a plain list, expired links excluded). Not yet fixed in `getShareLinks` as of the #101 change.
- `expiration` without a UTC offset is read in the server's time zone, so `createShareLink` sends UTC.
- An `archive` link on a document with no archived version silently serves the original (`SharedLinkView`), so the dialog offers only Original there.
