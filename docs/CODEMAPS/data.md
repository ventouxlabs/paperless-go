# Data Layer

## Models (core/models/)

Most models use Freezed and json_serializable. `AiSuggestions` has a handwritten parser for matched IDs and proposed names.

| Model | File | Key Fields |
|-------|------|------------|
| Document | document.dart | id, title, content, tags[], correspondent?, document_type?, storage_path?, created, custom_fields[], notes[], user_can_change? |
| Tag | tag.dart | id, name, color, text_color, is_inbox_tag, document_count |
| Correspondent | correspondent.dart | id, name, match, matching_algorithm, document_count |
| DocumentType | document_type.dart | id, name, match, matching_algorithm |
| StoragePath | storage_path.dart | id, name, path, match, matching_algorithm |
| CustomField | custom_field.dart | id, name, data_type (string/url/date/int/float/monetary/document_link/select) |
| SavedView | saved_view.dart | id, name, sort_field, sort_reverse, filter_rules[] |
| Note | note.dart | id, note, created, user{id, username} |
| Workflow | workflow.dart | id, name, order, enabled, triggers[], actions[] |
| DocumentTemplate | document_template.dart | id, name, correspondentId?, documentTypeId?, storagePathId?, tagIds[] |
| PaginatedResponse | api_response.dart | count, next?, previous?, results[] |

## API Client (core/api/)

`PaperlessApi` is declared in `paperless_api.dart`. Each resource is a mixin in a `part` file under `paperless_api/`, so callers keep one import and test fakes can override any method.

| File (`paperless_api/`) | Covers |
|------|--------|
| documents_api.dart | Documents, download, preview and thumbnail URLs, bulk edit, upload, reprocess |
| notes_api.dart, tags_api.dart, correspondents_api.dart, document_types_api.dart, storage_paths_api.dart, saved_views_api.dart, custom_fields_api.dart, workflows_api.dart | CRUD calls for that resource |
| trash_api.dart | Trash list, restore, empty, move to trash |
| share_links_api.dart, search_api.dart, tasks_api.dart | Share links, autocomplete, task polling |
| ai_api.dart | Native AI suggestions and chat |
| server_api.dart | UI settings and statistics |

## SQLite Cache (Drift)

Schema version 10 lives in `lib/core/database/app_database.dart`.

| Table | Columns | Purpose |
|-------|---------|---------|
| CachedDocuments | id, jsonData, cachedAt | Document cache schema |
| CachedTags | id, jsonData, cachedAt | Tag list cache |
| CachedCorrespondents | id, jsonData, cachedAt | Correspondent cache |
| CachedDocumentTypes | id, jsonData, cachedAt | Doc type cache |
| CachedStoragePaths | id, jsonData, cachedAt | Storage path cache |
| CachedSavedViews | id, jsonData, cachedAt | Saved view cache |
| CachedCustomFields | id, jsonData, cachedAt | Custom field cache |
| CachedWorkflows | id, jsonData, cachedAt | Workflow cache |
| PendingUploads | id, filePath, filename, title, correspondent, documentType, tagsJson, created, queuedAt, retryCount, lastError, isFailed, serverUrl, expiredAt, storagePath | Upload queue scoped to the destination server |
| PendingEdits | id, documentId, field, value, queuedAt | Offline edit queue |
| DocumentTemplates | id, jsonData | Upload presets |
| LockedDocuments | documentId | Local lock records |
| AiEdits | id, documentId, fieldName, oldValue, newValue, source, appliedAt | Metadata history for OCR, chat and native AI edits |

## Cache Strategy

The metadata providers in `core/api/api_providers.dart` request data from the server first.
On success, `CacheRepository` replaces the matching list in Drift. On failure,
providers return a nonempty cached list or rethrow the error. Clearing server
cache preserves pending uploads.

## Auth Storage

- `flutter_secure_storage` for tokens and server profiles
- `secure_storage.dart` — read/write/delete helpers
- `server_profiles.dart` — multi-server profile management
- `auth_provider.dart` — auth state, login, logout, profile switching
