# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Add a second server from Settings → Account → Add server, without signing out. The app checks the sign-in first, keeps the current server as a profile and switches to the new one; if it fails, you stay where you were (#152).

### Fixed
- Signing out says that it removes all saved servers from the device (#152).
- Switching servers or accounts no longer shows the previous one's tags, correspondents and other lists, from memory or the offline copy (#152).
- Paperless-AI settings belong to the account that saved them, and a late chat reply is dropped after a switch. Existing settings stay with the account signed in at the update (#152).
- A queued upload is sent only by the account it was queued for, also when you switch while the file is being prepared, and switching sends that server's waiting uploads (#152).
- Leaving Add server before the new server has answered cancels it (#152).
- AI edit history and upload templates belong to the server they were made on. Existing ones stay with the server signed in at the update. Document locks are unchanged: a locked document number stays locked on every server (#152).
- Offline lists left behind by an interrupted switch or sign-out are never shown to another account (#152).
- A queued upload of another account is only sent with the current one after you confirm it (#152).
- A database update that fails partway leaves the previous version intact and runs again at the next start (#152).

## [1.8.1] - 2026-12-31

### Fixed
- Pasting a full server address after the `https://` already in the sign-in field no longer doubles it and fails to connect. An address starting with `HTTPS://` in capitals works too.
- The message after filing a document appears over the inbox heading and no longer covers the Accept button of the next card. Filing several documents quickly shows only the latest message.

## [1.8.0] - 2026-12-24

### Added
- Start fresh in the inbox: tap its title or count to show only documents added from now on. The app offers this the first time an inbox has more than 50 documents. Older ones stay unchanged on the server and can be shown again at any time (#132).

### Changed
- The inbox shows the most recently added documents first. Before, it sorted by the date on the document, so an old letter scanned today came last (#132).

### Fixed
- New documents appear in the inbox when you come back to the app, and you can pull down to look for them. Before, you had to switch tabs or restart the app (#134).
- Suggestions on an inbox card sit next to each other, and no longer slide under the Edit, Details and Accept buttons when there are many, their names are long or the text is large (#140).
- Sorting the inbox no longer skips documents or says "Nothing to sort" while some remain. Undo, Save and Remove from inbox no longer change a document on another server after a switch (#136).
- Screen reader and touch accessibility of the main screens: items are read once, Scan is a button, gestures have screen reader actions, small touch targets are larger, and low-contrast text is readable (#137).
- Search in the PDF preview and Find in the document content ignore accents and find words hyphenated at the end of a line. Editing the words of a full-text search in the preview no longer turns them into a phrase, and dates such as `created:previous month` are left out of it (#138).
- Switching to a server that cannot be reached can be cancelled, a switch that cannot be saved no longer signs you out, and old scans and shared copies are deleted when the app starts (#139).

## [1.7.1] - 2026-12-23

### Added
- Share a password-protected copy of a PDF from the document actions. The copy is encrypted with AES-256. Its pages become images, so its text can't be selected or searched.
- Search inside the PDF preview, with highlighted matches and next/previous (GitHub and Play builds) (#98).
- Find in the content of a document: highlights every match in the OCR text, with next/previous and a match count (#97).
- Choose the expiry (1, 7 or 30 days, or never) and file version (archive or original) when creating a share link. Existing links show their expiry as a local date (#101).
- Applying a document template on upload now sets its storage path too, including for scanned pages and uploads queued offline. You can change or remove it before uploading (#121).

### Fixed
- **Redactions now cover what you drew them over.** In versions 1.1.0 to 1.7.0, drawings, highlights and redactions made with Annotate were exported in a different place and size than shown on screen, so text you meant to hide could still be readable. Check any redacted PDF you shared or saved from those versions (#128).
- The last items and buttons on Settings, document details and the other screens and sheets outside the bottom tabs are no longer hidden behind Android's navigation buttons, also in landscape (#74).
- Annotated PDFs keep their original page size, to within a point, and exporting fails with a message if a page cannot be read, instead of leaving it out (#128).
- Copies of documents made to preview, annotate, compress or protect them no longer pile up in the app's cache. Copies left by earlier versions are removed at the next start (#128).
- Switching to a server profile that fails no longer signs you out, and the app says why it failed (#127).
- The connection test recognizes servers that are too old, also behind a redirect. When the server refuses the app's API version, the message says whether to update the server or the app, if that can be told (#127).
- Sign-in and connection test errors are translated into French (#127).
- Applying a template leaves out, and names, details that are no longer found on the server. Before, the server rejected the whole upload (#126).
- The PDF quality slider now works on scans that use an enhancement preset (#126).
- "Apply template" on the upload screen now loads your saved templates instead of saying none are saved.
- Compressing a PDF now fails with a message if a page cannot be read, instead of producing a copy with pages missing.
- The share links on a document now belong to that document. Before, share links of other documents were listed too. Expired links are left out if you can edit the document. If the links can't be loaded, the app says so instead of showing "No share links".
- Signing in, testing the connection or switching to a server older than Paperless-ngx 2.16 now says that 2.16 or newer is needed, and the documented minimum version is corrected (#115).
- The share links list no longer shows outdated results when reloads overlap, and a failed load can be retried (#119).
- Compressed and password-protected PDFs keep their original page size, to within a point (#117).
- The app deletes its temporary copies of documents after sharing or saving them from the document screen or the Library (#117).
- Scanned pages that finish processing at the same moment no longer overwrite each other (#118).
- The PDF preview shows the remaining pages when some cannot be loaded, and a preview opened from a search marks the separate words when the exact phrase is not in the document (GitHub and Play builds) (#122).

## [1.7.0] - 2026-12-22

### Added
- Configure a public address for share links per server. The login address still handles API requests (#78).
- Choose immediate biometric locking or allow 1, 5 or 15 minutes away. Cold starts and individually locked documents still require authentication (#76).
- Sign in with a compatible OpenID Connect provider in the system browser. See the [setup guide](docs/sso.md) (#51).
- English and French translations cover the interface, Android widget and upload notifications. See the [translation guide](docs/localization.md) (#45).

### Fixed
- Align Android and F-Droid dependencies with the pinned Flutter SDK. CI checks both F-Droid lockfile strategies (#77).

## [1.6.0] - 2026-12-20

### Added
- Ask questions about a document or your archive with Paperless-ngx native chat. Choose a chat backend when both are available. The Chat tab stays hidden when neither is configured (#50, #70, #73).
- Review native AI metadata suggestions, including storage paths, and see accepted suggestions for supported fields in the edit trail (#44, #68, #69).

### Fixed
- Scroll through and select the full OCR text in document details, including content beyond the first 20 lines (#75).
- Keep the bottom navigation inset when the keyboard opens (#74).
- Refresh the document list without losing filters. The primary Scan button opens the camera again (#65, #48).
- Start locked when biometric lock is enabled. Hide locked document previews and metadata in lists and apply lock checks to list exports (#53, #56, #66, #67).
- Keep chat credentials on the original server during redirects and limit how much data the app copies from shared files (#54, #55, #57).

## [1.5.2] - 2026-10-03

### Fixed
- **The Trash shows when a document was actually deleted.** Each row showed the document's last-modified time, read in UTC, so it could be off by a day. It now shows the deletion date Paperless-ngx records, in your own time zone
- **Old copies of a re-typed document are cleaned up.** When a document's file type changed on the server, for example a text file that Paperless later archived as a PDF, the copy the app had saved under the old type stayed on your phone. It is now removed once the new one downloads

## [1.5.1] - 2026-10-01

### Fixed
- **The document viewer's title is readable again.** The page counter at the top of the viewer ("Page 1 of 3") was drawn near-black on the viewer's black bar, so you could barely see it. It is white now, like the back button. The scanner's Crop screen had the same problem and is fixed too

## [1.5.0] - 2026-09-30

### Added
- **The scanner remembers your enhancement preset.** It reset to Auto every time, so if you prefer your pages unprocessed you had to pick None again before each batch scan. The preset you choose on the scanner is now kept, None included, until you change it. Adjusting one batch still only affects that batch (#42)

### Fixed
- **Moving a document to the trash works again.** Delete failed with "The server rejected the request", because the app asked Paperless-ngx for an action it has never supported; newer 3.x servers reject it outright (#39)
- **The Trash screen works.** It could list your live documents instead of the trashed ones, Restore was rejected, and Delete permanently never removed anything. All three now use Paperless-ngx's trash, restored documents show up in your library straight away, and a failure says why
- **Bulk "Redo OCR" works again.** It was rejected by the server on current Paperless-ngx 2.x and 3.x (#41)
- **Documents that aren't PDFs are saved and shared as what they are.** Paperless-ngx keeps some documents only as the original you uploaded (plain text, CSV, or anything when archiving is turned off). The app still named them `.pdf` and handed them to other apps as PDFs. They are now saved and shared with their real type, the viewer offers to share a file it can't preview instead of failing, and Annotate and Compress explain that they only work on PDFs (#43)

## [1.4.0] - 2026-09-24

### Added
- **A server behind your own certificate authority now works.** If your Paperless-ngx runs on a private address or a `.lan` name, no public authority will issue it a certificate, so people issue their own — and installing that root certificate on the phone had no effect, because the app never read the certificates you install yourself, only the ones that ship with Android. Install your CA's root under Android Settings > Security > Encryption & credentials > Install a certificate > CA certificate, restart Paperless Go, and it connects

### Fixed
- **The connection test on the login screen says why it failed.** It showed a red exclamation mark and nothing else, whatever had gone wrong — an unreachable host, a timeout and an untrusted certificate all looked identical. It now names the reason, and for a certificate it cannot verify it explains how to install your CA's root
- **A scanned page that cannot be read is no longer left out of the PDF in silence.** If one image in a scan failed to decode it was quietly skipped, so a five-page scan could upload as four pages. The preview hid this, because it showed the photos you took rather than the pages of the finished PDF. Such a page is now named and the PDF is not built until it is re-scanned
- **A scanned photo no longer lands sideways on the page.** When enhancement failed for one page of a scan, that page kept the camera's own rotation, which the PDF applied but the page shape did not account for — leaving an upright image squeezed into a narrow strip across a sideways page

## [1.3.0] - 2026-09-07

### Added
- **A download folder you choose, and files that actually land in it.** Settings > Storage > Download folder lets you pick any folder on the device or an SD card; the choice is remembered across restarts. Every place that offered Share now also offers "Save to folder" — the document list, a document's own menu, the compress action, the annotation editor, and bulk selection. Until now "Download" wrote to a private cache directory you could not open from any file manager and Android could clear at any time
- **A start screen setting.** Settings > Appearance > Start screen picks whether the app opens on Library or Inbox
- **The upload queue is visible before something goes wrong.** Library and Inbox now show a quiet line whenever documents are still waiting to reach your server, and tapping it opens the queue. Previously nothing appeared until an upload had already failed, so files waiting on a bad connection were invisible unless you went looking in Settings

### Changed
- **The app opens on Library instead of Inbox**, and the tabs are ordered Library, Inbox, Scan, Chat to match. Inbox is a triage queue; it was the only way in, and it also sat in front of every file shared into the app
- **Settings is reachable from Inbox**, not just from Library
- An upload stuck in the queue for over 30 days without reaching the server now has its file removed from this device, freeing the storage it was holding. This only happens once the queue screen (Settings > Upload queue) can show you it happened, and only after two independent checks a day apart agree the upload is genuinely that old — a single clock hiccup on the device cannot delete anything. Previously the file was kept forever, growing unbounded

### Fixed
- **A file shared into the app that could not be read now says so.** If the app cannot open what another app handed it, you get "Could not read the shared file. Try sharing it again from the app it came from." Previously the app simply opened on its start screen with no upload and no explanation, which looked like the share had been ignored. Sharing several files at once where only some can be read now opens the readable ones and tells you how many were skipped
- **Library no longer shows "Failed to load documents" right after opening the app.** The list asked the server for documents before the saved login had finished loading, failed, and stayed failed until you pressed Retry. Trash had the same fault
- **"Open with" from a file manager no longer detours through the Inbox**, and a file shared while the app was returning from the background is no longer lost
- The "Filed" confirmation in the Inbox dismisses itself again instead of staying on screen

## [1.2.2] - 2026-08-25

### Fixed
- **F-Droid builds work again.** The dependency lockfile the F-Droid build is pinned to still listed a package this app stopped using in 1.1.8, which makes F-Droid's build fail outright rather than degrade. Every F-Droid tag since then would have failed to build, leaving F-Droid users stranded on 1.1.7 — without the share-intent fixes, the upload queue, or any of the data-loss fixes released since. There is no change to the app itself in this release

### Changed
- Release tags are now pushed to the GitLab mirror automatically. F-Droid watches the mirror for new tags, and the mirror had twice fallen far enough behind GitHub that F-Droid could not see releases that existed

## [1.2.1] - 2026-08-22

### Fixed
- An upload the app has given up on no longer explains itself twice. The reason under the document said one thing and the "Details" line underneath restated it in slightly different words; Details now appears only when there is a real error to show

### Changed
- A release build made without the signing keystore is now **unsigned** rather than being signed with Android's public debug key. This only affects people building from source: the resulting APK must be signed before it can be installed, which is what building from source should require. A debug-signed build looked like a normal release but could never be upgraded by a real one, and could be replaced in place by any other debug-signed APK

## [1.2.0] - 2026-08-19

### Added
- **Upload queue screen.** Documents waiting to reach your server were completely invisible until now. Settings > Upload queue shows everything queued, what state it is in, and why an upload failed, with Retry and Delete on each one. A banner appears on the Inbox when an upload has stopped trying, so you find out without going looking

### Fixed
- Retry now works on an upload the app had given up on after 30 days. It previously cleared the failure and then did nothing at all, on exactly the uploads most in need of rescuing
- Deleting a queued upload no longer risks it being uploaded anyway a moment later
- A single damaged queue entry no longer hides the entire queue. One unreadable row used to make every other queued document invisible and unsendable, permanently; damaged entries are now skipped and reported
- Edits you make offline (title, correspondent, document type, storage path) are applied in the order you made them, even if the device clock changes between them. A clock moving backwards could previously leave a document with a value you had already replaced
- A queued upload no longer burns its retry budget on tags it cannot read

### Changed
- Deleting all failed uploads now tells you when some of them belong to a different server profile, and which

## [1.1.9] - 2026-08-18

### Fixed
- Sharing a file into Paperless Go now works reliably. Four separate faults could each lose a share: the app resolved the *previous* share instead of the new one, a share that arrived before the app was listening was dropped entirely, relaunching a killed app from Recents re-imported the same file again, and a shared file could flash "Page not found" while your session was still being restored
- An upload that cannot reach the server is no longer lost. Being offline, having no server configured yet, or a server name that does not resolve now queue the document and retry it later — on reconnect, on sign-in, and on app launch, not only when the network happens to blip
- Queued documents are no longer stored where Android can delete them under storage pressure. They are copied into the app's private storage and released only once the upload succeeds
- Signing out, or switching server profiles, no longer deletes everything waiting in the upload queue
- A queued upload is now bound to the server it was queued for, so switching profiles cannot send a document to the wrong account
- Being offline no longer burns the retry budget. Five launches without signal used to terminally fail a perfectly good upload, and it was then never retried

### Changed
- A queued upload that has not reached the server for 30 days is marked as failed but its file is **kept**, not deleted. The queue has no screen yet, so nothing can warn you before a document is discarded — and the 30-day timer relies on the device clock, which can jump. Keeping the file means a clock change costs storage rather than the document itself. Files for abandoned uploads will accumulate until a queue screen exists to manage them

## [1.1.8] - 2026-08-11

### Changed
- Document detail screen now has one primary action button with the rest grouped into an overflow menu
- Bulk edit (tags, correspondent, document type) now goes through a single consistent picker sheet

### Fixed
- Remove "Password Protect & Share" — it re-encoded the PDF and silently ignored the password without ever encrypting the file, giving a false sense of protection. No encryption library the app can legally bundle (Syncfusion is proprietary, incompatible with AGPL-3.0; the bundled `pdf` package only exposes an abstract encryption extension point, not an implementation) makes this honest to keep without a from-scratch cryptographic implementation, which needs dedicated security review rather than a quick fix. "Compress & Share" is unaffected.

## [1.1.5] - 2026-07-06

### Changed
- Bundle Inter as a variable font asset — the app no longer fetches fonts from Google's CDN at runtime

## [1.1.3] - 2026-06-19

### Fixed
- Route shared images through the scan → PDF pipeline (single and multi-page) instead of uploading the raw image
- Fix accessibility issues and a hardcoded version string

### Added
- Screen-reader semantic labels on interactive elements

### Changed
- Warmer empty states, locale-aware dates, and refined text theme weights
- Introduce design tokens for spacing and border radius

## [1.1.2] - 2026-04-24

### Changed
- Per-architecture APKs (arm, arm64, x86_64) for smaller download size on F-Droid

## [1.1.1] - 2026-04-24

### Fixed
- Fix login failing on servers behind reverse proxies (HTTP 302)
- Fix "Connection failed: null" error message on login failure
- Fix circular dependency crash when logging in

## [1.1.0] - 2026-03-29

### Added
- Add annotate action to document detail with drawing canvas, tools, and page navigation
- Add annotation model with undo/redo support
- Add workflow caching for offline mode with complete cache coverage
- Add shimmer skeleton loaders for dashboard and workflows screens
- Add shared EmptyState widget standardized across screens
- Add compress, share, and password protect actions to document detail
- Add PDF compress and password protect service
- Add native PDF page renderer via platform channel
- Add rotate and split PDF tools to document detail popup menu
- Add page range parser with validation for split operations
- Add custom fields management screen with create, rename, and delete operations
- Add custom field data type helpers and CRUD API methods
- Add workflows list screen with toggle and workflow detail screen
- Add workflow helper functions for type and source label lookups
- Add DashboardScreen with pull-to-refresh stat card grid
- Add DashboardStatistics model and provider
- Add long-press chip management for saved view delete and rename
- Add save-as-view button and dialog for filter-based saved views
- Add createSavedView, deleteSavedView, updateSavedView API methods
- Add AI edit trail section in document detail showing OCR-suggested metadata
- Add scan date shortcut below created date in document detail
- Add fastlane metadata for F-Droid
- Add OCR metadata suggestions for image file picker uploads
- Add Share button to bulk document selection bar
- Add long-press context menu with Share action on document cards
- Add offline edit queue with coalescing and auto-sync on reconnect
- Add Android home screen widget with document count and quick scan/upload buttons
- Add document templates with Drift storage, management UI, and upload integration
- Add per-document biometric lock with Drift storage
- Add annotation compositing export service
- Add batch OCR re-run to bulk action bar

### Changed
- Wire DashboardScreen as home tab and move Inbox to /inbox
- Standardize error states with icon, message, and retry button across all screens
- Replace hardcoded colors with theme-aware alternatives for dark mode
- Show fast preview on preset change for single-page scans
- Read crop screen image bytes once instead of twice
- Wire annotation compositing into save/share flow

### Fixed
- Fix DropdownButtonFormField value and remove controller disposal
- Fix empty select options guard in forms
- Fix typed maps in filters bar and detail screen
- Fix scrollable dashboard layout and loading state
- Fix document tag rule type limitation
- Fix paginated workflows provider and keepAlive behavior
- Fix RefreshIndicator placement and error detail display
- Fix related_document field handling as int or string from API
- Fix expose documentId in UploadState after successful upload
- Fix custom field select picker using extraData options
- Fix re-enforce minimum crop size after edge clamping
- Fix prevent double-tap race in scan page rotation
- Fix delete old temp files after rotate and crop in scan review
- Fix share context.mounted guard and clear selection after bulk share
- Fix case-sensitive exact match behavior
- Fix Android VIEW intent URI handling in router redirect
- Fix auth guard application after VIEW intent redirect
- Fix atomic edit queue coalescing, secure biometric gate default, efficient hasPending, and widget dark mode

## [1.0.3] - 2026-03-08

### Added
- Extract ML Kit into swappable modules for F-Droid FOSS builds
- Add speed optimizations for image filters: separable box blur, fast 3×3 sharpen, inline binarize

### Changed
- Unify preset pipeline and remove duplicate filter logic

### Fixed
- Fix upload state, share intent, image cache, regex matcher, and polling auth bugs
- Fix CSRF race condition and retry interceptor silent hang
- Fix F-Droid build recipe and disable dependency metadata

## [1.0.2] - 2026-03-08

### Added
- Add crop/rotate tools for document images
- Add batch scan feature
- Add OCR metadata suggestions
- Add VIEW intent filter and expand share support for all document types

### Changed
- Speed up image filters with detailed processing progress UI
- Optimize enhance pipeline

### Fixed
- Fix nullable created date field handling
- Fix bulk trash operations
- Fix upload retry cap
- Fix documents disappearing after re-login
- Fix PDF rendering speed
- Fix adaptive contrast artifacts
- Fix tag picker keyboard behavior

## [1.0.1] - 2026-03-08

### Added
- Add ML Kit deskew for document image enhancement
- Add ProGuard rules for ML Kit release builds
- Enable login autofill on authentication screen
- Parallelize image enhancement pipeline

### Changed
- Rename package to com.ventoux.paperlessgo
- Improve AppBar button styling and contrast
- Auto-orient EXIF images in scanner to match device orientation

### Fixed
- Fix CSRF 403 error on bulk edit operations
- Fix scanner UX issues with image orientation

## [1.0.0] - 2026-02-26

### Added
- Add offline cache with Drift/SQLite storage
- Add storage paths management
- Add speed dial FAB for quick actions
- Add bulk operations support
- Add document-specific AI chat with SSE streaming
- Add biometric authentication
- Add app icon, feature graphic, and Play Store listing
- Add privacy policy and F-Droid metadata

### Fixed
- Fix AI chat authentication and race conditions
- Fix settings dialog crashes
- Fix note adding functionality
- Fix delete operation to use REST endpoint
- Fix bulk action count display
- Resolve 60+ bugs from multiple codebase audits

### Security
- License under AGPL-3.0
