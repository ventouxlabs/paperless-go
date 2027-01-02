<p align="center">
  <img src="assets/feature-graphic.png" alt="Paperless Go" width="600" />
</p>

<p align="center">
  <strong>Your documents. Your server. Your pocket.</strong>
</p>

<p align="center">
  <a href="https://github.com/ventouxlabs/paperless-go/releases/latest"><img src="https://img.shields.io/github/v/release/ventouxlabs/paperless-go?style=flat-square&color=17A262" alt="GitHub Release" /></a>
  <a href="https://f-droid.org/packages/com.ventouxlabs.paperlessgo.nogoogle"><img src="https://img.shields.io/f-droid/v/com.ventouxlabs.paperlessgo.nogoogle?style=flat-square&color=17A262" alt="F-Droid" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/ventouxlabs/paperless-go?style=flat-square&color=17A262" alt="License: AGPL-3.0" /></a>
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.41-02569B?style=flat-square&logo=flutter" alt="Flutter" /></a>
</p>

---

A modern, open-source mobile client for [Paperless-ngx](https://github.com/paperless-ngx/paperless-ngx) — the self-hosted document management system. Browse, search, scan, upload, and manage your entire document library from your phone.

<p align="center">
  <img src="metadata/en-US/images/phoneScreenshots/1_library.png" width="180" alt="Library with sample documents" />
  &nbsp;&nbsp;
  <img src="metadata/en-US/images/phoneScreenshots/2_scan.png" width="180" alt="A scanned receipt after enhancement" />
  &nbsp;&nbsp;
  <img src="metadata/en-US/images/phoneScreenshots/3_inbox.png" width="180" alt="Swiping a document in the inbox" />
  &nbsp;&nbsp;
  <img src="metadata/en-US/images/phoneScreenshots/4_ask.png" width="180" alt="Chat answering a question about a receipt" />
</p>

## Install

[<img src="https://fdroid.gitlab.io/artwork/badge/get-it-on.png" alt="Get it on F-Droid" height="60">](https://f-droid.org/packages/com.ventouxlabs.paperlessgo.nogoogle)
[<img src="https://raw.githubusercontent.com/nickmitchko/FileHost/master/artifacts/icons/get-it-on-github.png" alt="Get it on GitHub" height="60">](https://github.com/ventouxlabs/paperless-go/releases/latest)

- **F-Droid** — Check the version on the [package page](https://f-droid.org/packages/com.ventouxlabs.paperlessgo.nogoogle/). F-Droid builds can lag behind GitHub and omit ML Kit.
- **GitHub Releases** — Includes ML Kit for better document deskew and OCR suggestions

[Latest APK release](https://github.com/ventouxlabs/paperless-go/releases/latest) · [v1.8.1 release notes](CHANGELOG.md#181---2026-12-31)

## Features

### Core
- **Full-text search** with autocomplete across your entire library
- **Advanced filtering** by tags, correspondent, document type, date range
- **Saved views** — reusable filter and sort combinations
- **Similar documents** — find related documents by content
- **PDF viewer** with inline thumbnails and previews
- **Search in the PDF** with highlighted matches (not in the F-Droid build)

### Capture
- **Camera scanner** with seven image presets (None, Auto, Receipt, B&W Text, Grayscale, Color Doc, Photo)
- **File upload** from device storage
- **Share intent** — send files from any app directly to Paperless
- **Document templates** — save reusable upload presets

### Edit & Organize
- **Label management** — tags, correspondents, document types, storage paths
- **Metadata editing** with custom fields
- **PDF annotation** — draw, highlight, redact, export back to server
- **Bulk operations** — tag, re-tag, delete, batch OCR, merge
- **Inbox quick-assign** with swipe gestures, and a fresh start if your archive was never sorted
- **Document notes** and **share links** with expiration

### Intelligence
- **AI chat** — ask about your archive or one document using native Paperless-ngx AI or [Paperless-AI](https://github.com/clusterzx/paperless-ai)
- **Suggest with AI** — review and edit native metadata suggestions, including storage paths, before saving
- **OCR metadata suggestions** — auto-suggest title, correspondent, tags from scanned text (ML Kit builds)

### Mobile-First
- **Cached metadata** — reuse saved tags and correspondents offline
- **Offline edit queue** — queue changes, auto-sync on reconnect
- **Biometric auth** — app-level and per-document fingerprint/face lock
- **Dark mode** — system-aware with manual override
- **Home screen widget** — document count + quick-launch scan/upload
- **Multi-server** — switch between Paperless-ngx instances
- **Trash management** — view and restore deleted documents

## Requirements

- [Paperless-ngx](https://github.com/paperless-ngx/paperless-ngx) 2.16 or newer (self-hosted)
- Android 7.0+ (API 24)

## Getting Started

1. Install from F-Droid, GitHub Releases, or build from source
2. Enter your server URL (e.g. `https://paperless.example.com`)
3. Log in with username/password or paste an API token
4. Start managing your documents

### Try native AI in v1.6.0

1. Connect to a Paperless-ngx 3.x server with native AI enabled. Paperless Go detects it automatically and uses your existing login. Leave the **Paperless-AI URL** blank for native chat.
2. Tap **Chat** to search across your archive, or open a document and choose **More actions → Chat about document**. Include all context in each question because native chat treats each one independently.
3. On a document you can edit, choose **More actions → Suggest with AI**. This sends the document text to your server’s AI provider. Review the fields, check **Use this title** if you want the proposed title, then tap **Save**.

**Using Paperless-AI separately?** Enter its URL and credentials under **Settings → AI Chat**, then tap **Verify Connection**. Under **Settings → Account → Chat backend**, **Auto** prefers native AI. You can also select either backend exclusively. If no backend matches your selection, the Chat tab stays hidden.

### Read and copy OCR text

Open a document and scroll to **Content**. Long-press to select and copy text anywhere in the full transcript, including beyond the first 20 lines. This section appears when the server returns text and works in both build variants from v1.6.0.

### New in v1.8.1

- Pasting a full server address into the sign-in field, which already starts with `https://`, works.
- The message after filing a document no longer covers the **Accept** button of the next one.

### New in v1.8.0

- **Start fresh** in the inbox: tap its title or count to show only documents added from now on. Older ones stay unchanged on the server and can be shown again.
- The inbox shows the most recently added documents first, looks for new ones when you return, and can be pulled down to refresh.
- Search in PDFs and document text ignores accents and finds words split at the end of a line (the preview search is not in the F-Droid build).
- The main screens work better with a screen reader.

### New in v1.7.1

- **Check PDFs you redacted with versions 1.1.0 to 1.7.0.** Redactions were exported in a different place than shown on screen, so the text may still be readable. This version fixes it. Redact the original again if needed.
- Find text in the content of a document, and in the PDF preview (the preview search is not in the F-Droid build).
- Share a password-protected copy of a PDF from **More actions**. Its pages become images, so its text can't be selected.
- Choose the expiry and file version when you create a share link.

### New in v1.7.0

- [Browser sign-in](docs/sso.md) works with compatible OpenID Connect providers. Password and token sign-in remain available.
- The app follows device language preferences for [English and French](docs/localization.md), including document management, scanning, uploads, chat and the Android widget. Other languages fall back to English.
- In **Settings**, set **Public URL for share links** to the public base address, including any path prefix. Leave it blank to use your login address. Check the first copied link before sharing it.
- With biometric lock enabled, **Require unlock after** lets you return within 1, 5 or 15 minutes. The default is immediate. Cold starts and individual document locks still require authentication.

## Build from Source

```bash
git clone https://github.com/ventouxlabs/paperless-go.git
cd paperless-go
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

**Prerequisites:** [Flutter](https://docs.flutter.dev/get-started/install) 3.41.3 (CI), Android SDK and JDK 17

Release build with obfuscation:
```bash
flutter build apk --release --obfuscate --split-debug-info=./debug-info/
```

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | [Flutter](https://flutter.dev) |
| State | [Riverpod](https://riverpod.dev) |
| HTTP | [Dio](https://pub.dev/packages/dio) |
| Navigation | [GoRouter](https://pub.dev/packages/go_router) |
| Database | [Drift](https://drift.simonbinder.eu) (SQLite) |
| Auth Storage | [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) |
| PDF | [pdfrx](https://pub.dev/packages/pdfrx), [pdfx](https://pub.dev/packages/pdfx) in the F-Droid build |
| Scanner | [cunning_document_scanner](https://pub.dev/packages/cunning_document_scanner) |
| Biometrics | [local_auth](https://pub.dev/packages/local_auth) |
| Widget | [home_widget](https://pub.dev/packages/home_widget) |
| OCR | [google_mlkit_text_recognition](https://pub.dev/packages/google_mlkit_text_recognition) |

[Feature guide](PAPERLESS_FEATURES.md) · [Code maps](docs/CODEMAPS/INDEX.md) · [Release workflow and priorities](docs/prp/release-workflow.md)

## Contributing

Contributions welcome! Please open an issue first to discuss what you'd like to change.

1. Fork the repo
2. Create a feature branch (`git checkout -b feature/my-feature`)
3. Commit your changes using [conventional commits](https://www.conventionalcommits.org/)
4. Push and open a PR

## Privacy

Paperless Go connects to your Paperless-ngx server and, if configured, your Paperless-AI instance. AI requests may send questions and document text to the model provider configured by your server administrator. [Full privacy policy](PRIVACY_POLICY.md).

## License

[GNU Affero General Public License v3.0](LICENSE) — free to use, modify, and distribute. Source must remain open.

## Acknowledgments

- [Paperless-ngx](https://github.com/paperless-ngx/paperless-ngx) — the document management system
- [Paperless-AI](https://github.com/clusterzx/paperless-ai) — AI chat integration
