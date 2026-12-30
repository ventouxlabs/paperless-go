# Frontend (Screens & State)

## Screen Tree (GoRouter)

```
/ redirects to Library or Inbox after authentication.

App shell (ShellRoute — bottom nav, Chat when available):
/inbox                 → InboxScreen
/documents             → DocumentsScreen
/scan                  → ScannerScreen
/chat                  → ChatScreen

Top-level routes:
/login                 → LoginScreen
/search                → SearchScreen
/search/similar/:id    → SimilarScreen
/upload-queue          → UploadQueueScreen
/labels                → LabelsScreen
/custom-fields         → CustomFieldsScreen
/templates             → TemplatesScreen
/workflows             → WorkflowsScreen
/workflows/:id         → WorkflowDetailScreen
/trash                 → TrashScreen
/settings              → SettingsScreen
/annotate              → AnnotateScreen  [extra: pdfPath, title]
/documents/:id         → DocumentDetailScreen  [?query= from a full-text search]
/documents/:id/preview → DocumentPreviewScreen [?query= opens with it searched]
/documents/:id/chat    → ChatScreen

Scan pipeline (pushed routes, outside shell):
/scan/review           → ScanReviewScreen
/scan/enhance          → EnhanceScreen
/scan/pdf-preview      → PdfPreviewScreen
/scan/upload           → UploadScreen

Biometric lock renders as a full-screen overlay (Stack in app.dart), not a route.
```

`ShellNavBar` keeps the bottom view padding when the keyboard consumes the normal inset. In document details, `DocumentContentSection` scrolls with the page so the entire OCR transcript remains accessible. Its find bar stays pinned while the text scrolls, and matches are painted behind the text so that typing does not lay it out again.

## State Management (Riverpod Notifiers)

| Notifier | File | State |
|----------|------|-------|
| DocumentsNotifier | documents/documents_notifier.dart | Paginated doc list, filters, sort |
| DocumentDetail, DocumentNotes | documents/document_detail_notifier.dart | Single doc CRUD, notes, custom fields |
| AiSuggestionsController | documents/ai_suggestions/ai_suggestions_notifier.dart | Native AI suggestion request state |
| AiEditTrail | documents/ai_edit_trail_notifier.dart | AI-suggested metadata edits |
| InboxNotifier | inbox/inbox_notifier.dart | Inbox items, swipe assign |
| SearchNotifier | search/search_notifier.dart | Search query, autocomplete, results |
| LabelsNotifier | labels/labels_notifier.dart | Tags, correspondents, doc types, storage paths |
| ChatNotifier | ai_chat/chat_notifier.dart | AI chat messages, streaming |
| TrashNotifier | trash/trash_notifier.dart | Deleted docs, restore/purge |
| UploadNotifier | scanner/upload_notifier.dart | Upload queue, task polling |
| TemplateService | core/services/template_service.dart | Document upload templates |

## Shared Widgets

- `DocumentCard` — shared/widgets/document_card.dart
- `EmptyState` — shared/widgets/empty_state.dart
- `DocumentListSkeleton` — shared/widgets/loading_skeleton.dart
- `TagChip` — shared/widgets/tag_chip.dart
- `BulkActionBar` — documents/bulk_action_bar.dart
- `FilterBottomSheet` — documents/filter_bottom_sheet.dart
- `CropOverlay` — scanner/widgets/crop_overlay.dart

## Scan / Share-to-PDF Pipeline

Entry points:
```
ScannerScreen "Scan"/"Batch Scan" (camera)  → /scan/review
ScannerScreen "Upload File" (file_picker)    → /scan/upload  (direct, any file)
Share from another app (SharePlugin.kt → Flutter platform channels)
    → upload/share_intent_handler.dart::resolveShareRoute (routes by file TYPE)
        images (1+)            → /scan/review   (wrapped to PDF via the pipeline)
        first file if no images  → /scan/upload   (direct upload)
```

Pipeline:
```
/scan/review  ScanReviewScreen (reorder/rotate/crop/delete pages)
    → /scan/enhance  EnhanceScreen (presets: None, Auto, Receipt, B&W Text, Grayscale, Color Doc, Photo)
        → image_enhancer.dart — contrast, binarize, sharpen, shadow removal, deskew
        → mlkit_deskew.dart — ML Kit deskew (stub on F-Droid)
    → /scan/pdf-preview  PdfPreviewScreen — PdfGenerator.generatePdf (quality slider)
    → /scan/upload  UploadScreen (metadata, tags, correspondent, template)
        → upload_notifier.dart → PaperlessApi.uploadDocument() → poll /api/tasks/
```
