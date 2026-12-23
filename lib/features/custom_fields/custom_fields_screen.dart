import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_providers.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/empty_state.dart';
import '../../core/models/custom_field.dart';
import '../../core/api/api_error_mapper.dart';
import 'custom_field_helpers.dart';

class CustomFieldsScreen extends ConsumerWidget {
  const CustomFieldsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fieldsAsync = ref.watch(customFieldsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsCustomFields)),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(customFieldsProvider),
          child: fieldsAsync.when(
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
                    onPressed: () => ref.invalidate(customFieldsProvider),
                    child: Text(l10n.commonRetry),
                  ),
                ],
              ),
            ),
            data: (fields) {
              final sorted = fields.values.toList()
                ..sort((a, b) => a.name.compareTo(b.name));

              if (sorted.isEmpty) {
                return EmptyState(
                  icon: Icons.extension_outlined,
                  title: l10n.customFieldsEmpty,
                  description: l10n.customFieldsHint,
                );
              }

              return ListView.builder(
                itemCount: sorted.length,
                itemBuilder: (_, i) {
                  final field = sorted[i];
                  final subtitle = _buildSubtitle(l10n, field);
                  return ListTile(
                    leading: CircleAvatar(
                      child: Icon(dataTypeIcon(field.dataType), size: 20),
                    ),
                    title: Text(field.name),
                    subtitle: Text(subtitle),
                    trailing: IconButton(
                      icon: Icon(
                        Icons.delete_outline,
                        size: 20,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      tooltip: l10n.customFieldsDeleteTooltip,
                      onPressed: () => _showDeleteDialog(context, ref, field),
                    ),
                    onTap: () => _showRenameDialog(context, ref, field),
                  );
                },
              );
            },
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.customFieldsCreate,
        onPressed: () => _showCreateDialog(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  String _buildSubtitle(AppLocalizations l10n, CustomField field) {
    if (field.dataType == 'select') {
      final options = field.extraData['select_options'];
      return l10n.customFieldsOptionsCount(options is List ? options.length : 0);
    }
    return dataTypeLabel(l10n, field.dataType);
  }

  void _showCreateDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final optionsController = TextEditingController();
    String selectedType = 'string';

    const dataTypes = [
      'string',
      'url',
      'date',
      'boolean',
      'integer',
      'float',
      'monetary',
      'document_link',
      'select',
    ];

    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(l10n.customFieldsCreate),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: InputDecoration(labelText: l10n.commonName),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedType,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.customFieldsType),
                items: dataTypes
                    .map((t) => DropdownMenuItem(
                          value: t,
                          child: Text(dataTypeLabel(l10n, t)),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => selectedType = v);
                },
              ),
              if (selectedType == 'select') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: optionsController,
                  decoration: InputDecoration(
                    labelText: l10n.customFieldsOptions,
                    hintText: l10n.customFieldsExample,
                  ),
                ),
              ],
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

                Map<String, dynamic>? extraData;
                if (selectedType == 'select') {
                  final options = optionsController.text
                      .split(',')
                      .map((s) => s.trim())
                      .where((s) => s.isNotEmpty)
                      .toList();
                  if (options.isNotEmpty) {
                    extraData = {'select_options': options};
                  }
                }

                if (ctx.mounted) Navigator.pop(ctx);

                try {
                  final api = ref.read(paperlessApiProvider);
                  await api.createCustomField(
                    name: name,
                    dataType: selectedType,
                    extraData: extraData,
                  );
                  ref.invalidate(customFieldsProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.customFieldsCreated)),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.customFieldsCreateFailed(
                        friendlyApiMessage(e, fallback: l10n.commonUnexpectedError),
                      ))),
                    );
                  }
                }
              },
              child: Text(l10n.commonCreate),
            ),
          ],
        ),
      ),
    );
  }

  void _showRenameDialog(
      BuildContext context, WidgetRef ref, CustomField field) {
    final nameController = TextEditingController(text: field.name);

    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.customFieldsRename),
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

              if (ctx.mounted) Navigator.pop(ctx);

              if (name == field.name) return;

              try {
                final api = ref.read(paperlessApiProvider);
                await api.updateCustomField(field.id, name: name);
                ref.invalidate(customFieldsProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.customFieldsRenamed)),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.customFieldsRenameFailed(
                        friendlyApiMessage(e, fallback: l10n.commonUnexpectedError),
                      ))),
                  );
                }
              }
            },
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(
      BuildContext context, WidgetRef ref, CustomField field) {
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.customFieldsDelete),
        content: Text(
          l10n.customFieldsDeleteConfirm(field.name),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);

              try {
                final api = ref.read(paperlessApiProvider);
                await api.deleteCustomField(field.id);
                ref.invalidate(customFieldsProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.customFieldsDeleted)),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.commonFailedDelete(
                        friendlyApiMessage(e, fallback: l10n.commonUnexpectedError),
                      ))),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
  }
}
