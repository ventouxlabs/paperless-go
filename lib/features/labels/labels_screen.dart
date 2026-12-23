import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_providers.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/destructive_button_style.dart';
import '../../core/models/correspondent.dart';
import '../../core/models/document_type.dart';
import '../../core/models/storage_path.dart';
import '../../core/models/tag.dart';
import '../../core/api/api_error_mapper.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/tag_chip.dart';
import 'labels_notifier.dart';

class LabelsScreen extends ConsumerWidget {
  const LabelsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.labelsTitle),
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: l10n.commonTags),
              Tab(text: l10n.labelsCorrespondents),
              Tab(text: l10n.labelsTypes),
              Tab(text: l10n.labelsPaths),
            ],
          ),
        ),
        body: const SafeArea(
          top: false,
          child: TabBarView(
            children: [
              _TagsTab(),
              _CorrespondentsTab(),
              _DocumentTypesTab(),
              _StoragePathsTab(),
            ],
          ),
        ),
      ),
    );
  }
}

class _TagsTab extends ConsumerWidget {
  const _TagsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tagsAsync = ref.watch(tagsProvider);

    return tagsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 16),
            Text(
              l10n.commonLoadFailed(friendlyApiMessage(err,
                  fallback: l10n.commonUnexpectedError)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: () => ref.invalidate(tagsProvider),
              child: Text(l10n.commonRetry),
            ),
          ],
        ),
      ),
      data: (tags) {
        final sorted = tags.values.toList()
          ..sort((a, b) => a.name.compareTo(b.name));

        return Scaffold(
          body: sorted.isEmpty
              ? EmptyState(
                  icon: Icons.label_outline,
                  title: l10n.labelsNoTags,
                  description: l10n.labelsTagsHint,
                )
              : ListView.builder(
                  itemCount: sorted.length,
                  itemBuilder: (_, i) {
                    final tag = sorted[i];
                    return ListTile(
                      leading: CircleAvatar(
                        radius: 14,
                        backgroundColor: TagChip.parseColor(tag.colour) ??
                            Theme.of(context).colorScheme.secondaryContainer,
                      ),
                      title: Text(tag.name),
                      subtitle: Text(l10n.labelsCount(tag.documentCount)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: l10n.labelsEditTag,
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () => _editTag(context, ref, tag),
                          ),
                          IconButton(
                            tooltip: l10n.commonDelete,
                            icon: Icon(Icons.delete_outline, size: 20,
                                color: Theme.of(context).colorScheme.error),
                            onPressed: () => _deleteTag(context, ref, tag),
                          ),
                        ],
                      ),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton(
            tooltip: l10n.labelsCreateTag,
            onPressed: () => _createTag(context, ref),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }

  void _createTag(BuildContext context, WidgetRef ref) {
    _showTagDialog(context, ref, null);
  }

  void _editTag(BuildContext context, WidgetRef ref, Tag tag) {
    _showTagDialog(context, ref, tag);
  }

  void _showTagDialog(BuildContext context, WidgetRef ref, Tag? existing) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final colourController = TextEditingController(text: existing?.colour ?? '');

    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? l10n.labelsCreateTag : l10n.labelsEditTag),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: InputDecoration(labelText: l10n.commonName),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: colourController,
              decoration: InputDecoration(
                labelText: l10n.labelsColor,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              final data = <String, dynamic>{'name': name};
              final colour = colourController.text.trim();
              if (colour.isNotEmpty) data['color'] = colour;

              final notifier = ref.read(labelsNotifierProvider.notifier);
              final success = existing != null
                  ? await notifier.updateTag(existing.id, data)
                  : await notifier.createTag(data);
              if (ctx.mounted) Navigator.pop(ctx);
              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.labelsSaveFailed(
                    friendlyApiMessage(notifier.lastError,
                        fallback: l10n.commonUnexpectedError),
                  ))),
                );
              }
            },
            child: Text(existing == null ? l10n.commonCreate : l10n.commonSave),
          ),
        ],
      ),
    );
  }

  void _deleteTag(BuildContext context, WidgetRef ref, Tag tag) {
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.labelsDeleteTag),
        content: Text(l10n.labelsDeleteConfirm(tag.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () async {
              final notifier = ref.read(labelsNotifierProvider.notifier);
              Navigator.pop(ctx);
              final success = await notifier.deleteTag(tag.id);
              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.labelsDeleteFailed(
                    friendlyApiMessage(notifier.lastError,
                        fallback: l10n.commonUnexpectedError),
                  ))),
                );
              }
            },
            style: destructiveButtonStyle(context),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
  }
}

class _CorrespondentsTab extends ConsumerWidget {
  const _CorrespondentsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final corrsAsync = ref.watch(correspondentsProvider);

