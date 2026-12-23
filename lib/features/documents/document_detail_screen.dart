import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/thumbnail_cache.dart';
import '../../core/auth/server_profiles.dart';
import '../../core/settings/public_share_url.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/document_lock_service.dart';
import '../../core/services/pdf_tools_service.dart';
import '../../core/api/api_providers.dart';
import '../../l10n/l10n.dart';
import '../custom_fields/custom_field_helpers.dart' show dataTypeLabel;
import '../../core/api/thumbnail_cache_bust.dart';
import '../../shared/widgets/destructive_button_style.dart';
import '../../shared/widgets/metadata_dropdown.dart';
import '../../core/models/custom_field.dart';
import '../../core/models/document.dart';
import '../../core/models/storage_path.dart';
import '../../core/models/tag.dart';
import '../../core/design_tokens.dart';
import '../../shared/widgets/metadata_sheet.dart';
import '../../shared/widgets/tag_chip.dart';
import '../../shared/save_to_folder_action.dart';
import '../../core/api/download_file_type.dart';
import '../../core/services/export_destination_service.dart';
import '../../core/services/export_temp_files.dart';
import 'ai_edit_diff.dart';
import 'ai_edit_trail_notifier.dart';
import 'ai_suggestions/ai_suggestions_action.dart';
import 'ai_suggestions/ai_suggestions_flow.dart';
import 'document_content_section.dart';
import 'document_detail_notifier.dart';
import 'documents_notifier.dart';
import 'metadata_save.dart';
import 'protect_pdf_dialog.dart';
import 'share_link_dialog.dart';
import 'ai_suggestions/ai_suggestions_prefill.dart';
import '../inbox/inbox_notifier.dart';
import '../../core/api/api_error_mapper.dart';
import '../ai_chat/native_chat_providers.dart';

class DocumentDetailScreen extends ConsumerStatefulWidget {
  final int documentId;

  /// The full-text search that led here. The preview opens with it searched.
  final String? searchQuery;

  const DocumentDetailScreen({
    super.key,
    required this.documentId,
    this.searchQuery,
  });

