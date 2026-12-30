import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/design_tokens.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/empty_state.dart';
import 'queue_error_text.dart';
import 'queue_row_status.dart';
import 'upload_queue_notifier.dart';

/// Everything waiting to reach the server, and why it hasn't.
///
/// The queue was invisible until this screen existed, which is how documents
/// could sit in app-private storage indefinitely with no way to see or clear
/// them. Retention deliberately no longer deletes those files, so this is the
/// only place a user can act on them.
class UploadQueueScreen extends ConsumerWidget {
  const UploadQueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final queue = ref.watch(pendingUploadsProvider);
    final session = ref.watch(authStateProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsUploadQueue),
        actions: [
          if ((queue.valueOrNull ?? const []).any((r) => r.isFailed))
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: l10n.queueDeleteAll,
              onPressed: () => _confirmClearFailed(context, ref),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: queue.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => EmptyState(
            icon: Icons.error_outline,
            title: l10n.queueReadError,
            description: l10n.queueReopen,
          ),
          data: (rows) {
            if (rows.isEmpty) {
              return EmptyState(
                icon: Icons.cloud_done_outlined,
                title: l10n.queueEmpty,
                description: l10n.queueEmptyHint,
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.only(bottom: Spacing.xxl),
              itemCount: rows.length + 1,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                if (index == rows.length) return const _QueueFootnotes();
                return _QueueRow(
                  upload: rows[index],
                  activeServer: session?.serverUrl,
                  activeAccount: session?.accountId,
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmClearFailed(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final failed = (ref.read(pendingUploadsProvider).valueOrNull ?? const [])
        .where((r) => r.isFailed)
        .toList();
    final activeServer = ref.read(authStateProvider).valueOrNull?.serverUrl;

    // This action deliberately spans every profile, matching the list it sits
    // above. Scoping it to the active server would be worse, not safer: an
    // other-server row can only ever be marked failed by the retention sweep
    // (the upload pass skips it), so those rows ARE the abandoned ones, and a
    // scoped sweep would leave them unclearable in bulk while a button reading
    // "Delete all failed" quietly left failed rows behind.
    //
    // What it must not do is span profiles silently.
    final elsewhere = failed
        .where((r) => r.serverUrl != null && r.serverUrl != activeServer)
        .toList();
    final unknownServer = failed.where((r) => r.serverUrl == null).length;

    final warnings = <String>[
      if (elsewhere.isNotEmpty)
        l10n.queueOtherWarning(
          elsewhere.length,
          elsewhere.map((r) => r.serverUrl!).toSet().join(', '),
        ),
      if (unknownServer > 0) l10n.queueLegacyWarning(unknownServer),
    ];

    final confirmed = await _confirmDestructive(
      context,
      title: l10n.queueDeleteFailed(failed.length),
      // Names the consequence rather than asking "are you sure?" — for most of
      // these rows this app holds the only copy of the document.
      body: [
        l10n.queueBulkConsequence,
        ...warnings,
      ].join('\n\n'),
      confirmLabel: l10n.commonDelete,
    );
    if (!confirmed || !context.mounted) return;
    final removed =
        await ref.read(uploadQueueActionsProvider.notifier).clearFailed();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.queueDeleted(removed))),
    );
  }
}

class _QueueRow extends ConsumerWidget {
  const _QueueRow({
    required this.upload,
    required this.activeServer,
    required this.activeAccount,
  });

  final PendingUpload upload;
  final String? activeServer;
  final String? activeAccount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final status = queueRowStatus(
      upload,
      activeServer: activeServer,
      activeAccount: activeAccount,
    );
    final summary = queueErrorSummary(l10n, upload.lastError);

    return ExpansionTile(
      leading: Icon(_iconFor(status), color: _colorFor(status, colorScheme)),
      title: Text(upload.title?.isNotEmpty == true
          ? upload.title!
          : upload.filename),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.queueStatusDate(
              _labelFor(l10n, status),
              DateFormat.yMMMd(l10n.localeName).format(upload.queuedAt),
            ),
            style: textTheme.bodySmall?.copyWith(
              color: _colorFor(status, colorScheme),
            ),
          ),
          if (summary != null)
            Text(summary,
                style: textTheme.bodySmall
                    ?.copyWith(color: colorScheme.onSurfaceVariant)),
        ],
      ),
      childrenPadding: const EdgeInsets.fromLTRB(
          Spacing.lg, 0, Spacing.lg, Spacing.md),
      children: [
        if (status == QueueRowStatus.otherServer)
          _DetailLine(
            label: l10n.queueDestination,
            // The row's own server, not the active one — the whole point of
            // this line is that they differ.
            value: upload.serverUrl ?? l10n.queueUnknownServer,
          ),
        if (queuedForOtherAccount(
          upload,
          activeServer: activeServer,
          activeAccount: activeAccount,
        ))
          _DetailLine(label: l10n.queueNote, value: l10n.queueOtherAccountNote),
        if (status == QueueRowStatus.legacy)
          _DetailLine(
            label: l10n.queueNote,
            value: l10n.queueLegacyNote,
          ),
        if (upload.retryCount > 0)
          _DetailLine(label: l10n.queueAttempts, value: '${upload.retryCount}'),
        if (queueErrorDetail(upload.lastError) case final detail?)
          _DetailLine(label: l10n.commonDetails, value: detail),
        const SizedBox(height: Spacing.sm),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: Spacing.sm,
          children: [
            // No Retry for a legacy row: it has no server, so decideUpload
            // always skips it. The button would clear the recorded failure,
            // say "Retrying…", and change nothing — worse than absent.
            if (status != QueueRowStatus.legacy)
              TextButton.icon(
                icon: const Icon(Icons.refresh),
                label: Text(l10n.commonRetry),
                onPressed: () => _retry(context, ref),
              ),
            TextButton.icon(
              icon: const Icon(Icons.delete_outline),
              style: TextButton.styleFrom(foregroundColor: colorScheme.error),
              label: Text(l10n.commonDelete),
              onPressed: () => _delete(context, ref),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _retry(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    String? sendAs;
    if (queuedForOtherAccount(
      upload,
      activeServer: activeServer,
      activeAccount: activeAccount,
    )) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(ctx.l10n.queueReassignTitle),
          content: Text(ctx.l10n.queueReassignBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.l10n.queueReassignConfirm),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
      sendAs = activeAccount;
    }
    await ref
        .read(uploadQueueActionsProvider.notifier)
        .retry(upload, sendAs: sendAs);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.queueRetryStarted)),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await _confirmDestructive(
      context,
      title: l10n.queueDeleteOne,
      body: l10n.queueSingleConsequence,
      confirmLabel: l10n.commonDelete,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(uploadQueueActionsProvider.notifier).delete(upload);
  }

  static IconData _iconFor(QueueRowStatus status) {
    switch (status) {
      case QueueRowStatus.waiting:
        return Icons.schedule;
      case QueueRowStatus.retrying:
        return Icons.autorenew;
      case QueueRowStatus.failed:
        return Icons.error_outline;
      case QueueRowStatus.otherServer:
        return Icons.dns_outlined;
      case QueueRowStatus.otherAccount:
        return Icons.person_outline;
      case QueueRowStatus.legacy:
        return Icons.help_outline;
    }
  }

  static String _labelFor(AppLocalizations l10n, QueueRowStatus status) {
    switch (status) {
      case QueueRowStatus.waiting:
        return l10n.queueWaiting;
      case QueueRowStatus.retrying:
        return l10n.queueRetrying;
      case QueueRowStatus.failed:
        return l10n.queueFailed;
      case QueueRowStatus.otherServer:
        return l10n.queueOtherServer;
      case QueueRowStatus.otherAccount:
        return l10n.queueNeedsAttention;
      case QueueRowStatus.legacy:
        return l10n.queueNeedsAttention;
    }
  }

  static Color _colorFor(QueueRowStatus status, ColorScheme scheme) {
    switch (status) {
      case QueueRowStatus.failed:
      case QueueRowStatus.legacy:
      case QueueRowStatus.otherAccount:
        return scheme.error;
      case QueueRowStatus.waiting:
      case QueueRowStatus.retrying:
      case QueueRowStatus.otherServer:
        return scheme.onSurfaceVariant;
    }
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 76,
            child: Text(label,
                style: textTheme.labelMedium
                    ?.copyWith(color: Theme.of(context).hintColor)),
          ),
          Expanded(child: SelectableText(value, style: textTheme.bodySmall)),
        ],
      ),
    );
  }
}

/// The footer: why storage grows, plus a notice if any row is unreadable.
class _QueueFootnotes extends ConsumerWidget {
  const _QueueFootnotes();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadable = ref.watch(unreadableUploadsProvider).valueOrNull ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _RetentionFootnote(),
        if (unreadable > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(
                Spacing.lg, 0, Spacing.lg, Spacing.sm),
            child: Text(
              context.l10n.queueUnreadable(unreadable),
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }
}

/// Explains why storage grows, so it is not a mystery the user has to guess at.
class _RetentionFootnote extends StatelessWidget {
  const _RetentionFootnote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          Spacing.lg, Spacing.lg, Spacing.lg, Spacing.sm),
      child: Text(
        context.l10n.queueRetention,
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: Theme.of(context).hintColor),
      ),
    );
  }
}

/// Shared confirm dialog. Returns false when dismissed, so a stray tap outside
/// never destroys a document.
Future<bool> _confirmDestructive(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(context.l10n.commonCancel),
        ),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
