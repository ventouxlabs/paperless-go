# Dependencies

## External Services

| Service | Purpose | Integration Point |
|---------|---------|-------------------|
| Paperless-ngx | Document management backend | core/api/paperless_api.dart |
| Native Paperless-ngx chat | Built-in server AI | features/ai_chat/native_chat_service.dart |
| Paperless-AI | Optional external chat | features/ai_chat/chat_service.dart |

## Runtime Dependencies (pubspec.yaml)

### Core

| Package | Version | Purpose |
|---------|---------|---------|
| flutter_riverpod | ^2.6.1 | State management |
| riverpod_annotation | ^2.6.1 | Riverpod codegen annotations |
| dio | ^5.7.0 | HTTP client |
| go_router | ^14.0.0 | Declarative routing |
| drift | ^2.22.1 | SQLite ORM (offline cache) |
| sqlite3_flutter_libs | ^0.5.28 | SQLite native bindings |
| flutter_secure_storage | ^9.2.4 | Keychain/EncryptedSharedPrefs |
| flutter_appauth | 12.1.0 | Browser sign-in via OpenID Connect |
| flutter_localizations | Flutter SDK | English and French resources |

### UI

| Package | Version | Purpose |
|---------|---------|---------|
| cached_network_image | ^3.4.1 | Image caching with auth headers |
| flutter_cache_manager | ^3.4.1 | Disk cache for images |
| flutter_markdown | ^0.7.4 | Markdown rendering (AI chat) |
| shimmer | ^3.0.0 | Loading skeleton effects |

### Features

| Package | Version | Purpose |
|---------|---------|---------|
| pdfrx | 2.4.5 | PDF viewing and search (stripped for F-Droid) |
| pdfx | ^2.8.0 | PDF viewing in the F-Droid build |
| pdf | ^3.11.1 | PDF generation (scanner output) |
| cunning_document_scanner | ^1.4.0 | Camera document scanning |
| file_picker | ^8.1.7 | File selection for upload |
| image | ^4.3.0 | Image processing (enhance pipeline) |
| local_auth | ^2.3.0 | Biometric authentication |
| home_widget | ^0.7.0 | Android home screen widget |
| share_plus | ^10.1.4 | Share documents |
| saf | ^2.1.2 | Android Storage Access Framework |
| url_launcher | ^6.3.1 | Open URLs |
| connectivity_plus | ^6.1.1 | Network status detection |
| flutter_local_notifications | ^18.0.1 | Upload/task notifications |
| google_mlkit_text_recognition | ^0.15.1 | OCR (stripped for F-Droid) |
| intl | ^0.20.2 | Date/number formatting |

Inter and Space Grotesk ship in `assets/fonts/`. Incoming Android shares use `SharePlugin.kt` and Flutter platform channels.

### Build and test

| Package | Version | Purpose |
|---------|---------|---------|
| http_mock_adapter | ^0.6.1 | Mock Dio requests |
| build_runner | ^2.4.14 | Code generation runner |
| drift_dev | ^2.22.1 | Drift codegen |
| json_serializable | ^6.9.4 | JSON codegen |
| riverpod_generator | ^2.6.3 | Riverpod codegen |
| freezed | ^2.5.7 | Immutable model codegen |
| flutter_lints | ^5.0.0 | Lint rules |
| flutter_launcher_icons | ^0.14.3 | App icon generation |

## F-Droid vs Play Store

| Capability | Play Store (ML Kit) | F-Droid (stub) |
|------------|--------------------|--------------------|
| Document deskew | google_mlkit_text_recognition | pure-Dart deskew (filters/deskew.dart) |
| OCR suggestions | ocr_extractor.dart | ocr_extractor_stub.dart (no-op) |
| PDF preview | pdf_viewer.dart (pdfrx, with search) | pdf_viewer_stub.dart (pdfx, no search) |

Swap files: `mlkit_deskew.dart` ↔ `mlkit_deskew_stub.dart`, `ocr_extractor.dart` ↔ `ocr_extractor_stub.dart`, `pdf_viewer.dart` ↔ `pdf_viewer_stub.dart`

pdfrx brings a prebuilt PDFium library. `scripts/pdfium.sh` pins its checksums, places the verified files before a build and checks the packaged ones after it. Update the pins together with pdfrx.
