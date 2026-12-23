import '../../l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_providers.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/loading_skeleton.dart';
import '../../core/api/api_error_mapper.dart';

class WorkflowsScreen extends ConsumerWidget {
  const WorkflowsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workflowsAsync = ref.watch(workflowsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.settingsWorkflows)),
      body: SafeArea(
        top: false,
        child: workflowsAsync.when(
          loading: () => const WorkflowsSkeleton(),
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
                  onPressed: () => ref.invalidate(workflowsProvider),
                  child: Text(context.l10n.commonRetry),
                ),
              ],
            ),
          ),
          data: (workflows) {
            if (workflows.isEmpty) {
              return EmptyState(
                icon: Icons.route_outlined,
                title: context.l10n.workflowNoWorkflowsConfigured,
                description: context.l10n.workflowEmptyHint,
              );
            }
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(workflowsProvider),
              child: ListView.builder(
                itemCount: workflows.length,
                itemBuilder: (context, i) {
                  final workflow = workflows[i];
                  return ListTile(
                    title: Text(workflow.name),
                    subtitle: Text(
                      '${context.l10n.workflowTriggersCount(workflow.triggers.length)} · ${context.l10n.workflowActionsCount(workflow.actions.length)}',
                    ),
                    trailing: Switch(
                      value: workflow.enabled,
                      onChanged: (value) async {
                        try {
                          final api = ref.read(paperlessApiProvider);
                          await api.toggleWorkflow(workflow.id, enabled: value);
                          ref.invalidate(workflowsProvider);
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  context.l10n.workflowUpdateError(
                                    friendlyApiMessage(e),
                                  ),
                                ),
                              ),
                            );
                          }
                        }
                      },
                    ),
                    onTap: () => context.push('/workflows/${workflow.id}'),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
