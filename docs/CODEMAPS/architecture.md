# Architecture

```mermaid
flowchart LR
    UI[Flutter screens] --> State[Riverpod providers]
    State --> DB[(Drift cache)]
    State --> Auth[Secure storage]
    State --> API[PaperlessApi]
    API --> NGX[Paperless-ngx]
    State --> Chat[Chat backend selection]
    Chat -->|Native| API
    Chat -->|Separate login| AI[Paperless-AI]
```

## Request flow

1. `lib/main.dart` starts `PaperlessGoApp` inside a Riverpod `ProviderScope`.
2. GoRouter in `lib/app.dart` handles authentication and resolves `/` to the saved start screen. Library is the default. The shell keeps both queue processors alive.
3. Screens watch feature providers and notifiers. `core/api/api_providers.dart` supplies the active profile’s `PaperlessApi` client and cached metadata lists.
4. Dio sends requests to the user's Paperless-ngx server. `core/api/server_capabilities.dart` reads `/api/ui_settings/` to determine AI availability and permissions.
5. `features/ai_chat/native_chat_providers.dart` selects native chat or the optional Paperless-AI backend. Automatic selection prefers native chat. Native metadata suggestions live in `features/documents/ai_suggestions/`.

## Key Patterns

- **State**: Riverpod `@riverpod` annotation → code-gen `.g.dart`
- **Models**: Freezed + json_serializable → `.freezed.dart` + `.g.dart`
- **Offline**: SQLite cache via Drift; edit queue for offline mutations
- **Upload**: Background queue with task polling (`/api/tasks/`)
- **Auth**: Multi-server profiles stored in flutter_secure_storage
- **Navigation**: GoRouter with auth redirect guard
- **Scanner**: Camera/shared-image → review → enhance → PDF gen → upload; shared files routed by type in `share_intent_handler.dart` (images → pipeline, other → direct)

## Entry Points

- `lib/main.dart` — app bootstrap
- `lib/app.dart` — router + theme + share intent handler