  @override
  ConsumerState<DocumentDetailScreen> createState() =>
      _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends ConsumerState<DocumentDetailScreen> {
  bool _isLocked = true;
  bool _lockCheckComplete = false;
  bool _authenticated = false;
  final _biometricService = BiometricService();

  @override
  void initState() {
    super.initState();
    _loadLockState();
    refreshServerCapabilitiesOnceOnError(ref);
  }

  Future<void> _loadLockState() async {
    final locked = await ref
        .read(documentLockServiceProvider)
        .isLocked(widget.documentId);
    if (mounted) {
      setState(() {
        _isLocked = locked;
        _lockCheckComplete = true;
      });
    }
  }

  Future<void> _authenticate() async {
    final success = await _biometricService.authenticate(
      reason: context.l10n.detailAuthReason,
    );
    if (mounted && success) {
      setState(() => _authenticated = true);
    }
  }

  int get documentId => widget.documentId;

  void _openPreview() {
    final query = widget.searchQuery;
    context.push(
      Uri(
        path: '/documents/$documentId/preview',
        queryParameters: query == null ? null : {'query': query},
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final docAsync = ref.watch(documentDetailProvider(documentId));
    final tagsAsync = ref.watch(tagsProvider);
    final correspondentsAsync = ref.watch(correspondentsProvider);
    final docTypesAsync = ref.watch(documentTypesProvider);
    final storagePathsAsync = ref.watch(storagePathsProvider);

    // Show loading indicator until the async lock check completes
    if (!_lockCheckComplete) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // Show biometric gate when document is locked and not yet authenticated
    if (_isLocked && !_authenticated) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 64),
              const SizedBox(height: 16),
              Text(context.l10n.detailLockedMessage),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _authenticate,
                icon: const Icon(Icons.fingerprint),
                label: Text(context.l10n.detailAuthenticate),
              ),
            ],
          ),
        ),
      );
    }

    return docAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 48,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(context.l10n.detailLoadError),
              const SizedBox(height: 8),
              FilledButton.tonal(
                onPressed: () =>
                    ref.invalidate(documentDetailProvider(documentId)),
                child: Text(context.l10n.commonRetry),
              ),
            ],
          ),
        ),
      ),
      data: (doc) {
        final tags = tagsAsync.valueOrNull ?? {};
        final correspondents = correspondentsAsync.valueOrNull ?? {};
        final docTypes = docTypesAsync.valueOrNull ?? {};
        final storagePaths = storagePathsAsync.valueOrNull ?? {};
        final correspondent = doc.correspondent != null
            ? correspondents[doc.correspondent]
            : null;
        final docType = doc.documentType != null
            ? docTypes[doc.documentType]
            : null;
        final storagePath = doc.storagePath != null
            ? storagePaths[doc.storagePath]
            : null;
        final docTags = doc.tags
            .map((id) => tags[id])
            .whereType<Tag>()
            .toList();

        // One primary action (Share — the single most common thing to do
        // with a document once you've found it) plus one overflow entry
        // point for everything else, grouped by intent in a bottom sheet
        // rather than a flat dropdown. Preview already has its own large,
        // obvious tap target (the thumbnail below), so it doesn't need a
        // second app-bar affordance.
        final hasChat = ref.watch(chatAvailableProvider);
        return Scaffold(
          appBar: AppBar(
            title: Text(
              doc.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.share_outlined),
                tooltip: context.l10n.commonShare,
                onPressed: () =>
                    _handleAction(context, ref, 'share', doc.title),
              ),
              IconButton(
                icon: const Icon(Icons.more_vert),
                tooltip: context.l10n.bulkMore,
                onPressed: () => _showActionsSheet(context, ref, doc, hasChat),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Thumbnail header
                Semantics(
                  label: context.l10n.detailPreview,
                  button: true,
                  child: GestureDetector(
                    onTap: _openPreview,
                    child: Container(
                      height: 200,
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: CachedNetworkImage(
                        imageUrl: cacheBustedThumbnailUrl(
                          ref
                              .watch(paperlessApiProvider)
                              .thumbnailUrl(documentId),
                          doc.modified,
                        ),
                        httpHeaders: {
                          'Authorization': ref
                              .watch(paperlessApiProvider)
                              .authToken,
                        },
                        cacheManager: ThumbnailCacheManager.instance,
                        fit: BoxFit.contain,
                        placeholder: (_, __) => Center(
                          child: Icon(
                            Icons.description_outlined,
                            size: 48,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        errorWidget: (_, __, ___) => Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            size: 48,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Title (editable)
                _EditableTile(
                  label: context.l10n.detailTitle,
                  value: doc.title,
                  onSave: (v) async {
                    try {
                      await ref
                          .read(documentDetailProvider(documentId).notifier)
                          .updateField({'title': v});
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.l10n.detailTitleError(
                                friendlyApiMessage(
                                  e,
                                  fallback: context.l10n.commonUnexpectedError,
                                ),
                              ),
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),

                const Divider(height: 32),

                // Metadata summary — correspondent, type, date and tags in one
                // card; edited together via the shared MetadataSheet.
                _MetadataSummaryCard(
                  correspondentName: correspondent?.name,
                  documentTypeName: docType?.name,
                  created: doc.created,
                  tags: docTags,
                  onEdit: () => _openMetadataSheet(doc),
                ),
                const SizedBox(height: 12),

                // Storage Path
                MetadataDropdown<StoragePath>(
                  label: context.l10n.metadataStorage,
                  value: storagePath,
                  items: storagePaths.values.toList(),
                  displayName: (sp) => sp.name,
                  onChanged: (sp) async {
                    try {
                      await ref
                          .read(documentDetailProvider(documentId).notifier)
                          .updateField({'storage_path': sp?.id});
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.l10n.commonFailedUpdate(
                                friendlyApiMessage(
                                  e,
                                  fallback: context.l10n.commonUnexpectedError,
                                ),
                              ),
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
                const SizedBox(height: 12),

                // Scan date shortcut — shown below the metadata summary
                if (doc.added != null) ...[
                  const SizedBox(height: 2),
                  Padding(
                    padding: const EdgeInsets.only(left: 40),
                    child: Row(
                      children: [
                        Icon(
                          Icons.upload_file_outlined,
                          size: 14,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            context.l10n.detailScanned(
                              DateFormat.yMMMd(
                                context.l10n.localeName,
                              ).format(doc.added!),
                            ),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ),
                        if (doc.added!.toIso8601String().split('T').first !=
                            (doc.created?.toIso8601String().split('T').first ??
                                ''))
                          Flexible(
                            child: TextButton(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                textStyle: Theme.of(context).textTheme.labelSmall,
                              ),
                              onPressed: () async {
                                final scanDate = doc.added!
                                    .toIso8601String()
                                    .split('T')
                                    .first;
                                try {
                                  await ref
                                      .read(
                                        documentDetailProvider(
                                          documentId,
                                        ).notifier,
                                      )
                                      .updateField({'created': scanDate});
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          context.l10n.detailDateError(
                                            friendlyApiMessage(
                                              e,
                                              fallback: context
                                                  .l10n
                                                  .commonUnexpectedError,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                }
                              },
                              child: Text(context.l10n.detailUseCreated),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],

                // ASN (editable)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.tag),
                  title: Text(
                    context.l10n.detailAsn,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  subtitle: Text(
                    doc.archiveSerialNumber?.toString() ??
                        context.l10n.detailNotSet,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  onTap: () async {
                    final controller = TextEditingController(
                      text: doc.archiveSerialNumber?.toString() ?? '',
                    );
                    try {
                      final result = await showDialog<String>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(context.l10n.detailEditAsn),
                          content: TextField(
                            controller: controller,
                            autofocus: true,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              hintText: context.l10n.detailAsnHint,
                              helperText: context.l10n.detailAsnClear,
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text(context.l10n.commonCancel),
                            ),
                            FilledButton(
                              onPressed: () =>
                                  Navigator.pop(ctx, controller.text),
                              child: Text(context.l10n.commonSave),
                            ),
                          ],
                        ),
                      );
                      if (result != null && context.mounted) {
                        final asn = result.isEmpty ? null : int.tryParse(result);
                        if (result.isNotEmpty && asn == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(context.l10n.detailInvalidNumber),
                            ),
                          );
                          return;
                        }
                        try {
                          await ref
                              .read(documentDetailProvider(documentId).notifier)
                              .updateField({'archive_serial_number': asn});
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  context.l10n.detailAsnError(
                                    friendlyApiMessage(
                                      e,
                                      fallback:
                                          context.l10n.commonUnexpectedError,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }
                        }
                      }
                    } catch (_) {
                      // Dialog cancelled — no action needed
                    }
                  },
                ),

                // Custom fields
                const Divider(height: 32),
                _CustomFieldsSection(
                  documentId: documentId,
                  fieldInstances: doc.customFields,
                ),

                const Divider(height: 32),

                // Notes
                _NotesSection(documentId: documentId),

                // AI edit trail
                AiEditTrailSection(documentId: documentId),

                const Divider(height: 32),

                // Share links
                _ShareLinksSection(
                  key: ObjectKey(ref.watch(paperlessApiProvider)),
                  documentId: documentId,
                  hasArchiveVersion: doc.archivedFileName != null,
                ),

                if (doc.content != null && doc.content!.isNotEmpty) ...[
                  const Divider(height: 32),
                  DocumentContentSection(content: doc.content!),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _openMetadataSheet(Document doc) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => MetadataSheet(
        correspondentId: doc.correspondent,
        documentTypeId: doc.documentType,
        // Not shown here; carried through so the PATCH diff leaves it alone.
        storagePathId: doc.storagePath,
        tagIds: doc.tags,
        created: doc.created,
        onSave: (result) => _saveMetadata(doc, result),
      ),
    );
  }

  /// Persist only the fields the sheet actually changed, in one PATCH.
  /// [doc] is the document the sheet was opened with (see
  /// buildMetadataPatch).
  Future<void> _saveMetadata(
    Document doc,
    MetadataSheetResult result, {
    String? title,
    AiSuggestionsPrefill? aiPrefill,
  }) {
    AiSaveContext? ai;
    if (aiPrefill != null) {
      final tags = ref.read(tagsProvider).valueOrNull ?? {};
      final correspondents = ref.read(correspondentsProvider).valueOrNull ?? {};
      final docTypes = ref.read(documentTypesProvider).valueOrNull ?? {};
      ai = AiSaveContext(
        source: 'native_ai',
        prefill: aiPrefill,
        names: AiEditNames(
          tags: {for (final e in tags.entries) e.key: e.value.name},
          correspondents: {
            for (final e in correspondents.entries) e.key: e.value.name,
          },
          documentTypes: {
            for (final e in docTypes.entries) e.key: e.value.name,
          },
        ),
      );
    }
    return saveMetadata(
      doc: doc,
      result: result,
      title: title,
      ai: ai,
      patchDocument: (patch) => ref
          .read(documentDetailProvider(documentId).notifier)
          .updateField(patch),
      recordEdits: (edits, source) => ref
          .read(aiEditTrailProvider(documentId).notifier)
          .recordEdits(edits, source),
      onError: (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context.l10n.detailMetadataError(
                  friendlyApiMessage(
                    e,
                    fallback: context.l10n.commonUnexpectedError,
                  ),
                ),
              ),
            ),
          );
        }
      },
    );
  }

  /// Every action that isn't the app bar's primary Share, grouped by intent.
  /// Returns via [_handleAction] for the shared cases, and pushes directly
  /// for the two navigation-only actions (preview, chat).
  Future<void> _showActionsSheet(
    BuildContext context,
    WidgetRef ref,
    Document doc,
    bool hasChat,
  ) async {
    final title = doc.title;
    Widget sectionLabel(BuildContext ctx, String label) => Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.lg,
        Spacing.md,
        Spacing.lg,
        Spacing.xs,
      ),
      child: Text(label, style: Theme.of(ctx).textTheme.titleSmall),
    );

    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            sectionLabel(ctx, context.l10n.detailView),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: Text(context.l10n.detailPreviewPdf),
              onTap: () => Navigator.pop(ctx, 'preview'),
            ),
            if (hasChat)
              ListTile(
                leading: const Icon(Icons.smart_toy_outlined),
                title: Text(context.l10n.detailChat),
                onTap: () => Navigator.pop(ctx, 'chat'),
              ),
            ListTile(
              leading: const Icon(Icons.find_in_page_outlined),
              title: Text(context.l10n.detailSimilar),
              onTap: () => Navigator.pop(ctx, 'more_like'),
            ),
            const Divider(height: 1),
            sectionLabel(ctx, context.l10n.inboxEdit),
            SuggestWithAiTile(
              document: doc,
              onTap: () => Navigator.pop(ctx, 'ai_suggest'),
            ),
            ListTile(
              leading: const Icon(Icons.rotate_right_outlined),
              title: Text(context.l10n.bulkRotate),
              onTap: () => Navigator.pop(ctx, 'rotate'),
            ),
            ListTile(
              leading: const Icon(Icons.call_split),
              title: Text(context.l10n.detailSplitDocument),
              onTap: () => Navigator.pop(ctx, 'split'),
            ),
            ListTile(
              leading: const Icon(Icons.draw_outlined),
              title: Text(context.l10n.detailAnnotate),
              onTap: () => Navigator.pop(ctx, 'annotate'),
            ),
            const Divider(height: 1),
            sectionLabel(ctx, context.l10n.detailExport),
            ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: Text(context.l10n.commonSaveToFolder),
              onTap: () => Navigator.pop(ctx, 'download'),
            ),
            ListTile(
              leading: const Icon(Icons.compress),
              title: Text(context.l10n.detailCompressShare),
              onTap: () => Navigator.pop(ctx, 'compress_share'),
            ),
            ListTile(
              leading: const Icon(Icons.folder_zip_outlined),
              title: Text(context.l10n.detailCompressSave),
              onTap: () => Navigator.pop(ctx, 'compress_save'),
            ),
            ListTile(
              leading: const Icon(Icons.password_outlined),
              title: Text(context.l10n.detailProtectShare),
              onTap: () => Navigator.pop(ctx, 'protect_share'),
            ),
            const Divider(height: 1),
            sectionLabel(ctx, context.l10n.detailManage),
            ListTile(
              leading: Icon(_isLocked ? Icons.lock_open : Icons.lock_outline),
              title: Text(
                _isLocked
                    ? context.l10n.detailRemoveLock
                    : context.l10n.detailLock,
              ),
              onTap: () =>
                  Navigator.pop(ctx, _isLocked ? 'unlock_doc' : 'lock_doc'),
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: Theme.of(ctx).colorScheme.error,
              ),
              title: Text(
                context.l10n.commonDelete,
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
            const SizedBox(height: Spacing.sm),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case 'preview':
        _openPreview();
      case 'chat':
        context.push(
          '/documents/$documentId/chat?title=${Uri.encodeComponent(title)}',
        );
      case 'ai_suggest':
        await showAiSuggestions(
          context,
          doc,
          // base: the document as re-read after the AI answered.
          onSave: (base, result, newTitle, prefill) =>
              _saveMetadata(base, result, title: newTitle, aiPrefill: prefill),
        );
      default:
        await _handleAction(context, ref, action, title);
    }
  }

  Future<void> _showRotateChooser(BuildContext context, WidgetRef ref) async {
    final degrees = await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.rotate_right),
              title: Text(context.l10n.detailRotateRight),
              onTap: () => Navigator.pop(ctx, 90),
            ),
            ListTile(
              leading: const Icon(Icons.rotate_90_degrees_cw),
              title: Text(context.l10n.detailRotateHalf),
              onTap: () => Navigator.pop(ctx, 180),
            ),
            ListTile(
              leading: const Icon(Icons.rotate_left),
              title: Text(context.l10n.detailRotateLeft),
              onTap: () => Navigator.pop(ctx, 270),
            ),
          ],
        ),
      ),
    );
    if (degrees == null || !context.mounted) return;
    await _rotate(context, ref, degrees);
  }

  Future<void> _rotate(BuildContext context, WidgetRef ref, int degrees) async {
    try {
      await ref
          .read(paperlessApiProvider)
          .bulkEdit(
            documents: [documentId],
            method: 'rotate',
            parameters: {'degrees': degrees},
          );
      // Re-fetch the document; its bumped `modified` cache-busts the preview
      // thumbnail URL (see the imageUrl below) so the rotated image reloads.
      ref.invalidate(documentDetailProvider(documentId));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.detailRotated(degrees))),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.bulkRotateFailed(
                friendlyApiMessage(
                  e,
                  fallback: context.l10n.commonUnexpectedError,
                ),
              ),
            ),
          ),
        );
      }
    }
  }

  /// Shares a password-protected copy of the document. Only the encrypted
  /// file ever reaches the share sheet: any failure ends before it opens.
  Future<void> _protectAndShare(
    BuildContext context,
    WidgetRef ref,
    String title,
  ) async {
    final password = await showProtectPdfDialog(context);
    if (password == null || !context.mounted) return;

    // Kept past this screen, so the progress message never outlives the work.
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(context.l10n.detailProtecting),
        duration: const Duration(days: 1),
      ),
    );
    String? message;
    String? downloaded;
    String? protectedPath;
    try {
      final path = await ref.read(
        documentDownloadProvider(documentId, title).future,
      );
      downloaded = path;
      // An original Paperless never archived isn't a PDF (#43).
      ensurePdfFile(path, action: 'protected');
      protectedPath = await protectPdf(inputPath: path, password: password);
      // The unprotected copy goes first, not after the share sheet closes.
      deleteTempExport(path);
      messenger.hideCurrentSnackBar();
      // Don't open a share sheet over whatever the user moved on to, or for a
      // document that was locked in the meantime.
      if (!context.mounted || (_isLocked && !_authenticated)) return;
      await Share.shareXFiles([
        XFile(protectedPath, mimeType: 'application/pdf'),
      ]);
    } on NotPdfDocumentException {
      if (context.mounted) message = context.l10n.detailProtectNotPdf;
    } on Exception catch (e) {
      if (context.mounted) {
        message = context.l10n.detailProtectError(
          friendlyApiMessage(e, fallback: context.l10n.commonUnexpectedError),
        );
      }
    } finally {
      messenger.hideCurrentSnackBar();
      deleteTempExport(downloaded);
      deleteTempExport(protectedPath);
    }
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _handleAction(
    BuildContext context,
    WidgetRef ref,
    String action,
    String title,
  ) async {
    switch (action) {
      case 'lock_doc':
        await ref.read(documentLockServiceProvider).lock(documentId);
        ref.invalidate(lockedDocumentIdsProvider);
        if (mounted) setState(() => _isLocked = true);
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(context.l10n.detailLocked)));
        }
      case 'unlock_doc':
        final authed = await _biometricService.authenticate(
          reason: context.l10n.detailUnlockReason,
        );
        if (!authed) return;
        await ref.read(documentLockServiceProvider).unlock(documentId);
        ref.invalidate(lockedDocumentIdsProvider);
        if (mounted) setState(() => _isLocked = false);
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(context.l10n.detailUnlocked)));
        }
      case 'download':
        String? downloaded;
        try {
          await saveToFolderWithFallback(
            context: context,
            ref: ref,
            produceFiles: () async {
              // The picker can outlive this screen; a disposed ref throws
              // an Error, not an Exception.
              if (!context.mounted) return const <ExportFile>[];
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.l10n.detailDownloading)),
              );
              final path = await ref.read(
                documentDownloadProvider(documentId, title).future,
              );
              downloaded = path;
              if (context.mounted) {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              }
              return [
                (
                  path: path,
                  name: exportFileNameFor(
                    title,
                    fallback: 'document_$documentId',
                    downloadedPath: path,
                  ),
                ),
              ];
            },
          );
        } on Exception catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  context.l10n.detailDownloadError(
                    friendlyApiMessage(
                      e,
                      fallback: context.l10n.commonUnexpectedError,
                    ),
                  ),
                ),
              ),
            );
          }
        } finally {
          deleteTempExport(downloaded);
        }
      case 'share':
        String? downloaded;
        try {
          final path = await ref.read(
            documentDownloadProvider(documentId, title).future,
          );
          downloaded = path;
          await Share.shareXFiles([XFile(path)]);
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  context.l10n.libraryShareFailed(
                    friendlyApiMessage(
                      e,
                      fallback: context.l10n.commonUnexpectedError,
                    ),
                  ),
                ),
              ),
            );
          }
        } finally {
          deleteTempExport(downloaded);
        }
      case 'more_like':
        context.push('/search/similar/$documentId');
      case 'rotate':
        await _showRotateChooser(context, ref);
      case 'split':
        final controller = TextEditingController();
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(context.l10n.detailSplitDocument),
            content: TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: context.l10n.detailPageRanges,
                hintText: context.l10n.detailPageRangesHint,
              ),
              autofocus: true,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(context.l10n.commonCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(context.l10n.detailSplit),
              ),
            ],
          ),
        );
        if (confirmed == true) {
          final input = controller.text.trim();
          if (input.isEmpty) break;
          try {
            await ref
                .read(paperlessApiProvider)
                .bulkEdit(
                  documents: [documentId],
                  method: 'split',
                  parameters: {'pages': input},
                );
            // refresh() keeps the user's filter; invalidate would reset it.
            if (ref.exists(documentsNotifierProvider)) {
              unawaited(ref.read(documentsNotifierProvider.notifier).refresh());
            }
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(context.l10n.detailSplitDone)),
              );
            }
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    context.l10n.detailSplitError(
                      friendlyApiMessage(
                        e,
                        fallback: context.l10n.commonUnexpectedError,
                      ),
                    ),
                  ),
                ),
              );
            }
          }
        }
      case 'annotate':
        Directory? directory;
        try {
          final dir = directory = await createExportDirectory();
          final file = await ref
              .read(paperlessApiProvider)
              .downloadDocumentTyped(
                documentId,
                (extension) => '${dir.path}/annotate_$documentId.$extension',
              );
          // An original Paperless never archived isn't a PDF (#43).
          ensurePdfFile(file.path, action: 'annotated');
          if (context.mounted) {
            context.push(
              '/annotate',
              extra: {'pdfPath': file.path, 'title': title},
            );
            // The screen deletes the file when it closes.
            directory = null;
          }
        } on NotPdfDocumentException catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(e.message)));
          }
        } on Exception catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  context.l10n.detailOpenError(
                    friendlyApiMessage(
                      e,
                      fallback: context.l10n.commonUnexpectedError,
                    ),
                  ),
                ),
              ),
            );
          }
        } finally {
          if (directory != null) deleteExportDirectory(directory);
        }
      case 'compress_share':
      case 'compress_save':
        final selectedQuality = await showDialog<CompressionQuality>(
          context: context,
          builder: (ctx) => SimpleDialog(
            title: Text(context.l10n.detailQuality),
            children: CompressionQuality.values
                .map(
                  (q) => SimpleDialogOption(
                    onPressed: () => Navigator.pop(ctx, q),
                    child: Text(switch (q) {
                      CompressionQuality.low => ctx.l10n.detailQualityLow,
                      CompressionQuality.medium => ctx.l10n.detailQualityMedium,
                      CompressionQuality.high => ctx.l10n.detailQualityHigh,
                    }),
                  ),
                )
                .toList(),
          ),
        );
        if (selectedQuality == null) break;
        if (!context.mounted) break;
        String? outputPath;
        Future<String> compress() async {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(context.l10n.detailCompressing)),
            );
          }
          final tempPath = await ref.read(
            documentDownloadProvider(documentId, title).future,
          );
          final String compressed;
          try {
            // An original Paperless never archived isn't a PDF (#43).
            ensurePdfFile(tempPath, action: 'compressed');
            compressed = outputPath = await compressPdf(
              inputPath: tempPath,
              quality: selectedQuality,
            );
          } finally {
            deleteTempExport(tempPath);
          }
          if (context.mounted) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          }
          return compressed;
        }

        try {
          if (action == 'compress_save') {
            await saveToFolderWithFallback(
              context: context,
              ref: ref,
              produceFiles: () async {
                // The picker can outlive this screen; a disposed ref throws
                // an Error, not an Exception.
                if (!context.mounted) return const <ExportFile>[];
                return [
                  (
                    path: await compress(),
                    name: exportFileName(
                      title,
                      fallback: 'document_$documentId',
                      suffix: '_compressed.pdf',
                    ),
                  ),
                ];
              },
            );
          } else {
            await Share.shareXFiles([XFile(await compress())]);
          }
        } on NotPdfDocumentException catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(e.message)));
          }
        } on Exception catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  context.l10n.detailCompressError(
                    friendlyApiMessage(
                      e,
                      fallback: context.l10n.commonUnexpectedError,
                    ),
                  ),
                ),
              ),
            );
          }
        } finally {
          deleteTempExport(outputPath);
        }
      case 'protect_share':
        await _protectAndShare(context, ref, title);
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(context.l10n.bulkTrashTitle),
            content: Text(context.l10n.detailTrashMessage),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(context.l10n.commonCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: destructiveButtonStyle(context),
                child: Text(context.l10n.bulkTrash),
              ),
            ],
          ),
        );
        if (confirmed == true) {
          try {
            final api = ref.read(paperlessApiProvider);
            await api.trashDocuments([documentId]);
            // refresh() keeps the user's filter; invalidate would reset it.
            if (ref.exists(documentsNotifierProvider)) {
              unawaited(ref.read(documentsNotifierProvider.notifier).refresh());
            }
            ref.invalidate(inboxNotifierProvider);
            if (context.mounted) context.pop();
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    context.l10n.commonFailedDelete(
                      friendlyApiMessage(
                        e,
                        fallback: context.l10n.commonUnexpectedError,
                      ),
                    ),
                  ),
                ),
              );
            }
          }
        }
      default:
        assert(false, 'Unhandled document detail action: $action');
    }
  }
}