    return corrsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 16),
            Text(
              l10n.commonLoadFailed(friendlyApiMessage(err,
                  fallback: l10n.commonUnexpectedError)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: () => ref.invalidate(correspondentsProvider),
              child: Text(l10n.commonRetry),
            ),
          ],
        ),
      ),
      data: (correspondents) {
        final sorted = correspondents.values.toList()
          ..sort((a, b) => a.name.compareTo(b.name));

        return Scaffold(
          body: sorted.isEmpty
              ? EmptyState(
                  icon: Icons.person_outline,
                  title: l10n.labelsNoCorrespondents,
                  description: l10n.labelsCorrespondentsHint,
                )
              : ListView.builder(
                  itemCount: sorted.length,
                  itemBuilder: (_, i) {
                    final corr = sorted[i];
                    return ListTile(
                      leading: CircleAvatar(
                        child: Text(corr.name.isNotEmpty
                            ? corr.name[0].toUpperCase()
                            : '?'),
                      ),
                      title: Text(corr.name),
                      subtitle: Text(l10n.labelsCount(corr.documentCount)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: l10n.labelsEditCorrespondent,
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () =>
                                _editCorrespondent(context, ref, corr),
                          ),
                          IconButton(
                            tooltip: l10n.commonDelete,
                            icon: Icon(Icons.delete_outline, size: 20,
                                color: Theme.of(context).colorScheme.error),
                            onPressed: () =>
                                _deleteCorrespondent(context, ref, corr),
                          ),
                        ],
                      ),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton(
            tooltip: l10n.labelsCreateCorrespondent,
            onPressed: () => _createCorrespondent(context, ref),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }

  void _createCorrespondent(BuildContext context, WidgetRef ref) {
    _showCorrespondentDialog(context, ref, null);
  }

  void _editCorrespondent(
      BuildContext context, WidgetRef ref, Correspondent corr) {
    _showCorrespondentDialog(context, ref, corr);
  }

  void _showCorrespondentDialog(
      BuildContext context, WidgetRef ref, Correspondent? existing) {
    final nameController = TextEditingController(text: existing?.name ?? '');

    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title:
            Text(existing == null ? l10n.labelsCreateCorrespondent : l10n.labelsEditCorrespondent),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.commonName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              final notifier = ref.read(labelsNotifierProvider.notifier);
              final success = existing != null
                  ? await notifier.updateCorrespondent(existing.id, {'name': name})
                  : await notifier.createCorrespondent({'name': name});
              if (ctx.mounted) Navigator.pop(ctx);
              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.labelsSaveFailed(
                    friendlyApiMessage(notifier.lastError,
                        fallback: l10n.commonUnexpectedError),
                  ))),
                );
              }
            },
            child: Text(existing == null ? l10n.commonCreate : l10n.commonSave),
          ),
        ],
      ),
    );
  }

  void _deleteCorrespondent(
      BuildContext context, WidgetRef ref, Correspondent corr) {
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.labelsDeleteCorrespondent),
        content: Text(l10n.labelsDeleteConfirm(corr.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () async {
              final notifier = ref.read(labelsNotifierProvider.notifier);
              Navigator.pop(ctx);
              final success = await notifier.deleteCorrespondent(corr.id);
              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.labelsDeleteFailed(
                    friendlyApiMessage(notifier.lastError,
                        fallback: l10n.commonUnexpectedError),
                  ))),
                );
              }
            },
            style: destructiveButtonStyle(context),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
  }
}

class _DocumentTypesTab extends ConsumerWidget {
  const _DocumentTypesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final typesAsync = ref.watch(documentTypesProvider);

    return typesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 16),
            Text(
              l10n.commonLoadFailed(friendlyApiMessage(err,
                  fallback: l10n.commonUnexpectedError)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: () => ref.invalidate(documentTypesProvider),
              child: Text(l10n.commonRetry),
            ),
          ],
        ),
      ),
      data: (docTypes) {
        final sorted = docTypes.values.toList()
          ..sort((a, b) => a.name.compareTo(b.name));

        return Scaffold(
          body: sorted.isEmpty
              ? EmptyState(
                  icon: Icons.description_outlined,
                  title: l10n.labelsNoTypes,
                  description: l10n.labelsTypesHint,
                )
              : ListView.builder(
                  itemCount: sorted.length,
                  itemBuilder: (_, i) {
                    final dt = sorted[i];
                    return ListTile(
                      leading: const CircleAvatar(
                          child: Icon(Icons.description_outlined)),
                      title: Text(dt.name),
                      subtitle: Text(l10n.labelsCount(dt.documentCount)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: l10n.labelsEditType,
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () =>
                                _editDocType(context, ref, dt),
                          ),
                          IconButton(
                            tooltip: l10n.commonDelete,
                            icon: Icon(Icons.delete_outline, size: 20,
                                color: Theme.of(context).colorScheme.error),
                            onPressed: () =>
                                _deleteDocType(context, ref, dt),
                          ),
                        ],
                      ),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton(
            tooltip: l10n.labelsCreateType,
            onPressed: () => _createDocType(context, ref),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }

  void _createDocType(BuildContext context, WidgetRef ref) {
    _showDocTypeDialog(context, ref, null);
  }

  void _editDocType(BuildContext context, WidgetRef ref, DocumentType dt) {
    _showDocTypeDialog(context, ref, dt);
  }

  void _showDocTypeDialog(
      BuildContext context, WidgetRef ref, DocumentType? existing) {
    final nameController = TextEditingController(text: existing?.name ?? '');

    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title:
            Text(existing == null ? l10n.labelsCreateType : l10n.labelsEditType),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.commonName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              final notifier = ref.read(labelsNotifierProvider.notifier);
              final success = existing != null
                  ? await notifier.updateDocumentType(existing.id, {'name': name})
                  : await notifier.createDocumentType({'name': name});
              if (ctx.mounted) Navigator.pop(ctx);
              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.labelsSaveFailed(
                    friendlyApiMessage(notifier.lastError,
                        fallback: l10n.commonUnexpectedError),
                  ))),
                );
              }
            },
            child: Text(existing == null ? l10n.commonCreate : l10n.commonSave),
          ),
        ],
      ),
    );
  }

  void _deleteDocType(BuildContext context, WidgetRef ref, DocumentType dt) {
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.labelsDeleteType),
        content: Text(l10n.labelsDeleteConfirm(dt.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () async {
              final notifier = ref.read(labelsNotifierProvider.notifier);
              Navigator.pop(ctx);
              final success = await notifier.deleteDocumentType(dt.id);
              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.labelsDeleteFailed(
                    friendlyApiMessage(notifier.lastError,
                        fallback: l10n.commonUnexpectedError),
                  ))),
                );
              }
            },
            style: destructiveButtonStyle(context),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
  }
}

