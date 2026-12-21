import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../core/api/api_providers.dart';
import '../../core/design_tokens.dart';
import '../../core/models/storage_path.dart';
import '../../core/models/tag.dart';
import '../../core/api/api_error_mapper.dart';
import '../../shared/widgets/metadata_sheet.dart';

/// Floating action bar shown during multi-select mode.
class BulkActionBar extends ConsumerWidget {
  final Set<int> selectedIds;
  final VoidCallback onClearSelection;
  final VoidCallback onRefresh;
  final VoidCallback onShare;
  final VoidCallback onSave;

  /// Runs the per-document lock check before a merge. A merge copies every
  /// selected document's content into a new document whose id is not
  /// locked, so a locked document must not be merged without the same
  /// biometric check as opening it. Returns false when the merge must not go
  /// ahead (the callee tells the user why).
  final Future<bool> Function(List<int> documentIds) clearForMerge;

  const BulkActionBar({
    super.key,
    required this.selectedIds,
    required this.onClearSelection,
    required this.onRefresh,
    required this.onShare,
    required this.onSave,
    required this.clearForMerge,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = AppTokens.of(context);

    return Material(
      elevation: 0,
      color: tokens.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
        side: BorderSide(color: tokens.line),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Spacing.sm,
          vertical: Spacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: context.l10n.bulkClear,
              onPressed: onClearSelection,
            ),
            Text(
              '${selectedIds.length}',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: tokens.ink),
            ),
            const SizedBox(width: Spacing.xs),
            _ActionButton(
              icon: Icons.edit_outlined,
              tooltip: context.l10n.bulkEdit,
              onPressed: () => _showEditSheet(context, ref),
            ),
            _ActionButton(
              icon: Icons.share_outlined,
              tooltip: context.l10n.commonShare,
              onPressed: onShare,
            ),
            _ActionButton(
              icon: Icons.folder_outlined,
              tooltip: context.l10n.commonSaveToFolder,
              onPressed: onSave,
            ),
            _ActionButton(
              icon: Icons.delete_outline,
              tooltip: context.l10n.commonDelete,
              onPressed: () => _showBulkDeleteDialog(context, ref),
              color: colorScheme.error,
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: tokens.inkSoft),
              tooltip: context.l10n.bulkMore,
              onSelected: (action) {
                switch (action) {
                  case 'remove_tags':
                    _showBulkTagRemoveDialog(context, ref);
                  case 'storage_path':
                    _showBulkStoragePathDialog(context, ref);
                  case 'merge':
                    _showBulkMergeDialog(context, ref);
                  case 'rotate':
                    _showBulkRotateDialog(context, ref);
                  case 'redo_ocr':
                    _showBulkOcrDialog(context, ref);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'remove_tags',
                  child: ListTile(
                    leading: const Icon(Icons.label_off_outlined),
                    title: Text(context.l10n.bulkRemoveTags),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'storage_path',
                  child: ListTile(
                    leading: const Icon(Icons.folder_outlined),
                    title: Text(context.l10n.bulkSetStorage),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                if (selectedIds.length >= 2)
                  PopupMenuItem(
                    value: 'merge',
                    child: ListTile(
                      leading: const Icon(Icons.merge),
                      title: Text(context.l10n.bulkMerge),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                PopupMenuItem(
                  value: 'rotate',
                  child: ListTile(
                    leading: const Icon(Icons.rotate_right),
                    title: Text(context.l10n.bulkRotate),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'redo_ocr',
                  child: ListTile(
                    leading: const Icon(Icons.document_scanner_outlined),
                    title: Text(context.l10n.bulkOcr),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Opens the shared [MetadataSheet] for bulk-editing tags, correspondent,
  /// and document type across the selection. Starts blank (not diffed against
  /// any single document) — only fields the user actually touches are sent,
  /// each as its own `bulkEdit` call. There's no bulk-edit method for
  /// `created`, so the sheet's date field is a no-op here.
  Future<void> _showEditSheet(BuildContext context, WidgetRef ref) async {
    final count = selectedIds.length;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => MetadataSheet(
        topSlot: Text(
          context.l10n.bulkEditing(count),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        onSave: (result) => _applyBulkEdit(context, ref, result),
      ),
    );
  }

  Future<void> _applyBulkEdit(
    BuildContext context,
    WidgetRef ref,
    MetadataSheetResult result,
  ) async {
    if (result.correspondentId == null &&
        result.documentTypeId == null &&
        result.tagIds.isEmpty) {
      return;
    }

    final api = ref.read(paperlessApiProvider);
    final docIds = selectedIds.toList();
    final l10n = context.l10n;
    final failures = <String>[];

    if (result.correspondentId != null) {
      try {
        await api.bulkEdit(
          documents: docIds,
          method: 'set_correspondent',
          parameters: {'correspondent': result.correspondentId},
        );
      } catch (e) {
        failures.add(l10n.bulkCorrespondentError(friendlyApiMessage(e)));
      }
    }
    if (result.documentTypeId != null) {
      try {
        await api.bulkEdit(
          documents: docIds,
          method: 'set_document_type',
          parameters: {'document_type': result.documentTypeId},
        );
      } catch (e) {
        failures.add(l10n.bulkTypeError(friendlyApiMessage(e)));
      }
    }
    if (result.tagIds.isNotEmpty) {
      try {
        await api.bulkEdit(
          documents: docIds,
          method: 'modify_tags',
          parameters: {'add_tags': result.tagIds, 'remove_tags': <int>[]},
        );
      } catch (e) {
        failures.add(l10n.bulkTagError(friendlyApiMessage(e)));
      }
    }

    if (!context.mounted) return;
    onClearSelection();
    onRefresh();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          failures.isEmpty
              ? context.l10n.bulkUpdated(docIds.length)
              : context.l10n.commonFailedUpdate(failures.join(', ')),
        ),
      ),
    );
  }

  Future<void> _showBulkTagRemoveDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final tagsMap = ref.read(tagsProvider).valueOrNull ?? {};
    final allTags = tagsMap.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    final selected = await showDialog<Set<int>>(
      context: context,
      builder: (ctx) => _BulkTagPicker(
        tags: allTags,
        title: context.l10n.bulkTagsTitle,
      ),
    );

    if (selected != null && selected.isNotEmpty && context.mounted) {
      final count = selectedIds.length;
      try {
        final api = ref.read(paperlessApiProvider);
        await api.bulkEdit(
          documents: selectedIds.toList(),
          method: 'modify_tags',
          parameters: {'add_tags': <int>[], 'remove_tags': selected.toList()},
        );
        if (!context.mounted) return;
        onClearSelection();
        onRefresh();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.bulkTagsRemoved(count))),
        );
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.l10n.bulkTagsFailed(friendlyApiMessage(e))),
            ),
          );
        }
      }
    }
  }

  Future<void> _showBulkStoragePathDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final pathsMap = ref.read(storagePathsProvider).valueOrNull ?? {};
    final allPaths = pathsMap.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    final selected = await showDialog<int?>(
      context: context,
      builder: (ctx) => _BulkSinglePicker<StoragePath>(
        title: context.l10n.bulkStorageTitle,
        items: allPaths,
        displayName: (sp) => sp.name,
        getId: (sp) => sp.id,
      ),
    );

    if (selected != null && context.mounted) {
      final count = selectedIds.length;
      try {
        final api = ref.read(paperlessApiProvider);
        await api.bulkEdit(
          documents: selectedIds.toList(),
          method: 'set_storage_path',
          parameters: {'storage_path': selected},
        );
        if (!context.mounted) return;
        onClearSelection();
        onRefresh();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.bulkStorageSet(count))),
        );
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context.l10n.bulkStorageFailed(friendlyApiMessage(e)),
              ),
            ),
          );
        }
      }
    }
  }

  Future<void> _showBulkMergeDialog(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.bulkMergeTitle),
        content: Text(
          context.l10n.bulkMergeQuestion(selectedIds.length),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.bulkMerge),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final docIds = selectedIds.toList();
      if (!await clearForMerge(docIds)) return;
      if (!context.mounted) return;
      try {
        final api = ref.read(paperlessApiProvider);
        await api.bulkEdit(
          documents: docIds,
          method: 'merge',
          parameters: {'metadata_document_id': docIds.first},
        );
        if (!context.mounted) return;
        onClearSelection();
        onRefresh();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.bulkMerged(docIds.length))),
        );
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.l10n.bulkMergeFailed(friendlyApiMessage(e))),
            ),
          );
        }
      }
    }
  }

  Future<void> _showBulkRotateDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final degrees = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(context.l10n.bulkRotateTitle),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 90),
            child: Text(context.l10n.bulkRotate90),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 180),
            child: Text(context.l10n.bulkRotate180),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 270),
            child: Text(context.l10n.bulkRotate270),
          ),
        ],
      ),
    );

    if (degrees != null && context.mounted) {
      final count = selectedIds.length;
      try {
        final api = ref.read(paperlessApiProvider);
        await api.bulkEdit(
          documents: selectedIds.toList(),
          method: 'rotate',
          parameters: {'degrees': degrees},
        );
        if (!context.mounted) return;
        onClearSelection();
        onRefresh();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.bulkRotated(count))));
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.l10n.bulkRotateFailed(friendlyApiMessage(e))),
            ),
          );
        }
      }
    }
  }

  Future<void> _showBulkOcrDialog(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.bulkOcrTitle),
        content: Text(
          context.l10n.bulkOcrConfirm(selectedIds.length),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.bulkOcr),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final count = selectedIds.length;
      try {
        final api = ref.read(paperlessApiProvider);
        await api.reprocessDocuments(selectedIds.toList());
        if (!context.mounted) return;
        onClearSelection();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.bulkOcrStarted(count))),
        );
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.l10n.bulkOcrFailed(friendlyApiMessage(e))),
            ),
          );
        }
      }
    }
  }

  Future<void> _showBulkDeleteDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.bulkTrashTitle),
        content: Text(context.l10n.bulkTrashConfirm(selectedIds.length)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: Text(context.l10n.bulkTrash),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final count = selectedIds.length;
      try {
        final api = ref.read(paperlessApiProvider);
        await api.trashDocuments(selectedIds.toList());
        if (!context.mounted) return;
        onClearSelection();
        onRefresh();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.bulkTrashed(count))),
        );
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.l10n.commonFailedDelete(friendlyApiMessage(e))),
            ),
          );
        }
      }
    }
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? color;

  const _ActionButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, color: color),
      tooltip: tooltip,
      onPressed: onPressed,
    );
  }
}