class _EditableTile extends StatelessWidget {
  final String label;
  final String value;
  final ValueChanged<String> onSave;

  const _EditableTile({
    required this.label,
    required this.value,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.edit_outlined),
      title: Text(label, style: Theme.of(context).textTheme.labelSmall),
      subtitle: Text(value, style: Theme.of(context).textTheme.titleMedium),
      onTap: () async {
        final controller = TextEditingController(text: value);
        try {
          final result = await showDialog<String>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(context.l10n.detailEditField(label)),
              content: TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(hintText: label),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(context.l10n.commonCancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, controller.text),
                  child: Text(context.l10n.commonSave),
                ),
              ],
            ),
          );
          if (result != null && result != value) {
            onSave(result);
          }
        } catch (_) {
          // Dialog cancelled
        }
      },
    );
  }
}

/// Read-only summary of the core metadata (correspondent, type, date, tags)
/// with a single Edit action that opens the shared [MetadataSheet].
class _MetadataSummaryCard extends StatelessWidget {
  const _MetadataSummaryCard({
    required this.correspondentName,
    required this.documentTypeName,
    required this.created,
    required this.tags,
    required this.onEdit,
  });

  final String? correspondentName;
  final String? documentTypeName;
  final DateTime? created;
  final List<Tag> tags;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);

    Widget row(IconData icon, String label, String? value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
      child: Row(
        children: [
          Icon(icon, size: 18, color: tokens.inkSoft),
          const SizedBox(width: Spacing.md),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: tokens.inkSoft),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value ?? context.l10n.metadataNone,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: value == null ? tokens.inkSoft : tokens.ink,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Spacing.lg,
          Spacing.md,
          Spacing.lg,
          Spacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            row(
              Icons.person_outline,
              context.l10n.commonCorrespondent,
              correspondentName,
            ),
            row(
              Icons.category_outlined,
              context.l10n.customFieldsType,
              documentTypeName,
            ),
            row(
              Icons.calendar_today_outlined,
              context.l10n.detailCreated,
              created != null
                  ? DateFormat.yMMMd(context.l10n.localeName).format(created!)
                  : null,
            ),
            if (tags.isNotEmpty) ...[
              const SizedBox(height: Spacing.sm),
              Wrap(
                spacing: Spacing.sm - 2,
                runSpacing: Spacing.sm - 2,
                children: [for (final tag in tags) TagChip(tag: tag)],
              ),
            ],
            const SizedBox(height: Spacing.md),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(context.l10n.detailEditDetails),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomFieldsSection extends ConsumerWidget {
  final int documentId;
  final List<CustomFieldInstance> fieldInstances;

  const _CustomFieldsSection({
    required this.documentId,
    required this.fieldInstances,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fieldsAsync = ref.watch(customFieldsProvider);
    final fieldDefs = fieldsAsync.valueOrNull ?? {};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  context.l10n.settingsCustomFields,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add, size: 20),
              tooltip: context.l10n.detailAddField,
              onPressed: fieldsAsync.isLoading
                  ? null
                  : () => _showAddFieldPicker(context, ref, fieldDefs),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (fieldInstances.isEmpty && fieldDefs.isEmpty)
          Text(
            context.l10n.detailNoFields,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        else if (fieldInstances.isEmpty)
          Text(
            context.l10n.detailNoValues,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        else
          ...fieldInstances.map((instance) {
            final fieldDef = fieldDefs[instance.field];
            final fieldName =
                fieldDef?.name ?? context.l10n.detailField(instance.field);
            final dataType = fieldDef?.dataType ?? 'string';

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _CustomFieldTile(
                documentId: documentId,
                fieldName: fieldName,
                dataType: dataType,
                fieldId: instance.field,
                value: instance.value,
                extraData: fieldDef?.extraData,
                onSave: (newValue) async {
                  final updatedFields = fieldInstances.map((fi) {
                    if (fi.field == instance.field) {
                      return {'field': fi.field, 'value': newValue};
                    }
                    return {'field': fi.field, 'value': fi.value};
                  }).toList();
                  try {
                    await ref
                        .read(documentDetailProvider(documentId).notifier)
                        .updateField({'custom_fields': updatedFields});
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            context.l10n.detailUpdateFieldError(
                              friendlyApiMessage(
                                e,
                                fallback: context.l10n.commonUnexpectedError,
                              ),
                            ),
                          ),
                        ),
                      );
                    }
                  }
                },
              ),
            );
          }),
      ],
    );
  }

  void _showAddFieldPicker(
    BuildContext context,
    WidgetRef ref,
    Map<int, CustomField> fieldDefs,
  ) {
    // Only show fields that aren't already assigned
    final assignedIds = fieldInstances.map((fi) => fi.field).toSet();
    final available =
        fieldDefs.values.where((f) => !assignedIds.contains(f.id)).toList()
          ..sort((a, b) => a.name.compareTo(b.name));

    if (available.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.detailAllFields)));
      return;
    }

    showModalBottomSheet<CustomField>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.6,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  context.l10n.detailAddField,
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: available
                      .map(
                        (f) => ListTile(
                          title: Text(f.name),
                          subtitle: Text(
                            dataTypeLabel(ctx.l10n, f.dataType),
                            style: Theme.of(ctx).textTheme.bodySmall,
                          ),
                          onTap: () => Navigator.pop(ctx, f),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    ).then((selectedField) async {
      if (selectedField == null || !context.mounted) return;
      // If the user dismisses the edit dialog without saving, nothing is persisted.
      // This is intentional — the field picker can be re-opened via '+'.
      await _editCustomFieldValue(
        context: context,
        fieldName: selectedField.name,
        dataType: selectedField.dataType,
        currentValue: null,
        extraData: selectedField.extraData,
        onSave: (newValue) async {
          final updatedFields = [
            ...fieldInstances.map(
              (fi) => {'field': fi.field, 'value': fi.value},
            ),
            {'field': selectedField.id, 'value': newValue},
          ];
          try {
            await ref
                .read(documentDetailProvider(documentId).notifier)
                .updateField({'custom_fields': updatedFields});
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    context.l10n.detailAddFieldError(
                      friendlyApiMessage(
                        e,
                        fallback: context.l10n.commonUnexpectedError,
                      ),
                    ),
                  ),
                ),
              );
            }
          }
        },
      );
    });
  }
}

