---
title: "Share links: list them per document, and what the server does with them"
author: Bearyjd
date: 2026-12-22
branch: fix/document-share-links
id: l-a322ff0d
scope: repo
status: active
replaces: l-f1007cfd
src: agent
touches:
  - lib/core/api/paperless_api/share_links_api.dart
  - lib/features/documents/share_link_dialog.dart
  - lib/features/documents/document_detail_screen.dart
---

Read in the Paperless-ngx source (v2.14.0, v2.20.0 and main, 2026-12), not on a live server.

## Decided

- A document's links come from its own endpoint, because the general list has no document filter and silently ignores one: it returns every link the user can see. In the code: `GET api/documents/<id>/share_links/`, not `GET api/share_links/?document=<id>` (`ShareLinkFilterSet` only has `created` and `expiration`).
- When that endpoint answers 403, the app reads the general list and keeps this document's rows, because someone who may only view a document can still create links to it and must be able to copy and delete them. The screen then says the list may be incomplete.
- A failed load shows a message, because "No share links" would be false: the document may still have public links.

## Tried and ruled out

- Showing only a "no permission" message on 403. Review found that a view-only user could then create a public link and never see or revoke it in the app.

## Watch out

- The per-document endpoint returns a plain list, leaves out expired links, and answers 403 to users who may view but not change the document. The general list is paged and includes expired links.
- An expiration without a UTC offset is read in the server's time zone, so the app sends UTC.
- An archive link on a document with no archived version silently serves the original, so the dialog offers only Original there.
- CI and the check container run in UTC, where dropping `toLocal()` changes no date, so "local date" tests passed without it. Hence `shareLinkLocalTimeProvider`: tests override it with a fixed offset, and another test checks the default returns `isUtc == false`.
