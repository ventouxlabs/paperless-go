# 33 — Session Handoff (2026-12-23) — annotation redactions were misplaced in every release since 1.1.0

Supersedes `32-handoff.md`. v1.7.0 is still the latest release; everything below
is on `main`, and what users can see is under Unreleased in the changelog.

## Read first: the redaction bug is still in the released app

Up to v1.7.0 the annotate screen used screen positions as pixels of the page
image, which is about three times wider than a phone screen (an A4 page is 1190
pixels wide). On a portrait page and phone, a black box drawn over text was
exported smaller and towards the top left, so the text could stay readable. The same code is in v1.1.0, the first release with
Annotate, and in v1.3.0, v1.5.2 and v1.7.0. This was read in the code and
reproduced in widget tests, not on a phone. #128 fixes it on `main` only. **A
release should follow soon,** with a note asking users to check redacted PDFs
they have already shared.

## Merged since handoff 32

| PR | Change |
|---|---|
| #126 | Templates leave out ids deleted on the server; the PDF quality slider works with a scan preset |
| #127 | A failed profile switch keeps the session and says why; "too old" and "update the app" are told apart; sign-in errors in French; the two stale generated files |
| #128 | Annotations land where they were drawn, at the original page size; temporary PDF copies are deleted; PDF pages render off the main thread |

Each had one adversarial reviewer per round. #127 and #128 had one blocker each,
fixed and reviewed again.

## Next (needs the owner)

0. **Release the redaction fix.** See the top of this file.
1. **F-Droid, fdroiddata !63489 is still open** (GitLab API, 2026-12-23: opened,
   label `waiting-for-upstream`, last updated 2026-12-22), so F-Droid still builds
   from GitLab. Paste the corrected recipe,
   `debug/reports/com.ventouxlabs.paperlessgo.nogoogle-v1.7.0.yml` (local only),
   and read the reviewer's comment, which needs a sign-in. Keep the GitLab mirror
   until the catalog serves 1.7.0; then close #77 and remove the mirroring. At
   handoff 31 GitLab still rejected `GITLAB_MIRROR_TOKEN` (not rechecked).
2. **Before F-Droid builds the release after 1.7.0,** its recipe needs two changes
   from #112, described in `docs/prp/release-workflow.md`: drop `pdfrx` from
   `pubspec.yaml`, and copy `pdf_viewer_stub.dart` over `pdf_viewer.dart`.
3. **Phone checks.** Nothing below has run on a physical phone:
   - PDF search, including a long scanned document and a damaged PDF
   - password-protected PDFs in at least two viewers (only qpdf has opened one)
   - the biometric grace period (#76) and browser sign-in (#51)
   - **redaction and annotation: draw over known text, share, and open the result**.
     Also check whether a box starts exactly where the finger touches down: Flutter
     may start it a little later (not checked)
   - PDF rendering, and the clean-up of old temporary files at start, including an
     upgrade with an upload still queued
   - switching to a profile with an expired token and to one that is unreachable
   - the quality slider with black-and-white presets at low settings
   - from round 3: compressing a PDF with rotated pages, sharing and saving
     (does the receiver still get the file after the app deletes its copy?),
     applying a template with a storage path, and the share link Retry button
4. **A live-server check** of share links, as an editor and as a view-only user,
   of the message against a server older than 2.16, and of
   the connection test and profile switch from #127. All were worked out from
   source, not observed.
5. **Decide whether CI should check generated files.** See below.
6. **Google Play (#13, #4).** Reviewer access, then signing with the existing
   release key.

## Open problems, not fixed

Items marked "read" were found in the code and not reproduced.

- **No CI step runs `build_runner`,** so generated files can go stale again. A
  check should start without a cached `.dart_tool/build`: with a warm cache an
  incremental run has missed a stale file.
- **The CSRF fetch in `dio_client.dart` asks `api/`** (read), which since
  Paperless-ngx 2.15 redirects to an HTML-only page. Whether a `csrftoken` cookie
  still comes back was not checked.
- **Switching to an unreachable profile can take about a minute** (read): 15
  second connect timeout, retried 3 times, with no way to cancel.
- **If `ApiConstants.apiVersion` is ever raised,** revisit `_versionMismatch` in
  `auth_service.dart`: a server that allows only 9 and 10 also refuses version 1,
  so an app asking for 11 would blame itself instead of the server.
- **Templates:** an item that exists but is hidden from the account is left out
  too, because the lists cannot tell the two apart. An item deleted after applying
  the template, or while the upload waits in the offline queue, still sends the
  old id. Templates are not tied to a server profile, so ids from one server can
  be sent to another; that needs an owner decision.
- **Temporary files still kept:** scanner images and PDFs in the cache, downloads
  named only by title from versions before 24 February 2026, and the copy
  `share_plus` keeps in `cache/share_plus` until the next share. A file received
  by v1.1.8 or earlier is deleted at start if its name looks like one of the app's
  own copies and it is not in the upload queue.

## Known limits of the PDF search

- Words hyphenated at a line end are not found, nor are phrases that span two
  lines on pages rotated by 90 degrees.
- The preview does not ignore accents or use stemming as the server can.
- Unquoted two-word dates in a query, such as `created:previous month`, are only
  half removed (read).
- Editing the prefilled text of a multi-word query searches it as one phrase.
- `pdf_viewer.dart` imports internal files of `pdfrx_engine`, pinned only by
  `pubspec.lock`. Check them on any upgrade.
- Arabic and Hebrew are untested, and the F-Droid stub has not been run.
- The universal APK grew by about 17 MB, an arm64 download by about 3 MB.

F-Droid could get this search later by building PDFium from source.

## Test gaps

- The start-up clean-up is tested as functions, not through `main()`.
- In `upload_screen.dart`, nothing tests leaving the screen while a template check
  runs, or that the other form buttons are disabled meanwhile.
- Widget tests that show a `DocumentCard` thumbnail outside the detail screen
  still use the real cache. `document_card_locked_test` failed when real time was
  forced to pass; call `useFakeThumbnailCache()` if one flakes.
- The emulator scan test checks that the PDF holds an image, not which one. Its
  local server answers unknown GET requests with an empty page. A cold-start share
  and the Android share menu are not covered; see `docs/device-flow-tests.md`.

## Not verified

- Nothing merged in this round ran on a physical phone or against a live
  Paperless-ngx server. The French wording was not checked by a native speaker.
- CI passed on each pull request before its merge. On `main` at `1938863`, with all
  three merged, the emulator tests (run 51267145883) and the F-Droid build of the
  three APKs (run 51267163184, still version 1.7.0) passed.
