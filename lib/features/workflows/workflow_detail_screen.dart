import '../../l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_providers.dart';
import '../../shared/widgets/destructive_button_style.dart';
import '../../core/models/correspondent.dart';
import '../../core/models/document_type.dart';
import '../../core/models/storage_path.dart';
import '../../core/models/tag.dart';
import '../../core/models/workflow.dart';
import '../../core/api/api_error_mapper.dart';
import 'workflow_helpers.dart';

class WorkflowDetailScreen extends ConsumerWidget {
  final int workflowId;

  const WorkflowDetailScreen({super.key, required this.workflowId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workflowsAsync = ref.watch(workflowsProvider);
    final tagsAsync = ref.watch(tagsProvider);
    final correspondentsAsync = ref.watch(correspondentsProvider);
    final documentTypesAsync = ref.watch(documentTypesProvider);
    final storagePathsAsync = ref.watch(storagePathsProvider);

    return workflowsAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: Text(context.l10n.workflowTitle)),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: Text(context.l10n.workflowTitle)),
        body: Center(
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
                onPressed: () => ref.invalidate(workflowsProvider),
                child: Text(context.l10n.commonRetry),
              ),
            ],
          ),
        ),
      ),
      data: (workflows) {
        final workflow = workflows.where((w) => w.id == workflowId).firstOrNull;
        if (workflow == null) {
          return Scaffold(
            appBar: AppBar(title: Text(context.l10n.workflowTitle)),
            body: Center(child: Text(context.l10n.workflowNotFound)),
          );
        }

        final tags = tagsAsync.valueOrNull ?? <int, Tag>{};
        final correspondents =
            correspondentsAsync.valueOrNull ?? <int, Correspondent>{};
        final documentTypes =
            documentTypesAsync.valueOrNull ?? <int, DocumentType>{};
        final storagePaths =
            storagePathsAsync.valueOrNull ?? <int, StoragePath>{};

        return Scaffold(
          appBar: AppBar(
            title: Text(workflow.name),
            actions: [
              IconButton(
                icon: Icon(
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
                onPressed: () => _confirmDelete(context, ref, workflow),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Status card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Text(
                          context.l10n.workflowStatus,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Chip(
                          label: Text(
                            workflow.enabled
                                ? context.l10n.workflowEnabled
                                : context.l10n.workflowDisabled,
                          ),
                          backgroundColor: workflow.enabled
                              ? Colors.green.withAlpha(40)
                              : Colors.grey.withAlpha(40),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Triggers section
                Text(
                  context.l10n.workflowTriggers,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (workflow.triggers.isEmpty)
                  Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(context.l10n.workflowNoTriggers),
                    ),
                  )
                else
                  ...workflow.triggers.map(
                    (trigger) => _TriggerCard(
                      trigger: trigger,
                      tags: tags,
                      correspondents: correspondents,
                      documentTypes: documentTypes,
                    ),
                  ),
                const SizedBox(height: 16),

                // Actions section
                Text(
                  context.l10n.workflowActions,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (workflow.actions.isEmpty)
                  Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(context.l10n.workflowNoActions),
                    ),
                  )
                else
                  ...workflow.actions.map(
                    (action) => _ActionCard(
                      action: action,
                      tags: tags,
                      correspondents: correspondents,
                      documentTypes: documentTypes,
                      storagePaths: storagePaths,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Workflow workflow,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l10n.workflowDeleteTitle),
        content: Text(ctx.l10n.workflowOrTemplateConfirmDelete(workflow.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: destructiveButtonStyle(context),
            child: Text(ctx.l10n.commonDelete),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    try {
      final api = ref.read(paperlessApiProvider);
      await api.deleteWorkflow(workflow.id);
      ref.invalidate(workflowsProvider);
      if (context.mounted) {
        context.pop();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.workflowDeleted)));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.workflowDeleteError(friendlyApiMessage(e)),
            ),
          ),
        );
      }
    }
  }
}

class _TriggerCard extends StatelessWidget {
  final WorkflowTrigger trigger;
  final Map<int, Tag> tags;
  final Map<int, Correspondent> correspondents;
  final Map<int, DocumentType> documentTypes;

  const _TriggerCard({
    required this.trigger,
    required this.tags,
    required this.correspondents,
    required this.documentTypes,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[
      _InfoRow(
        context.l10n.workflowType,
        triggerTypeLabel(context.l10n, trigger.type),
      ),
      if (trigger.sources.isNotEmpty)
        _InfoRow(
          context.l10n.workflowSources,
          trigger.sources.map((s) => sourceLabel(context.l10n, s)).join(', '),
        ),
      if (trigger.match.isNotEmpty) ...[
        _InfoRow(context.l10n.workflowMatch, trigger.match),
        _InfoRow(
          context.l10n.workflowAlgorithm,
          matchingAlgorithmLabel(context.l10n, trigger.matchingAlgorithm),
        ),
        if (trigger.isInsensitive)
          _InfoRow(
            context.l10n.workflowCaseInsensitive,
            context.l10n.workflowYes,
          ),
      ],
      if (trigger.filterFilename != null)
        _InfoRow(context.l10n.workflowFilenameFilter, trigger.filterFilename!),
      if (trigger.filterPath != null)
        _InfoRow(context.l10n.workflowPathFilter, trigger.filterPath!),
      if (trigger.filterHasTags.isNotEmpty)
        _InfoRow(
          context.l10n.workflowFilterTags,
          trigger.filterHasTags
              .map((id) => tags[id]?.name ?? '#$id')
              .join(', '),
        ),
      if (trigger.filterHasCorrespondent != null)
        _InfoRow(
          context.l10n.workflowFilterCorrespondent,
          correspondents[trigger.filterHasCorrespondent]?.name ??
              '#${trigger.filterHasCorrespondent}',
        ),
      if (trigger.filterHasDocumentType != null)
        _InfoRow(
          context.l10n.workflowFilterDocType,
          documentTypes[trigger.filterHasDocumentType]?.name ??
              '#${trigger.filterHasDocumentType}',
        ),
    ];

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: rows,
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final WorkflowAction action;
  final Map<int, Tag> tags;
  final Map<int, Correspondent> correspondents;
  final Map<int, DocumentType> documentTypes;
  final Map<int, StoragePath> storagePaths;

  const _ActionCard({
    required this.action,
    required this.tags,
    required this.correspondents,
    required this.documentTypes,
    required this.storagePaths,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[
      _InfoRow(
        context.l10n.workflowType,
        actionTypeLabel(context.l10n, action.type),
      ),
      if (action.assignTitle != null && action.assignTitle!.isNotEmpty)
        _InfoRow(context.l10n.workflowAssignTitle, action.assignTitle!),
      if (action.assignTags.isNotEmpty)
        _InfoRow(
          context.l10n.workflowAssignTags,
          action.assignTags.map((id) => tags[id]?.name ?? '#$id').join(', '),
        ),
      if (action.assignCorrespondent != null)
        _InfoRow(
          context.l10n.workflowAssignCorrespondent,
          correspondents[action.assignCorrespondent]?.name ??
              '#${action.assignCorrespondent}',
        ),
      if (action.assignDocumentType != null)
        _InfoRow(
          context.l10n.workflowAssignDocType,
          documentTypes[action.assignDocumentType]?.name ??
              '#${action.assignDocumentType}',
        ),
      if (action.assignStoragePath != null)
        _InfoRow(
          context.l10n.workflowAssignStoragePath,
          storagePaths[action.assignStoragePath]?.name ??
              '#${action.assignStoragePath}',
        ),
    ];

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: rows,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