/// Returns a display string for a custom field value.
/// Package-visible so tests can call it directly.
String displayCustomFieldValue(
  dynamic val,
  String type, {
  Map<String, dynamic>? extraData,
  AppLocalizations? strings,
}) {
  strings ??= lookupAppLocalizations(const Locale('en'));
  if (val == null) return strings.detailNotSet;
  if (type == 'boolean') {
    return val == true ? strings.workflowYes : strings.detailNo;
  }
  if (type == 'date' && val is String && val.isNotEmpty) {
    try {
      return DateFormat.yMMMd(strings.localeName).format(DateTime.parse(val));
    } catch (_) {
      return val;
    }
  }
  if (type == 'monetary') return '\$${val.toString()}';
  if (type == 'select') {
    final options = extraData?['select_options'] as List<dynamic>? ?? [];
    return _displaySelectValue(val, options);
  }
  return val.toString();
}

String _displaySelectValue(dynamic val, List<dynamic> options) {
  for (final opt in options) {
    if (opt is Map) {
      if (opt['id'] == val || opt['id'].toString() == val.toString()) {
        return opt['label']?.toString() ?? opt['id']?.toString() ?? '';
      }
    } else if (opt.toString() == val.toString()) {
      return opt.toString();
    }
  }
  return val.toString();
}

