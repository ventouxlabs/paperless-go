---
title: API version 9 sets the oldest Paperless-ngx at 2.16
author: Bearyjd
date: 2026-12-23
branch: fix/server-too-old-message
id: l-baf06298
scope: repo
status: active
src: agent
touches:
  - lib/core/constants.dart
  - lib/core/api/api_error_mapper.dart
  - lib/core/auth/auth_service.dart
---

ApiConstants.apiVersion is '9', so the oldest server the app works with is Paperless-ngx 2.16.0, because src/paperless settings ALLOWED_VERSIONS first lists 9 there (2.15.3 stops at 8, 2.14.0 at 6; main allows only 9 and 10). Raising apiVersion raises the minimum: update the apiServerTooOld and apiVersionMismatch messages, README and the fastlane description with it. DRF checks the version before authentication, so an old server answers 406 even to api/token/, never 401. That 406 has no X-Api-Version or X-Version header for a token: ApiVersionMiddleware adds them only when Django's own request.user is signed in. So AuthService asks api/statistics/ again for version 1, which 2.20.0 and older accept and main refuses. Never probe api/ for this: since 2.15.0 it redirects to schema/view/, an HTML-only page that answers an Accept of application/json with a text/html 406 for every version, accepted or not. Old API versions are not supported on purpose. Read in the source, not on a live server.
