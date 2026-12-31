import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/api/api_providers.dart';
import '../../core/design_tokens.dart';
import '../../core/models/document_template.dart';
import '../../core/services/template_service.dart';
import '../../shared/widgets/metadata_sheet.dart';
import '../../shared/widgets/stamp_chip.dart';
import '../../shared/widgets/tag_chip.dart';
import 'providers/metadata_suggestion_provider.dart';
import 'processing/metadata_matcher.dart';
import 'template_check.dart';
import 'upload_notifier.dart';
import '../documents/ai_edit_trail_notifier.dart';
import '../../core/api/api_error_mapper.dart';
import '../../l10n/l10n.dart';

/// Metadata entry and upload screen.
///
/// At rest this is a confirm surface: a preview, an editable title, OCR
/// suggestions shown as tappable stamp chips, and one Upload action. The full
/// metadata editor lives behind a quiet "Edit details" sheet.
class UploadScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> params;
  const UploadScreen({super.key, required this.params});

  @override
  ConsumerState<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends ConsumerState<UploadScreen> {
  final _titleController = TextEditingController();
  int? _correspondent;
  int? _documentType;
  int? _storagePath;
  final List<int> _selectedTags = [];
  DateTime? _created;

  // Track which fields were auto-filled by OCR suggestions
  bool _suggestedCorrespondent = false;
  bool _suggestedDocType = false;
  bool _suggestedTags = false;
  bool _suggestedDate = false;
  bool _suggestionsApplied = false;
  MetadataSuggestions? _suggestions;
  bool _loadingTemplates = false;
  bool _checkingTemplate = false;

  final _upload = uploadNotifierProvider(Object());

  /// The last upload state the user was told about.
  UploadState? _told;
  // Maps field name → applied value for AI edit trail recording
  final Map<String, ({String? oldValue, String? newValue})> _appliedAiEdits =
      {};

  bool get _isScannedImages => widget.params.containsKey('imagePaths');
  List<String> get _imagePaths =>
      (widget.params['imagePaths'] as List<dynamic>?)?.cast<String>() ?? [];
  String get _filePath => widget.params['filePath'] as String? ?? '';
  String get _filename => widget.params['filename'] as String? ?? '';
  String? get _ocrImagePath => widget.params['ocrImagePath'] as String?;

  /// A local image path suitable for a preview thumbnail, if we have one.
  String? get _previewImagePath =>
      _ocrImagePath ??
      (_isScannedImages && _imagePaths.isNotEmpty ? _imagePaths.first : null);

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _applySuggestions(MetadataSuggestions suggestions) {
    if (_suggestionsApplied) return;
    _suggestionsApplied = true;

    setState(() {
      _suggestions = suggestions;
      if (suggestions.correspondentId != null && _correspondent == null) {
        _correspondent = suggestions.correspondentId;
        _suggestedCorrespondent = true;
        _appliedAiEdits['correspondent'] = (
          oldValue: null,
          newValue: suggestions.correspondentId.toString(),
        );
      }
      if (suggestions.documentTypeId != null && _documentType == null) {
        _documentType = suggestions.documentTypeId;
        _suggestedDocType = true;
        _appliedAiEdits['document_type'] = (
          oldValue: null,
          newValue: suggestions.documentTypeId.toString(),
        );
      }
      if (suggestions.tagIds.isNotEmpty && _selectedTags.isEmpty) {
        _selectedTags.addAll(suggestions.tagIds);
        _suggestedTags = true;
        _appliedAiEdits['tags'] = (
          oldValue: null,
          newValue: suggestions.tagIds.join(', '),
        );
      }
      if (suggestions.detectedDate != null && _created == null) {
        _created = suggestions.detectedDate;
        _suggestedDate = true;
        _appliedAiEdits['created'] = (
          oldValue: null,
          newValue: suggestions.detectedDate!
              .toIso8601String()
              .split('T')
              .first,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final uploadState = ref.watch(_upload);
    final tokens = AppTokens.of(context);

    // Listen for OCR metadata suggestions
    if (_ocrImagePath != null) {
      ref.listen(metadataSuggestionsProvider(_ocrImagePath!), (prev, next) {
        if (next.hasValue) {
          _applySuggestions(next.value!);
        }
      });
    }

    // Leaving also closes the screens above this one, so the end of an upload
    // waits until the user is back here.
    if ((ModalRoute.of(context)?.isCurrent ?? true) && _told != uploadState) {
      _told = uploadState;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _tellUser(uploadState),
      );
    }

    ref.listen(_upload, (prev, next) {
      // Record AI edits if suggestions were applied and we have a document ID
      if (next.status == UploadStatus.success &&
          _appliedAiEdits.isNotEmpty &&
          next.documentId != null) {
        ref
            .read(aiEditTrailProvider(next.documentId!).notifier)
            .recordEdits(_appliedAiEdits, 'ocr_suggestion')
            .catchError((Object e) {
              debugPrint('Failed to record AI edit trail: $e');
            });
      }
    });

    final isUploading =
        uploadState.status == UploadStatus.uploading ||
        uploadState.status == UploadStatus.processing;
    // Nothing may be edited or sent until an applied template is in the form.
    final isBusy = isUploading || _checkingTemplate;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isScannedImages
              ? context.l10n.scanUploadScanTitle
              : context.l10n.scanUploadFileTitle,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_outline),
            tooltip: context.l10n.scanUploadApplyTemplate,
            onPressed: isBusy ? null : () => _showTemplatePicker(context),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(Spacing.lg),
          children: [
            _buildPreview(tokens),
            const SizedBox(height: Spacing.lg),

            // Title
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: context.l10n.scanUploadTitle,
                hintText: context.l10n.scanUploadTitleHint,
              ),
            ),
            const SizedBox(height: Spacing.lg),

            // OCR suggestions + applied metadata as stamp chips.
            _buildMetadataChips(tokens),
            const SizedBox(height: Spacing.md),

            // Quiet entry to the full editor.
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: isBusy ? null : _openDetailsSheet,
                icon: const Icon(Icons.tune, size: 18),
                label: Text(context.l10n.scanUploadEdit),
              ),
            ),

            const SizedBox(height: Spacing.xl),

            // Single primary action.
            if (isUploading) ...[
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: Spacing.md),
              Text(
                uploadState.status == UploadStatus.uploading
                    ? context.l10n.scanUploadSending
                    : context.l10n.scanUploadProcessing,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: tokens.inkSoft),
              ),
            ] else ...[
              if (_checkingTemplate) ...[
                const LinearProgressIndicator(),
                const SizedBox(height: Spacing.sm),
              ],
              FilledButton.icon(
                onPressed: isBusy ? null : _submit,
                icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                label: Text(context.l10n.scanUpload),
              ),
              const SizedBox(height: Spacing.sm),
              TextButton.icon(
                onPressed: isBusy ? null : () => _saveAsTemplate(context),
                icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                label: Text(context.l10n.scanUploadSaveTemplate),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPreview(AppTokens tokens) {
    final preview = _previewImagePath;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          SizedBox(
            width: 72,
            height: 88,
            child: preview != null
                ? Image.file(File(preview), fit: BoxFit.cover)
                : ColoredBox(
                    color: tokens.paper,
                    child: Icon(
                      Icons.picture_as_pdf_outlined,
                      color: tokens.inkSoft,
                      size: 32,
                    ),
                  ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(Spacing.md),
              child: Text(
                _isScannedImages
                    ? context.l10n.scanPreviewCount(_imagePaths.length)
                    : _filename,
                style: Theme.of(context).textTheme.bodyMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Applied metadata as chips; OCR-suggested values wear the stamp motif and a
  /// delete affordance, rejected suggestions can be re-accepted with a tap.
  Widget _buildMetadataChips(AppTokens tokens) {
    final correspondents = ref.watch(correspondentsProvider).valueOrNull ?? {};
    final docTypes = ref.watch(documentTypesProvider).valueOrNull ?? {};
    final storagePaths = ref.watch(storagePathsProvider).valueOrNull ?? {};
    final tags = ref.watch(tagsProvider).valueOrNull ?? {};
    final s = _suggestions;

    final chips = <Widget>[];

    // Correspondent
    if (_correspondent != null && correspondents[_correspondent] != null) {
      chips.add(
        _appliedChip(
          label: correspondents[_correspondent]!.name,
          icon: Icons.person_outline,
          suggested: _suggestedCorrespondent,
          onRemove: () => setState(() {
            _correspondent = null;
            _suggestedCorrespondent = false;
            _appliedAiEdits.remove('correspondent');
          }),
        ),
      );
    } else if (s?.correspondentId != null &&
        correspondents[s!.correspondentId] != null) {
      chips.add(
        _reAcceptChip(
          context.l10n.scanAddValue(correspondents[s.correspondentId]!.name),
          () => setState(() {
            _correspondent = s.correspondentId;
            _suggestedCorrespondent = true;
            _appliedAiEdits['correspondent'] = (
              oldValue: null,
              newValue: s.correspondentId.toString(),
            );
          }),
        ),
      );
    }

    // Document type
    if (_documentType != null && docTypes[_documentType] != null) {
      chips.add(
        _appliedChip(
          label: docTypes[_documentType]!.name,
          icon: Icons.category_outlined,
          suggested: _suggestedDocType,
          onRemove: () => setState(() {
            _documentType = null;
            _suggestedDocType = false;
            _appliedAiEdits.remove('document_type');
          }),
        ),
      );
    } else if (s?.documentTypeId != null &&
        docTypes[s!.documentTypeId] != null) {
      chips.add(
        _reAcceptChip(
          context.l10n.scanAddValue(docTypes[s.documentTypeId]!.name),
          () => setState(() {
            _documentType = s.documentTypeId;
            _suggestedDocType = true;
            _appliedAiEdits['document_type'] = (
              oldValue: null,
              newValue: s.documentTypeId.toString(),
            );
          }),
        ),
      );
    }

    // Storage path. Shown even when its name is unknown: the sheet hides the
    // field if the list cannot load, so this is then the only way to remove it.
    if (_storagePath != null) {
      chips.add(
        _appliedChip(
          label:
              storagePaths[_storagePath]?.name ?? context.l10n.metadataStorage,
          icon: Icons.folder_outlined,
          suggested: false,
          onRemove: () => setState(() => _storagePath = null),
        ),
      );
    }

    // Date
    if (_created != null) {
      chips.add(
        _appliedChip(
          label: DateFormat.yMMMd(context.l10n.localeName).format(_created!),
          icon: Icons.calendar_today_outlined,
          suggested: _suggestedDate,
          onRemove: () => setState(() {
            _created = null;
            _suggestedDate = false;
            _appliedAiEdits.remove('created');
          }),
        ),
      );
    } else if (s?.detectedDate != null) {
      chips.add(
        _reAcceptChip(
          context.l10n.scanAddValue(
            DateFormat.yMMMd(context.l10n.localeName).format(s!.detectedDate!),
          ),
          () => setState(() {
            _created = s.detectedDate;
            _suggestedDate = true;
            _appliedAiEdits['created'] = (
              oldValue: null,
              newValue: s.detectedDate!.toIso8601String().split('T').first,
            );
          }),
        ),
      );
    }

    // Tags
    for (final id in _selectedTags) {
      final tag = tags[id];
      if (tag == null) continue;
      chips.add(
        _appliedChip(
          label: tag.name,
          icon: Icons.sell_outlined,
          suggested: _suggestedTags,
          tint: TagChip.parseColor(tag.colour),
          onRemove: () => setState(() {
            _selectedTags.remove(id);
            if (_selectedTags.isEmpty) _suggestedTags = false;
            _appliedAiEdits.remove('tags');
          }),
        ),
      );
    }

    if (chips.isEmpty) {
      return Text(
        context.l10n.scanUploadNoMetadata,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: tokens.inkSoft),
      );
    }

    return Wrap(spacing: Spacing.sm, runSpacing: Spacing.xs, children: chips);
  }

  Widget _appliedChip({
    required String label,
    required IconData icon,
    required bool suggested,
    required VoidCallback onRemove,
    Color? tint,
  }) {
    if (suggested) {
      return StampChip(
        label: label,
        icon: icon,
        tint: tint,
        rotated: false,
        onDeleted: onRemove,
      );
    }
    return InputChip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      onDeleted: onRemove,
    );
  }

  Widget _reAcceptChip(String label, VoidCallback onAdd) {
    return ActionChip(
      avatar: const Icon(Icons.add, size: 16),
      label: Text(label),
      onPressed: onAdd,
    );
  }

  void _openDetailsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => MetadataSheet(
        correspondentId: _correspondent,
        documentTypeId: _documentType,
        showStoragePath: true,
        storagePathId: _storagePath,
        tagIds: List.of(_selectedTags),
        created: _created,
        suggestedCorrespondent: _suggestedCorrespondent,
        suggestedDocumentType: _suggestedDocType,
        suggestedDate: _suggestedDate,
        suggestedTagIds: _suggestedTags ? _selectedTags.toSet() : const {},
        onSave: _applySheetResult,
      ),
    );
  }

  void _applySheetResult(MetadataSheetResult r) {
    setState(() {
      // A field the user changed in the sheet is a manual edit — drop the OCR
      // suggestion marker and its edit-trail entry for that field.
      if (r.correspondentId != _correspondent) {
        _suggestedCorrespondent = false;
        _appliedAiEdits.remove('correspondent');
      }
      if (r.documentTypeId != _documentType) {
        _suggestedDocType = false;
        _appliedAiEdits.remove('document_type');
      }
      if (r.created != _created) {
        _suggestedDate = false;
        _appliedAiEdits.remove('created');
      }
      if (!_sameTags(r.tagIds, _selectedTags)) {
        _suggestedTags = false;
        _appliedAiEdits.remove('tags');
      }
      _correspondent = r.correspondentId;
      _documentType = r.documentTypeId;
      if (r.storagePathEditable) _storagePath = r.storagePathId;
      _created = r.created;
      _selectedTags
        ..clear()
        ..addAll(r.tagIds);
    });
  }

  bool _sameTags(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    final sa = a.toSet();
    return b.every(sa.contains);
  }

  void _applyTemplate(DocumentTemplate template) {
    setState(() {
      if (template.correspondentId != null) {
        _correspondent = template.correspondentId;
        _suggestedCorrespondent = false;
        _appliedAiEdits.remove('correspondent');
      }
      if (template.documentTypeId != null) {
        _documentType = template.documentTypeId;
        _suggestedDocType = false;
        _appliedAiEdits.remove('document_type');
      }
      if (template.storagePathId != null) {
        _storagePath = template.storagePathId;
      }
      if (template.tagIds.isNotEmpty) {
        for (final id in template.tagIds) {
          if (!_selectedTags.contains(id)) {
            _selectedTags.add(id);
          }
        }
        _suggestedTags = false;
        _appliedAiEdits.remove('tags');
      }
    });
  }

  /// Applies [template] without anything deleted on the server, and says what
  /// was left out. The saved template is not changed.
  Future<void> _useTemplate(DocumentTemplate template) async {
    final route = ModalRoute.of(context);
    setState(() => _checkingTemplate = true);
    final checked = await checkTemplate(
      template,
      ref.read(paperlessApiProvider),
    );
    if (!mounted) return;
    _checkingTemplate = false;
    _applyTemplate(checked.template);
    if (!(route?.isActive ?? true)) return;

    final l10n = context.l10n;
    final leftOut = [
      if (checked.droppedCorrespondent) l10n.commonCorrespondent,
      if (checked.droppedDocumentType) l10n.commonDocumentType,
      if (checked.droppedStoragePath) l10n.metadataStorage,
      if (checked.droppedTags > 0) l10n.templateTags(checked.droppedTags),
    ];
    ScaffoldMessenger.of(context).showSnackBar(
      leftOut.isEmpty
          ? SnackBar(content: Text(l10n.scanTemplateApplied(template.name)))
          : SnackBar(
              content: Text(
                l10n.scanTemplateAppliedWithout(
                  template.name,
                  leftOut.join(', '),
                ),
              ),
              duration: const Duration(seconds: 8),
            ),
    );
  }

  Future<void> _showTemplatePicker(BuildContext context) async {
    if (_loadingTemplates) return;
    _loadingTemplates = true;
    // The screen stays mounted while Back animates it away, so also check that
    // its route is still there before showing anything.
    final route = ModalRoute.of(context);
    // Nothing else here watches the auto-disposed list, so hold it until the
    // load finishes.
    final load = ref.listenManual(templatesProvider.future, (_, __) {});
    final List<DocumentTemplate> templates;
    try {
      templates = await load.read();
    } on Exception catch (e) {
      if (context.mounted && (route?.isActive ?? true)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.workflowOrTemplateLoadError(
                friendlyApiMessage(
                  e,
                  fallback: context.l10n.commonUnexpectedError,
                ),
              ),
            ),
          ),
        );
      }
      return;
    } finally {
      load.close();
      _loadingTemplates = false;
    }
    if (!context.mounted || !(route?.isActive ?? true)) return;

    if (templates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.scanUploadNoTemplates)),
      );
      return;
    }

    final sorted = [...templates]..sort((a, b) => a.name.compareTo(b.name));

    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.lg,
                Spacing.lg,
                Spacing.lg,
                Spacing.sm,
              ),
              child: Text(
                context.l10n.scanUploadApplyHeading,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final t in sorted)
                    ListTile(
                      leading: const Icon(Icons.bookmark_outline),
                      title: Text(t.name),
                      onTap: () {
                        Navigator.pop(ctx);
                        _useTemplate(t);
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: Spacing.sm),
          ],
        ),
      ),
    );
  }

  void _saveAsTemplate(BuildContext context) {
    final nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.scanUploadSaveHeading),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: InputDecoration(
            labelText: context.l10n.scanUploadTemplateName,
            hintText: context.l10n.scanUploadTemplateExample,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              if (ctx.mounted) Navigator.pop(ctx);
              try {
                await ref
                    .read(templateServiceProvider)
                    .create(
                      name: name,
                      correspondentId: _correspondent,
                      documentTypeId: _documentType,
                      storagePathId: _storagePath,
                      tagIds: List<int>.from(_selectedTags),
                    );
                ref.invalidate(templatesProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(context.l10n.scanTemplateSaved(name)),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        context.l10n.scanTemplateError(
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
            child: Text(context.l10n.commonSave),
          ),
        ],
      ),
    );
  }

  void _tellUser(UploadState upload) {
    if (!mounted) return;
    final l10n = context.l10n;
    final router = GoRouter.of(context);
    final error = upload.errorMessage;
    final kept = upload.status == UploadStatus.queued && error != null;
    final text = switch (upload.status) {
      UploadStatus.success => l10n.scanUploadSuccess,
      UploadStatus.queued when !kept => l10n.scanUploadQueued,
      UploadStatus.queued || UploadStatus.failure => l10n.scanUploadFailure(
        error ?? l10n.scanUnknownError,
      ),
      _ => null,
    };
    if (text == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        action: kept
            ? SnackBarAction(
                label: l10n.queueReview,
                onPressed: () => router.push('/upload-queue'),
              )
            : null,
      ),
    );
    if (upload.status != UploadStatus.failure) router.go('/scan');
  }

  void _submit() {
    final route = ModalRoute.of(context);
    bool isShown() => mounted && (route?.isCurrent ?? true);
    final notifier = ref.read(_upload.notifier);
    final title = _titleController.text.trim().isEmpty
        ? null
        : _titleController.text.trim();

    if (_isScannedImages) {
      notifier.uploadScannedImages(
        imagePaths: _imagePaths,
        isShown: isShown,
        title: title,
        correspondent: _correspondent,
        documentType: _documentType,
        storagePath: _storagePath,
        tags: _selectedTags.isEmpty ? null : _selectedTags,
        created: _created,
      );
    } else {
      notifier.uploadFile(
        filePath: _filePath,
        filename: _filename,
        isShown: isShown,
        title: title,
        correspondent: _correspondent,
        documentType: _documentType,
        storagePath: _storagePath,
        tags: _selectedTags.isEmpty ? null : _selectedTags,
        created: _created,
      );
    }
  }
}
