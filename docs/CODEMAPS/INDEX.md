# Paperless Go Codemaps — Index

For [Paperless Go 1.8.0+26](../../pubspec.yaml) and later changes on main.

Paperless Go is a modern Flutter client for Paperless-ngx with:
- **State Management:** Riverpod + Notifiers
- **HTTP Client:** Dio
- **Database:** Drift/SQLite
- **Navigation:** GoRouter
- **Code Generation:** freezed, json_serializable, riverpod_generator

## Codemap Files

| File | Scope | Purpose |
|------|-------|---------|
| [`architecture.md`](./architecture.md) | System-wide | High-level layers, data flow, auth pipeline |
| [`frontend.md`](./frontend.md) | UI/Navigation | Page tree, widgets, navigation structure, Riverpod providers |
| [`data.md`](./data.md) | API & Models | Paperless-ngx API endpoints, models, Drift tables |
| [`dependencies.md`](./dependencies.md) | External | Pub packages, versions, native integrations |

## Quick Navigation

**User Flow (Login → Browse → Upload):**
1. Start: `LoginScreen` → `auth_provider.dart`
2. Navigate: `DocumentsScreen` (Library by default) or `InboxScreen`
3. Upload: `ScannerScreen` → `UploadScreen`

**State Management Pattern:**
- Providers: `lib/core/auth/auth_provider.dart`, `lib/core/api/api_providers.dart`
- Notifiers: `lib/features/<feature>/*_notifier.dart`
- Riverpod Generators: `@riverpod` + `dart run build_runner build`

**Data Sources:**
- Remote: `PaperlessApi` → Dio HTTP client
- Local: Drift database + `CacheRepository`
- Queue: `UploadQueueService`, `EditQueueProcessor`

## Key Files Reference

### Core Layer
- `lib/main.dart` — App entry point, ProviderScope setup
- `lib/app.dart` — GoRouter, auth redirect, shell UI
- `lib/core/auth/` — Authentication state, login logic
- `lib/core/api/` — Dio client, API endpoints
- `lib/core/database/` — Drift schema, cache repository

### Feature Screens
- `lib/features/login/` — Credentials & token login
- `lib/features/documents/` — Document list, detail, bulk edit
- `lib/features/scanner/` — Image capture, PDF generation, upload flow
- `lib/features/search/` — Full-text search, similar documents
- `lib/features/upload/` — Android share intent handler
- `lib/features/upload_queue/` — Pending uploads, retry and removal

### Shared
- `lib/shared/widgets/` — Reusable UI components
- `lib/core/design_tokens.dart` — Theme colors, spacing and radii

## Changes in 1.6.0

| Behavior | Implementation | Regression test |
|---|---|---|
| Full OCR text in document details, and find in it | [DocumentContentSection](../../lib/features/documents/document_content_section.dart) | [Document text](../../test/widget/documents/document_content_section_test.dart) |
| Bottom navigation keeps the system inset | [ShellNavBar](../../lib/app.dart) | [Navigation padding](../../test/widget/shell_nav_bar_test.dart) |
| Native AI storage paths and edit history | [Suggestion flow](../../lib/features/documents/ai_suggestions/) | [Document tests](../../test/unit/documents/) |

## Testing Structure

```
test/
├── unit/<feature>/               # Business logic tests, mirrors lib/features/<feature>/
│   ├── api/                      # API client tests (mocked via http_mock_adapter)
│   └── models/                   # Serialization tests
├── widget/<feature>/             # Widget tests
├── widget/goldens/               # Golden (matchesGoldenFile) tests
├── features/scanner/             # Filter-pipeline tests, mirrors lib/features/scanner/
├── fixtures/api/                 # Recorded JSON fixtures for API tests
└── test_utils/                   # Shared test helpers (font loading, golden surface sizing)
```

Device tests live in `integration_test/`: Android navigation, login, share and
scan, export destination and browser sign-in. CI can run the
[navigation](../navigation-check.md) and
[login, share and scan](../device-flow-tests.md) tests on an emulator on request.
Tests in `test/live/` need a server and are skipped without one. CI can run the
[server tests](../server-tests.md) against Paperless-ngx containers on request.
The native chat test needs a server with an AI model.

## Development Commands

```bash
# Code generation
dart run build_runner build --delete-conflicting-outputs

# Testing
flutter test                    # Tests under test/
flutter test --coverage         # With coverage report

# Analysis
dart analyze                    # Lint warnings
dart format --set-exit-if-changed .

# Building
flutter build apk --release --obfuscate --split-debug-info=./debug-info/
```

---

**For detailed breakdowns, see individual codemap files.**