/// Core editing logic for a single custom field. Used by both _CustomFieldTile
/// (via its onTap) and _showAddFieldPicker (for newly added fields).
Future<void> _editCustomFieldValue({
  required BuildContext context,
  required String fieldName,
  required String dataType,
  required dynamic currentValue,
  required Map<String, dynamic>? extraData,
  required ValueChanged<dynamic> onSave,
}) async {
  switch (dataType) {
    case 'boolean':
      onSave(currentValue != true);
    case 'date':
      final current =
          currentValue is String && currentValue.toString().isNotEmpty
          ? DateTime.tryParse(currentValue.toString())
          : null;
      final picked = await showDatePicker(
        context: context,
        initialDate: current ?? DateTime.now(),
        firstDate: DateTime(1900),
        lastDate: DateTime.now().add(const Duration(days: 3650)),
      );
      if (picked != null) {
        onSave(picked.toIso8601String().split('T').first);
      }
    case 'integer':
      await _editCustomFieldText(
        context,
        fieldName,
        currentValue,
        TextInputType.number,
        onSave,
        dataType,
      );
    case 'float' || 'monetary':
      await _editCustomFieldText(
        context,
        fieldName,
        currentValue,
        const TextInputType.numberWithOptions(decimal: true),
        onSave,
        dataType,
      );
    case 'url':
      await _editCustomFieldText(
        context,
        fieldName,
        currentValue,
        TextInputType.url,
        onSave,
        dataType,
      );
    case 'select':
      await _editCustomFieldSelect(
        context,
        fieldName,
        currentValue,
        extraData,
        onSave,
      );
    default:
      await _editCustomFieldText(
        context,
        fieldName,
        currentValue,
        TextInputType.text,
        onSave,
        dataType,
      );
  }
}

