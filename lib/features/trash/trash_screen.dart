import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../l10n/l10n.dart';
import '../../core/models/document.dart';
import '../../core/services/document_lock_service.dart';
import 'trash_notifier.dart';
import '../../shared/widgets/paginated_list_view.dart';

/// Subtitle for a trashed document. Uses the server's `deleted_at`, falling
/// back to `modified` (also set when the document is moved to the trash, and
/// trashed documents can't be edited). Without either, show no date rather
/// than passing the created date off as the deletion. Both are parsed as UTC
/// instants, so convert to local time to show the user's calendar day.
String trashDeletedLabel(Document doc, AppLocalizations l10n) {
  final deleted = (doc.deletedAt ?? doc.modified)?.toLocal();
  return deleted == null
      ? l10n.trashDeleted
      : l10n.trashDeletedOn(DateFormat.yMMMd(l10n.localeName).format(deleted));
}

class TrashScreen extends ConsumerStatefulWidget {
  const TrashScreen({super.key});

  @override
  ConsumerState<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends ConsumerState<TrashScreen> {
  final _selectedIds = <int>{};
  bool get _isSelecting => _selectedIds.isNotEmpty;

  void _toggleSelection(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _clearSelection() => setState(() => _selectedIds.clear());

  @override
  Widget build(BuildContext context) {
    final trashState = ref.watch(trashNotifierProvider);

    // Surface loadMore failures as a SnackBar (mirrors the documents screen).
    ref.listen(trashNotifierProvider, (prev, next) {
      final error = next.valueOrNull?.loadMoreError;
      if (error != null && error != prev?.valueOrNull?.loadMoreError) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.commonFailedLoadMore(error))),
          );
        }
      }
    });

    return Scaffold(
      appBar: _isSelecting
          ? AppBar(
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: _clearSelection,
              ),
              title: Text(context.l10n.commonSelected(_selectedIds.length)),
              actions: [
                IconButton(
                  icon: const Icon(Icons.restore),
                  tooltip: context.l10n.trashRestoreSelected,
                  onPressed: () => _restoreSelected(context),
                ),
                IconButton(
                  icon: Icon(Icons.delete_forever,
                      color: Theme.of(context).colorScheme.error),
                  tooltip: context.l10n.trashPermanent,
                  onPressed: () => _deleteSelected(context),
                ),
              ],
            )
          : AppBar(title: Text(context.l10n.trashTitle)),
      body: SafeArea(
        top: false,
        child: trashState.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 48,
                    color: Theme.of(context).colorScheme.error),
                const SizedBox(height: 16),
                Text(context.l10n.trashLoadFailed,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 16),
                FilledButton.tonal(
                  onPressed: () => ref.invalidate(trashNotifierProvider),
                  child: Text(context.l10n.commonRetry),
                ),
              ],
            ),
          ),
          data: (data) {
            if (data.documents.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.delete_outline, size: 64,
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                    const SizedBox(height: 16),
                    Text(context.l10n.trashEmptyTitle,
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(context.l10n.trashEmptyHint,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            )),
                  ],
                ),
              );
            }

            return PaginatedListView(
              onRefresh: () => ref.read(trashNotifierProvider.notifier).refresh(),
              onLoadMore: () => ref.read(trashNotifierProvider.notifier).loadMore(),
              isLoadingMore: data.isLoadingMore,
              slivers: [
                SliverList.builder(
                  itemCount: data.documents.length,
                  itemBuilder: (context, index) {
                    final doc = data.documents[index];
                    final isSelected = _selectedIds.contains(doc.id);
                    final locked =
                        ref.watch(lockedDocumentIdsProvider).isLocked(doc.id);

                    return ListTile(
                      leading: isSelected
                          ? Icon(Icons.check_circle,
                              color: Theme.of(context).colorScheme.primary)
                          : const Icon(Icons.description_outlined),
                      title: Text(locked ? context.l10n.commonLockedDocument : doc.title,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(trashDeletedLabel(doc, context.l10n)),
                      selected: isSelected,
                      onTap: () => _toggleSelection(doc.id),
                      trailing: !_isSelecting
                          ? PopupMenuButton<String>(
                              onSelected: (action) {
                                if (action == 'restore') {
                                  _restore(context, [doc.id]);
                                } else if (action == 'delete') {
                                  _confirmPermanentDelete(context, [doc.id]);
                                }
                              },
                              itemBuilder: (_) => [
                                PopupMenuItem(
                                  value: 'restore',
                                  child: ListTile(
                                    leading: const Icon(Icons.restore),
                                    title: Text(context.l10n.trashRestore),
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: ListTile(
                                    leading: Icon(Icons.delete_forever,
                                        color: Theme.of(context).colorScheme.error),
                                    title: Text(context.l10n.trashPermanent,
                                        style: TextStyle(
                                            color: Theme.of(context).colorScheme.error)),
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ],
                            )
                          : null,
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _restoreSelected(BuildContext context) async {
    await _restore(context, _selectedIds.toList());
    if (mounted) _clearSelection();
  }

  Future<void> _deleteSelected(BuildContext context) async {
    await _confirmPermanentDelete(context, _selectedIds.toList());
  }

  Future<void> _restore(BuildContext context, List<int> ids) async {
    final error = await ref.read(trashNotifierProvider.notifier).restoreDocuments(ids);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error == null
              ? context.l10n.trashRestored(ids.length)
              : context.l10n.trashRestoreFailed(error)),
        ),
      );
    }
  }

  Future<void> _confirmPermanentDelete(BuildContext context, List<int> ids) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.trashConfirmTitle),
        content: Text(
          context.l10n.trashConfirm(ids.length),
        ),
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
            child: Text(context.l10n.trashPermanent),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final error = await ref.read(trashNotifierProvider.notifier).permanentlyDelete(ids);
      if (!context.mounted) return;
      _clearSelection();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error == null
                ? context.l10n.trashRemoved(ids.length)
                : context.l10n.trashFailed(error)),
          ),
        );
      }
    }
  }
}