class _StoragePathsTab extends ConsumerWidget {
  const _StoragePathsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final pathsAsync = ref.watch(storagePathsProvider);

    return pathsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 16),
            Text(
              l10n.commonLoadFailed(friendlyApiMessage(err,
                  fallback: l10n.commonUnexpectedError)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: () => ref.invalidate(storagePathsProvider),
              child: Text(l10n.commonRetry),
            ),
          ],
        ),
      ),
      data: (storagePaths) {
        final sorted = storagePaths.values.toList()
          ..sort((a, b) => a.name.compareTo(b.name));

        return Scaffold(
          body: sorted.isEmpty
              ? EmptyState(
                  icon: Icons.folder_outlined,
                  title: l10n.labelsNoPaths,
                  description: l10n.labelsPathsHint,
                )
              : ListView.builder(
                  itemCount: sorted.length,
                  itemBuilder: (_, i) {
                    final sp = sorted[i];
                    return ListTile(
                      leading: const CircleAvatar(
                          child: Icon(Icons.folder_outlined)),
                      title: Text(sp.name),
                      subtitle: Text(l10n.labelsPathSummary(
                        l10n.labelsCount(sp.documentCount), sp.path)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: l10n.labelsEditPath,
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () =>
                                _editStoragePath(context, ref, sp),
                          ),
                          IconButton(
                            tooltip: l10n.commonDelete,
                            icon: Icon(Icons.delete_outline, size: 20,
                                color: Theme.of(context).colorScheme.error),
                            onPressed: () =>
                                _deleteStoragePath(context, ref, sp),
                          ),
                        ],
                      ),
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton(
            tooltip: l10n.labelsCreatePath,
            onPressed: () => _createStoragePath(context, ref),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }

  void _createStoragePath(BuildContext context, WidgetRef ref) {
    _showStoragePathDialog(context, ref, null);
  }

  void _editStoragePath(
      BuildContext context, WidgetRef ref, StoragePath sp) {
    _showStoragePathDialog(context, ref, sp);
  }

  void _showStoragePathDialog(
      BuildContext context, WidgetRef ref, StoragePath? existing) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final pathController = TextEditingController(text: existing?.path ?? '');

    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title:
            Text(existing == null ? l10n.labelsCreatePath : l10n.labelsEditPath),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: InputDecoration(labelText: l10n.commonName),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pathController,
              decoration: InputDecoration(
                labelText: l10n.labelsPath,
                hintText: l10n.labelsPathExample('archive/{correspondent}/{title}'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameController.text.trim();
              final path = pathController.text.trim();
              if (name.isEmpty) return;
              final data = <String, dynamic>{
                'name': name,
                if (path.isNotEmpty) 'path': path,
              };
              final notifier = ref.read(labelsNotifierProvider.notifier);
              final success = existing != null
                  ? await notifier.updateStoragePath(existing.id, data)
                  : await notifier.createStoragePath(data);
              if (ctx.mounted) Navigator.pop(ctx);
              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.labelsSaveFailed(
                    friendlyApiMessage(notifier.lastError,
                        fallback: l10n.commonUnexpectedError),
                  ))),
                );
              }
            },
            child: Text(existing == null ? l10n.commonCreate : l10n.commonSave),
          ),
        ],
      ),
    );
  }

  void _deleteStoragePath(
      BuildContext context, WidgetRef ref, StoragePath sp) {
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.labelsDeletePath),
        content: Text(l10n.labelsDeleteConfirm(sp.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () async {
              final notifier = ref.read(labelsNotifierProvider.notifier);
              Navigator.pop(ctx);
              final success = await notifier.deleteStoragePath(sp.id);
              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.labelsDeleteFailed(
                    friendlyApiMessage(notifier.lastError,
                        fallback: l10n.commonUnexpectedError),
                  ))),
                );
              }
            },
            style: destructiveButtonStyle(context),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
  }
}