Future<void> _editCustomFieldText(
  BuildContext context,
  String fieldName,
  dynamic currentValue,
  TextInputType keyboardType,
  ValueChanged<dynamic> onSave,
  String dataType,
) async {
  final controller = TextEditingController(
    text: currentValue?.toString() ?? '',
  );
  try {
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.detailEditField(fieldName)),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: keyboardType,
          decoration: InputDecoration(hintText: fieldName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(context.l10n.commonSave),
          ),
        ],
      ),
    );
    if (result != null) {
      if (dataType == 'integer') {
        onSave(int.tryParse(result));
      } else if (dataType == 'float' || dataType == 'monetary') {
        onSave(double.tryParse(result));
      } else {
        onSave(result.isEmpty ? null : result);
      }
    }
  } catch (_) {
    // Dialog cancelled
  }
}

Future<void> _editCustomFieldSelect(
  BuildContext context,
  String fieldName,
  dynamic currentValue,
  Map<String, dynamic>? extraData,
  ValueChanged<dynamic> onSave,
) async {
  const selectNone = '__none__';
  final options = extraData?['select_options'] as List<dynamic>? ?? [];
  if (options.isEmpty) {
    await _editCustomFieldText(
      context,
      fieldName,
      currentValue,
      TextInputType.text,
      onSave,
      'string',
    );
    return;
  }
  final result = await showModalBottomSheet<dynamic>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                fieldName,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  ListTile(
                    title: Text(context.l10n.metadataNone),
                    trailing: currentValue == null
                        ? const Icon(Icons.check)
                        : null,
                    onTap: () => Navigator.pop(ctx, selectNone),
                  ),
                  ...options.map((opt) {
                    final id = opt is Map ? opt['id'] : opt;
                    final label = opt is Map
                        ? (opt['label']?.toString() ??
                              opt['id']?.toString() ??
                              '')
                        : opt.toString();
                    final isSelected =
                        id == currentValue ||
                        id.toString() == currentValue.toString();
                    return ListTile(
                      title: Text(label),
                      trailing: isSelected ? const Icon(Icons.check) : null,
                      onTap: () => Navigator.pop(ctx, id),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
  if (result == null) return;
  onSave(result == selectNone ? null : result);
}

class _CustomFieldTile extends StatelessWidget {
  final int documentId;
  final String fieldName;
  final String dataType;
  final int fieldId;
  final dynamic value;
  final Map<String, dynamic>? extraData;
  final ValueChanged<dynamic> onSave;

  const _CustomFieldTile({
    required this.documentId,
    required this.fieldName,
    required this.dataType,
    required this.fieldId,
    required this.value,
    this.extraData,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(_iconForType(dataType)),
      title: Text(fieldName, style: Theme.of(context).textTheme.labelSmall),
      subtitle: Text(
        displayCustomFieldValue(
          value,
          dataType,
          extraData: extraData,
          strings: context.l10n,
        ),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      onTap: () => _editField(context),
    );
  }

  IconData _iconForType(String type) {
    return switch (type) {
      'string' => Icons.text_fields,
      'url' => Icons.link,
      'date' => Icons.calendar_today,
      'boolean' => Icons.toggle_on_outlined,
      'integer' || 'float' => Icons.numbers,
      'monetary' => Icons.attach_money,
      'documentlink' => Icons.description,
      _ => Icons.extension,
    };
  }

  Future<void> _editField(BuildContext context) => _editCustomFieldValue(
    context: context,
    fieldName: fieldName,
    dataType: dataType,
    currentValue: value,
    extraData: extraData,
    onSave: onSave,
  );
}

class _NotesSection extends ConsumerWidget {
  final int documentId;
  const _NotesSection({required this.documentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notesAsync = ref.watch(documentNotesProvider(documentId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Semantics(
              header: true,
              child: Text(
                context.l10n.detailNotes,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.add, size: 20),
              tooltip: context.l10n.detailAddNote,
              onPressed: () => _addNote(context, ref),
            ),
          ],
        ),
        const SizedBox(height: 8),
        notesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Text(
            context.l10n.detailNotesError(
              friendlyApiMessage(
                err,
                fallback: context.l10n.commonUnexpectedError,
              ),
            ),
          ),
          data: (notes) {
            if (notes.isEmpty) {
              return Text(
                context.l10n.detailNoNotes,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              );
            }
            return Column(
              children: notes
                  .map(
                    (note) => Card(
                      child: ListTile(
                        title: Text(note.note),
                        subtitle: Text(
                          DateFormat.yMMMd(
                            context.l10n.localeName,
                          ).add_Hm().format(note.created),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18),
                          tooltip: context.l10n.commonDelete,
                          onPressed: () async {
                            try {
                              await ref
                                  .read(
                                    documentNotesProvider(documentId).notifier,
                                  )
                                  .deleteNote(note.id);
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      context.l10n.detailDeleteNoteError(
                                        friendlyApiMessage(
                                          e,
                                          fallback: context
                                              .l10n
                                              .commonUnexpectedError,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                        ),
                      ),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  void _addNote(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.detailAddNote),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 4,
          decoration: InputDecoration(hintText: context.l10n.detailNoteHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              Navigator.pop(ctx, text.isNotEmpty ? text : null);
            },
            child: Text(context.l10n.detailAdd),
          ),
        ],
      ),
    ).then((noteText) {
      if (noteText != null && context.mounted) {
        ref
            .read(documentNotesProvider(documentId).notifier)
            .addNote(noteText)
            .catchError((e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      context.l10n.detailAddNoteError(
                        friendlyApiMessage(
                          e,
                          fallback: context.l10n.commonUnexpectedError,
                        ),
                      ),
                    ),
                  ),
                );
              }
            });
      }
    });
  }
}

class _ShareLinksSection extends ConsumerStatefulWidget {
  final int documentId;
  final bool hasArchiveVersion;
  const _ShareLinksSection({
    super.key,
    required this.documentId,
    required this.hasArchiveVersion,
  });

  @override
  ConsumerState<_ShareLinksSection> createState() => _ShareLinksSectionState();
}

class _ShareLinksSectionState extends ConsumerState<_ShareLinksSection> {
  List<Map<String, dynamic>>? _links;
  bool _complete = true;
  bool _loadFailed = false;
  bool _loading = true;
  int _latestLoad = 0;

  @override
  void initState() {
    super.initState();
    _loadLinks();
  }

  Future<void> _loadLinks() async {
    // Loads can overlap and answer out of order: only the newest one counts.
    final load = ++_latestLoad;
    try {
      final api = ref.read(paperlessApiProvider);
      final result = await api.getShareLinks(widget.documentId);
      if (mounted && load == _latestLoad) {
        setState(() {
          _links = result.links;
          _complete = result.complete;
          _loadFailed = false;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to load share links: $e');
      if (mounted && load == _latestLoad) {
        setState(() {
          _links = null;
          _loadFailed = true;
          _loading = false;
        });
      }
    }
  }

  void _retryLoad() {
    setState(() {
      _loadFailed = false;
      _loading = true;
    });
    _loadLinks();
  }

  Future<void> _createLink() async {
    final choice = await showShareLinkDialog(
      context,
      hasArchiveVersion: widget.hasArchiveVersion,
    );
    if (choice == null || !mounted) return;
    try {
      final api = ref.read(paperlessApiProvider);
      await api.createShareLink(
        documentId: widget.documentId,
        fileVersion: choice.fileVersion,
        expiration: choice.expiry.expirationFrom(
          ref.read(shareLinkClockProvider)(),
        ),
      );
      await _loadLinks();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.detailLinkCreated)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.detailCreateLinkError(
                friendlyApiMessage(
                  e,
                  fallback: context.l10n.commonUnexpectedError,
                ),
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _deleteLink(int linkId) async {
    try {
      final api = ref.read(paperlessApiProvider);
      await api.deleteShareLink(linkId);
      await _loadLinks();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.detailLinkDeleted)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.detailDeleteLinkError(
                friendlyApiMessage(
                  e,
                  fallback: context.l10n.commonUnexpectedError,
                ),
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profiles = ref.watch(serverProfilesNotifierProvider);
    if (profiles.loadFailed) {
      return Text(context.l10n.detailShareSettingsError);
    }
    if (!profiles.loaded) return const SizedBox.shrink();
    final api = ref.watch(paperlessApiProvider);
    final now = ref.watch(shareLinkClockProvider)();
    final toLocal = ref.watch(shareLinkLocalTimeProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  context.l10n.detailLinks,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add_link, size: 20),
              tooltip: context.l10n.detailAddLink,
              onPressed: _createLink,
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else if (_loadFailed) ...[
          Text(
            context.l10n.detailLinksLoadError,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: _retryLoad,
            child: Text(context.l10n.commonRetry),
          ),
        ]
        else if (!_complete)
          Text(
            context.l10n.detailLinksIncomplete,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        else if (_links == null || _links!.isEmpty)
          Text(
            context.l10n.detailNoLinks,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        if (!_loading && !_loadFailed)
          ...(_links!.map((link) {
            final slug = link['slug'] as String? ?? '';
            final String linkUrl;
            try {
              linkUrl = buildShareLink(
                loginUrl: api.baseUrl,
                publicUrl: profiles.publicShareUrl,
                slug: slug,
              );
            } on FormatException {
              return Text(context.l10n.detailCheckUrl);
            }
            final expiry = describeShareLinkExpiry(
              context.l10n,
              link['expiration'] as String?,
              now,
              toLocal: toLocal,
            );
            final linkId = link['id'] as int;

            return Card(
              child: ListTile(
                leading: const Icon(Icons.link, size: 20),
                title: Text(
                  linkUrl,
                  style: const TextStyle(fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  expiry.label,
                  style: TextStyle(
                    fontSize: 11,
                    color: expiry.expired
                        ? Theme.of(context).colorScheme.error
                        : null,
                  ),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  tooltip: context.l10n.detailDeleteLink,
                  onPressed: () => _deleteLink(linkId),
                ),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: linkUrl));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.l10n.detailCopied)),
                  );
                },
              ),
            );
          })),
      ],
    );
  }
}

class AiEditTrailSection extends ConsumerWidget {
  final int documentId;
  const AiEditTrailSection({super.key, required this.documentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trailAsync = ref.watch(aiEditTrailProvider(documentId));
    return trailAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (e, __) {
        debugPrint('AiEditTrailSection error: $e');
        return const SizedBox.shrink();
      },
      data: (edits) {
        if (edits.isEmpty) return const SizedBox.shrink();
        final bySource = <String, List<AiEditEntry>>{};
        for (final e in edits) {
          bySource.putIfAbsent(e.source, () => []).add(e);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final group in bySource.entries) ...[
              const Divider(height: 32),
              Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 16,
                    color: Theme.of(context).colorScheme.tertiary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        _aiTrailHeading(context, group.key),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...group.value.map(
                (edit) => _AiEditRow(documentId: documentId, edit: edit),
              ),
            ],
          ],
        );
      },
    );
  }
}

String _aiTrailHeading(BuildContext context, String source) => switch (source) {
  'native_ai' => context.l10n.detailAiSuggested,
  'ocr_suggestion' => context.l10n.detailAiUpload,
  _ => context.l10n.detailAiEdits,
};

class _AiEditRow extends ConsumerWidget {
  final int documentId;
  final AiEditEntry edit;
  const _AiEditRow({required this.documentId, required this.edit});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        Icons.auto_awesome,
        size: 16,
        color: Theme.of(context).colorScheme.tertiary,
      ),
      title: Text(
        _fieldLabel(context, edit.fieldName),
        style: Theme.of(context).textTheme.labelMedium,
      ),
      subtitle: edit.newValue != null
          ? Text(edit.newValue!, maxLines: 1, overflow: TextOverflow.ellipsis)
          : Text(
              context.l10n.detailCleared,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline, size: 18),
        tooltip: context.l10n.detailRemoveHistory,
        onPressed: () {
          ref
              .read(aiEditTrailProvider(documentId).notifier)
              .deleteEdit(edit.id)
              .catchError((Object e) {
                debugPrint('Failed to delete AI edit: $e');
              });
        },
      ),
    );
  }

  String _fieldLabel(BuildContext context, String fieldName) {
    return switch (fieldName) {
      'title' => context.l10n.detailTitle,
      'correspondent' => context.l10n.commonCorrespondent,
      'document_type' => context.l10n.commonDocumentType,
      'storage_path' => context.l10n.metadataStorage,
      'tags' => context.l10n.commonTags,
      'created' => context.l10n.filterCreated,
      _ =>
        fieldName
            .split('_')
            .map(
              (w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}',
            )
            .join(' '),
    };
  }
}
