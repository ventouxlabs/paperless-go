import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../core/api/api_providers.dart';
import '../../core/models/saved_view.dart';
import '../../core/api/api_error_mapper.dart';
import 'documents_notifier.dart';
import 'saved_view_helpers.dart';

Future<void> showSaveViewDialog({
  required BuildContext context,
  required WidgetRef ref,
  required DocumentsFilter currentFilter,
}) async {
  final nameController = TextEditingController();
  try {
    bool showOnDashboard = false;
    bool showInSidebar = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(context.l10n.viewSave),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: context.l10n.viewName,
                  hintText: context.l10n.viewHint,
                ),
                textCapitalization:
                    TextCapitalization.sentences,
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.l10n.viewSidebar),
                value: showInSidebar,
                onChanged: (v) =>
                    setDialogState(() => showInSidebar = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.l10n.viewDashboard),
                value: showOnDashboard,
                onChanged: (v) =>
                    setDialogState(() => showOnDashboard = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () {
                if (nameController.text.trim().isEmpty) return;
                Navigator.pop(ctx, true);
              },
              child: Text(context.l10n.commonSave),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final name = nameController.text.trim();
    final rules = documentsFilterToFilterRules(currentFilter);
    final (sortField, sortReverse) =
        parseOrdering(currentFilter.ordering);

    try {
      await ref.read(paperlessApiProvider).createSavedView(
            name: name,
            filterRules: rules,
            sortField: sortField,
            sortReverse: sortReverse,
            showOnDashboard: showOnDashboard,
            showInSidebar: showInSidebar,
          );
      ref.invalidate(savedViewsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.viewSaved(name))),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(context.l10n.viewSaveFailed(friendlyApiMessage(e)))),
        );
      }
    }
  } finally {
    nameController.dispose();
  }
}

Future<void> showChipManagementSheet({
  required BuildContext context,
  required SavedView view,
  required Future<void> Function() onDelete,
  required Future<void> Function() onRename,
}) async {
  final action = await showModalBottomSheet<String>(
    context: context,
    builder: (sheetCtx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(context.l10n.viewRename),
            onTap: () => Navigator.pop(sheetCtx, 'rename'),
          ),
          ListTile(
            leading: Icon(Icons.delete_outline,
                color:
                    Theme.of(sheetCtx).colorScheme.error),
            title: Text(context.l10n.commonDelete,
                style: TextStyle(
                    color: Theme.of(sheetCtx)
                        .colorScheme
                        .error)),
            onTap: () => Navigator.pop(sheetCtx, 'delete'),
          ),
        ],
      ),
    ),
  );

  if (!context.mounted) return;

  if (action == 'delete') {
    await onDelete();
  } else if (action == 'rename') {
    await onRename();
  }
}

Future<void> confirmDeleteSavedView({
  required BuildContext context,
  required WidgetRef ref,
  required SavedView view,
  required VoidCallback? onDeactivated,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(context.l10n.viewDelete),
      content: Text(
          context.l10n.viewDeleteConfirm(view.name)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor:
                Theme.of(ctx).colorScheme.error,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(context.l10n.commonDelete),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return;

  try {
    await ref
        .read(paperlessApiProvider)
        .deleteSavedView(view.id);
    onDeactivated?.call();
    ref.invalidate(savedViewsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(context.l10n.viewDeleted(view.name))),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.commonFailedDelete(friendlyApiMessage(e)))),
      );
    }
  }
}

Future<void> showRenameSavedViewDialog({
  required BuildContext context,
  required WidgetRef ref,
  required SavedView view,
}) async {
  final nameController =
      TextEditingController(text: view.name);

  try {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.viewRenameTitle),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration:
              InputDecoration(labelText: context.l10n.viewNewName),
          textCapitalization:
              TextCapitalization.sentences,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () {
              if (nameController.text.trim().isEmpty) {
                return;
              }
              Navigator.pop(ctx, true);
            },
            child: Text(context.l10n.viewRename),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final newName = nameController.text.trim();
    try {
      await ref
          .read(paperlessApiProvider)
          .updateSavedView(view.id, name: newName);
      ref.invalidate(savedViewsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(context.l10n.viewRenamed(newName))),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(context.l10n.viewRenameFailed(friendlyApiMessage(e)))),
        );
      }
    }
  } finally {
    nameController.dispose();
  }
}