class _BulkTagPicker extends StatefulWidget {
  final List<Tag> tags;
  final String title;

  const _BulkTagPicker({
    required this.tags,
    required this.title,
  });

  @override
  State<_BulkTagPicker> createState() => _BulkTagPickerState();
}

class _BulkTagPickerState extends State<_BulkTagPicker> {
  final _selected = <int>{};
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.tags
        .where((t) => t.name.toLowerCase().contains(_filter.toLowerCase()))
        .toList();

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: double.maxFinite,
        height: 400,
        child: Column(
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: context.l10n.commonSearchTags,
                prefixIcon: const Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _filter = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (_, i) {
                  final tag = filtered[i];
                  final isSelected = _selected.contains(tag.id);
                  return CheckboxListTile(
                    value: isSelected,
                    title: Text(tag.name),
                    dense: true,
                    onChanged: (v) {
                      setState(() {
                        if (v == true) {
                          _selected.add(tag.id);
                        } else {
                          _selected.remove(tag.id);
                        }
                      });
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _selected.isEmpty
              ? null
              : () => Navigator.pop(context, _selected),
          child: Text(context.l10n.bulkRemove(_selected.length)),
        ),
      ],
    );
  }
}

class _BulkSinglePicker<T> extends StatefulWidget {
  final String title;
  final List<T> items;
  final String Function(T) displayName;
  final int Function(T) getId;

  const _BulkSinglePicker({
    required this.title,
    required this.items,
    required this.displayName,
    required this.getId,
  });

  @override
  State<_BulkSinglePicker<T>> createState() => _BulkSinglePickerState<T>();
}

class _BulkSinglePickerState<T> extends State<_BulkSinglePicker<T>> {
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.items
        .where(
          (item) => widget
              .displayName(item)
              .toLowerCase()
              .contains(_filter.toLowerCase()),
        )
        .toList();

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: double.maxFinite,
        height: 400,
        child: Column(
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: context.l10n.bulkSearch,
                prefixIcon: const Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _filter = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (_, i) {
                  final item = filtered[i];
                  return ListTile(
                    title: Text(widget.displayName(item)),
                    dense: true,
                    onTap: () => Navigator.pop(context, widget.getId(item)),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.commonCancel),
        ),
      ],
    );
  }
}
