import '../../l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/document_template.dart';
import '../../core/services/template_service.dart';
import '../../shared/widgets/empty_state.dart';
import '../../core/api/api_error_mapper.dart';

class TemplatesScreen extends ConsumerWidget {
  const TemplatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templatesAsync = ref.watch(templatesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.settingsUploadTemplates)),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(templatesProvider),
          child: templatesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    context.l10n.workflowOrTemplateLoadError(
                      friendlyApiMessage(err),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.tonal(
                    onPressed: () => ref.invalidate(templatesProvider),
                    child: Text(context.l10n.commonRetry),
                  ),
                ],
              ),
            ),
            data: (templates) {
              final sorted = [...templates]
                ..sort((a, b) => a.name.compareTo(b.name));

              if (sorted.isEmpty) {
                return EmptyState(
                  icon: Icons.bookmark_outline,
                  title: context.l10n.templateNoTemplatesYet,
                  description: context.l10n.templateEmptyHint,
                );
              }

              return ListView.builder(
                itemCount: sorted.length,
                itemBuilder: (_, i) {
                  final template = sorted[i];
                  return ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.bookmark_outline, size: 20),
                    ),
                    title: Text(template.name),
                    subtitle: _buildSubtitle(context, template),
                    trailing: IconButton(
                      tooltip: context.l10n.commonDelete,
                      icon: Icon(
                        Icons.delete_outline,
                        size: 20,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      onPressed: () => _showDeleteDialog(context, ref, template),
                    ),
                    onTap: () => _showRenameDialog(context, ref, template),
                  );
                },
              );
            },
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: context.l10n.templateCreateTitle,
        onPressed: () => _showCreateDialog(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget? _buildSubtitle(BuildContext context, DocumentTemplate template) {
    final parts = <String>[];
    if (template.correspondentId != null) {
      parts.add(context.l10n.templateCorrespondentSet);
    }
    if (template.documentTypeId != null) {
      parts.add(context.l10n.templateDocTypeSet);
    }
    if (template.tagIds.isNotEmpty) {
      parts.add(context.l10n.templateTags(template.tagIds.length));
    }
    if (template.storagePathId != null) {
      parts.add(context.l10n.templateStoragePathSet);
    }
    if (parts.isEmpty) return Text(context.l10n.templateNoMetadata);
    return Text(parts.join(' · '));
  }

  void _showCreateDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l10n.templateCreateTitle),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: InputDecoration(
            labelText: ctx.l10n.commonName,
            hintText: ctx.l10n.templateNameHint,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              if (ctx.mounted) Navigator.pop(ctx);
              try {
                await ref.read(templateServiceProvider).create(name: name);
                ref.invalidate(templatesProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.l10n.templateCreated)),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        context.l10n.templateCreateError(friendlyApiMessage(e)),
                      ),
                    ),
                  );
                }
              }
            },
            child: Text(ctx.l10n.commonCreate),
          ),
        ],
      ),
    );
  }

  void _showRenameDialog(
    BuildContext context,
    WidgetRef ref,
    DocumentTemplate template,
  ) {
    final nameController = TextEditingController(text: template.name);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l10n.templateRenameTitle),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: InputDecoration(labelText: ctx.l10n.commonName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              if (ctx.mounted) Navigator.pop(ctx);
              if (name == template.name) return;
              try {
                await ref
                    .read(templateServiceProvider)
                    .update(template.id, name: name);
                ref.invalidate(templatesProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.l10n.templateRenamed)),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        context.l10n.templateRenameError(friendlyApiMessage(e)),
                      ),
                    ),
                  );
                }
              }
            },
            child: Text(ctx.l10n.commonSave),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(
    BuildContext context,
    WidgetRef ref,
    DocumentTemplate template,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l10n.templateDeleteTitle),
        content: Text(ctx.l10n.workflowOrTemplateConfirmDelete(template.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref.read(templateServiceProvider).delete(template.id);
                ref.invalidate(templatesProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.l10n.templateDeleted)),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        context.l10n.templateDeleteError(friendlyApiMessage(e)),
                      ),
                    ),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(ctx.l10n.commonDelete),
          ),
        ],
      ),
    );
  }
}
