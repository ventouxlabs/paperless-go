import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/l10n.dart';
import '../../core/api/api_error_mapper.dart';
import '../../core/api/api_providers.dart';
import '../../core/api/paperless_api.dart';
import '../../core/design_tokens.dart';
import '../../core/models/correspondent.dart';
import '../../core/models/document.dart';
import '../../core/models/document_type.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/document_lock_service.dart';
import '../../shared/widgets/metadata_dropdown.dart';
import '../../shared/widgets/stamp_chip.dart';
import '../scanner/processing/metadata_matcher.dart';
import 'inbox_notifier.dart';
import 'inbox_start.dart';
import 'inbox_suggestions_provider.dart';
import '../upload_queue/queue_status_banner.dart';

/// Inbox as a swipeable card stack — the highest-frequency workflow.
///
/// Swipe right / ✓ = accept OCR-matched suggestions (also files the document
/// out of the inbox). Swipe left / ✎ = edit sheet. Tap / ○ = full detail.
/// The on-card buttons are the accessible, non-gesture path to every action.
class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key});

  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> {
  // Only a return from the background, not from a dialog over the app.
  late final AppLifecycleListener _lifecycle =
      AppLifecycleListener(onRestart: _refreshQuietly);

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Nobody asked for this one, so a failure leaves the inbox as it was.
  Future<void> _refreshQuietly() async {
    try {
      await ref.read(inboxNotifierProvider.notifier).refresh(keepFirst: true);
    } on Exception catch (e) {
      debugPrint('Inbox could not be refreshed: $e');
    }
  }

  Future<void> _refresh() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    try {
      await ref.read(inboxNotifierProvider.notifier).refresh();
    } on Exception catch (e) {
      messenger.showSnackBar(SnackBar(
        content: Text(friendlyApiMessage(e, fallback: l10n.inboxLoadError)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final inboxState = ref.watch(inboxNotifierProvider);

    ref.listen(inboxNotifierProvider, (prev, next) {
      final inbox = next.valueOrNull;
      final error = inbox?.loadMoreError;
      // With no cards left the error takes their place.
      if (inbox == null || inbox.isUnsettled) return;
      if (error != null && error != prev?.valueOrNull?.loadMoreError) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(context.l10n.commonFailedLoadMore(error))));
        }
      }
    });

    // Keep the queue topped up while sorting.
    final inbox = inboxState.valueOrNull;
    if (inbox != null && inbox.runsLow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(inboxNotifierProvider.notifier).loadMore();
      });
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Renders nothing unless an upload has actually stopped trying.
            const QueueStatusBanner(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  Spacing.xl, Spacing.lg, Spacing.md, Spacing.sm),
              child: Row(
                children: [
                  Expanded(
                    // "All caught up" only once the server says so.
                    child: _InboxHeading(
                      inbox: inbox != null && inbox.isUnsettled ? null : inbox,
                      onRefresh: _refresh,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.search),
                    tooltip: context.l10n.commonSearch,
                    iconSize: 26,
                    onPressed: () => context.push('/search'),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    tooltip: context.l10n.settingsTitle,
                    iconSize: 26,
                    onPressed: () => context.push('/settings'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: inboxState.when(
                loading: () => const _StackSkeleton(),
                error: (err, _) => _ErrorPanel(
                  message:
                      friendlyApiMessage(err, fallback: context.l10n.inboxLoadError),
                  onRetry: () => ref.invalidate(inboxNotifierProvider),
                ),
                data: (inbox) => RefreshIndicator(
                  onRefresh: _refresh,
                  child: CustomScrollView(
                    // Nothing here fills the screen, but it can be pulled.
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      switch (inbox) {
                        InboxState(isUnsettled: true, :final loadMoreError?) =>
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _ErrorPanel(
                              message: loadMoreError,
                              onRetry: () => ref
                                  .read(inboxNotifierProvider.notifier)
                                  .loadMore(),
                            ),
                          ),
                        InboxState(isUnsettled: true) =>
                          const SliverFillRemaining(child: _StackSkeleton()),
                        InboxState(documents: []) => SliverFillRemaining(
                            hasScrollBody: false,
                            child: _EmptyInbox(inbox: inbox),
                          ),
                        InboxState(offerStartFresh: true) =>
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: _StartFreshOffer(inbox: inbox),
                          ),
                        _ => SliverFillRemaining(
                            child: _CardStack(documents: inbox.documents),
                          ),
                      },
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hides the current documents. The choice is only about what this app shows,
/// so it needs no confirmation, but it can be undone.
Future<void> _startFresh(BuildContext context, WidgetRef ref, InboxState inbox) =>
    _changeStart(
      context,
      ref,
      inbox,
      () => ref.read(inboxNotifierProvider.notifier).startFresh(inbox),
      done: context.l10n.inboxStartedFresh,
    );

Future<void> _showAll(BuildContext context, WidgetRef ref, InboxState inbox) =>
    _changeStart(
      context,
      ref,
      inbox,
      () => ref.read(inboxStartProvider.notifier).set(
            InboxStart(serverUrl: inbox.start.serverUrl, answered: true),
          ),
      done: context.l10n.inboxShowingAll,
    );

Future<void> _changeStart(
  BuildContext context,
  WidgetRef ref,
  InboxState inbox,
  Future<bool> Function() change, {
  required String done,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  // Undo may come after this screen is gone and the session has changed, so it
  // must look the notifier up again.
  final container = ProviderScope.containerOf(context, listen: false);
  // Replaces the message about an earlier choice, which is no longer true.
  void show(String message, [SnackBarAction? action]) => messenger
    ..clearSnackBars()
    ..showSnackBar(SnackBar(
      content: Text(message),
      persist: false,
      action: action,
    ));

  if (!await change()) return show(l10n.inboxStartNotSaved);
  show(
    done,
    SnackBarAction(
      label: l10n.inboxUndo,
      onPressed: () async {
        final start = container.read(inboxStartProvider.notifier);
        if (!await start.set(inbox.start)) show(l10n.inboxStartNotSaved);
      },
    ),
  );
}

/// The title and count, which also open the menu for what the inbox shows. A
/// button of its own would push the title onto a second line on most phones.
class _InboxHeading extends ConsumerWidget {
  const _InboxHeading({required this.inbox, required this.onRefresh});

  final InboxState? inbox;

  /// Offered to screen readers, which cannot pull down.
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final inbox = this.inbox;
    final countStyle = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: AppTokens.of(context).inkSoft);
    final title = Text(l10n.inboxTitle,
        style: Theme.of(context).textTheme.headlineMedium);

    // After a switch, [inbox] is the last server's until the new one loads.
    final server = ref.watch(inboxStartProvider).valueOrNull?.serverUrl;
    final current = inbox != null && inbox.start.serverUrl == server;
    final items = [
      if (current && inbox.documents.isNotEmpty)
        PopupMenuItem(
          value: () => _startFresh(context, ref, inbox),
          child: Text(l10n.inboxStartFresh),
        ),
      if (current && inbox.start.since != null)
        PopupMenuItem(
          value: () => _showAll(context, ref, inbox),
          child: Text(l10n.inboxShowAll),
        ),
    ];
    final actions = {
      CustomSemanticsAction(label: l10n.a11yRefresh): () => onRefresh(),
    };
    if (inbox == null || items.isEmpty) {
      return MergeSemantics(
        child: Semantics(
          customSemanticsActions: actions,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title,
              Text(inbox == null ? ' ' : l10n.inboxCount(inbox.totalCount),
                  style: countStyle),
            ],
          ),
        ),
      );
    }
    final older = inbox.hidesOlder ? _olderText(l10n, inbox) : null;
    return Semantics(
      button: true,
      customSemanticsActions: actions,
      child: PopupMenuButton<VoidCallback>(
        position: PopupMenuPosition.under,
        onSelected: (action) => action(),
        itemBuilder: (_) => items,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title,
            Row(
              children: [
                Flexible(
                  child: Text(
                    [l10n.inboxCount(inbox.totalCount), if (older != null) older]
                        .join(' · '),
                    // The cards need the height; the empty inbox shows it whole.
                    maxLines: older == null ? null : 1,
                    overflow: older == null ? null : TextOverflow.ellipsis,
                    style: countStyle,
                  ),
                ),
                Icon(Icons.arrow_drop_down,
                    size: 16, color: AppTokens.of(context).inkSoft),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _olderText(AppLocalizations l10n, InboxState inbox) =>
    switch (inbox.olderCount) {
      null => l10n.inboxOlderHidden,
      final n => l10n.inboxOlderCount(n),
    };

/// Shown once per server instead of a very long queue.
class _StartFreshOffer extends ConsumerWidget {
  const _StartFreshOffer({required this.inbox});

  final InboxState inbox;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.inboxOfferTitle,
                textAlign: TextAlign.center, style: textTheme.titleMedium),
            const SizedBox(height: Spacing.sm),
            Text(l10n.inboxOfferBody,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium
                    ?.copyWith(color: AppTokens.of(context).inkSoft)),
            const SizedBox(height: Spacing.lg),
            FilledButton(
              onPressed: () => _startFresh(context, ref, inbox),
              child: Text(l10n.inboxStartFresh),
            ),
            TextButton(
              onPressed: () => _showAll(context, ref, inbox),
              child: Text(l10n.inboxShowAll),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardStack extends ConsumerStatefulWidget {
  const _CardStack({required this.documents});

  final List<Document> documents;

  @override
  ConsumerState<_CardStack> createState() => _CardStackState();
}

class _CardStackState extends ConsumerState<_CardStack>
    with SingleTickerProviderStateMixin {
  static const _swipeThreshold = 110.0;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  Animation<Offset>? _animation;
  Offset _drag = Offset.zero;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final a = _animation;
      if (a != null) setState(() => _drag = a.value);
    });
  }

  @override
  void didUpdateWidget(_CardStack old) {
    super.didUpdateWidget(old);
    // Replaced during a swipe: the next card starts in place. While filing,
    // [_accept] sees to that.
    if (!_busy && widget.documents.first.id != old.documents.first.id) {
      _resetDrag();
    }
  }

  /// Also stops a card still flying off, which would take the next one along.
  void _resetDrag() {
    _controller.stop();
    _animation = null;
    _drag = Offset.zero;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final docs = widget.documents;
    final active = docs.first;

    final width = MediaQuery.sizeOf(context).width;
    final progress = (_drag.dx / width).clamp(-1.0, 1.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
          Spacing.xl, Spacing.sm, Spacing.xl, Spacing.lg),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Behind-cards show queue depth: scaled down, offset upward.
          for (var i = (docs.length - 1).clamp(0, 2); i >= 1; i--)
            Positioned.fill(
              child: Transform.translate(
                offset: Offset(0, -10.0 * i + 10.0 * progress.abs()),
                child: Transform.scale(
                  scale: 1 - 0.04 * i + 0.04 * progress.abs().clamp(0, 1 / i),
                  // Decoration: only the front card is read out.
                  child: ExcludeSemantics(
                    child: _InboxCard(document: docs[i], dimmed: true),
                  ),
                ),
              ),
            ),
          Positioned.fill(
            // A press or swipe belongs to this document only: if a refresh
            // replaces it under the finger, nothing may happen to the next.
            key: ValueKey(active.id),
            child: GestureDetector(
              // Sideways only: pulling down refreshes.
              onHorizontalDragUpdate: _busy
                  ? null
                  : (d) => setState(() => _drag += Offset(d.delta.dx, 0)),
              onHorizontalDragEnd: _busy ? null : (_) => _onDragEnd(active),
              child: Transform.translate(
                offset: _drag,
                child: Transform.rotate(
                  angle: progress * 0.06,
                  child: _InboxCard(
                    document: active,
                    onTap: () => context.push('/documents/${active.id}'),
                    onAccept: () => _accept(active),
                    onEdit: () => _openEditSheet(active),
                    accepting: progress > 0.15,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Fails closed (see [LockedIdsX.isLocked]).
  bool _isLocked(Document doc) =>
      ref.read(lockedDocumentIdsProvider).isLocked(doc.id);

  /// Locked documents need the same biometric check as the detail screen
  /// before they can be filed or edited: filing writes metadata the masked
  /// card never showed, and the edit sheet reveals the real values.
  /// Returns true when [doc] is unlocked or the user authenticated.
  Future<bool> _authorize(Document doc) async {
    if (!_isLocked(doc)) return true;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await ref
        .read(biometricServiceProvider)
        .authenticate(reason: context.l10n.inboxUnlock);
    if (!ok && mounted) {
      messenger.showSnackBar(SnackBar(
        content: Text(context.l10n.inboxUnlockRequired),
      ));
    }
    return ok && mounted && widget.documents.any((d) => d.id == doc.id);
  }

  void _onDragEnd(Document active) {
    if (_drag.dx > _swipeThreshold) {
      _accept(active);
    } else if (_drag.dx < -_swipeThreshold) {
      _snapBack();
      _openEditSheet(active);
    } else {
      _snapBack();
    }
  }

  void _animateTo(Offset target, {VoidCallback? then}) {
    _animation = Tween(begin: _drag, end: target).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward(from: 0).whenComplete(() {
      _animation = null;
      then?.call();
    });
  }

  void _snapBack() => _animateTo(Offset.zero);

  Future<void> _accept(Document doc) async {
    if (_busy) return;
    // The server this card is from: another may open while this waits.
    final server = ref.read(paperlessApiProvider);
    setState(() => _busy = true);
    final locked = _isLocked(doc);
    if (locked && !await _authorize(doc)) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snapBack();
      return;
    }
    if (!mounted) return;
    final width = MediaQuery.sizeOf(context).width;
    _animateTo(Offset(width * 1.2, 0));

    final notifier = ref.read(inboxNotifierProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    final l10n = context.l10n;
    final shownTitle = locked ? context.l10n.commonLockedDocument : doc.title;
    try {
      final suggestions = locked
          ? await _loadSuggestions(doc)
          : ref.read(inboxSuggestionsProvider(doc)).valueOrNull ??
              const MetadataSuggestions();
      final previous = await notifier.acceptSuggestions(doc, suggestions, server);
      if (!mounted) return;
      setState(() {
        _resetDrag();
        _busy = false;
      });
      if (previous != null) {
        // This area runs from the heading to the bottom of the screen, so the
        // message lies over the heading and the next card can be read and
        // filed. One line keeps it within the heading.
        final cards = context.size!.height;
        messenger.clearSnackBars();
        messenger.showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.fromLTRB(Spacing.lg, 0, Spacing.lg, cards),
          actionOverflowThreshold: 1,
          content: Text(
            context.l10n.inboxFiled(shownTitle),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          // Flutter defaults an action-bearing SnackBar to persist: true
          // (snack_bar.dart: `persist = persist ?? action != null`) — without
          // this, the auto-dismiss timer fires but early-returns before
          // hiding it, and never re-arms, so it stays pinned indefinitely.
          persist: false,
          action: SnackBarAction(
            label: context.l10n.inboxUndo,
            onPressed: () async {
              try {
                await undoAccept(container, server, doc.id, previous);
              } on Exception catch (e) {
                messenger.showSnackBar(SnackBar(
                  content: Text(_updateFailedText(l10n, e)),
                ));
              }
            },
          ),
        ));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _resetDrag();
        _busy = false;
      });
      messenger.showSnackBar(SnackBar(
        content: Text(context.l10n.inboxFileFailed(friendlyApiMessage(e))),
      ));
    }
  }

  /// A locked card never renders its suggestion chips, so nothing keeps the
  /// auto-dispose provider alive; hold a listener while it computes so the
  /// accept files the same suggestions an unlocked card would.
  Future<MetadataSuggestions> _loadSuggestions(Document doc) async {
    final sub = ref.listenManual(
        inboxSuggestionsProvider(doc), (previous, next) {});
    try {
      return await ref.read(inboxSuggestionsProvider(doc).future);
    } finally {
      sub.close();
    }
  }

  Future<void> _openEditSheet(Document doc) async {
    final server = ref.read(paperlessApiProvider);
    if (!await _authorize(doc)) return;
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _EditSheet(document: doc, server: server),
    );
  }
}

String _updateFailedText(AppLocalizations l10n, Object error) =>
    error is InboxServerChanged
        ? l10n.inboxServerChanged
        : l10n.commonFailedUpdate(friendlyApiMessage(error));

class _InboxCard extends ConsumerWidget {
  const _InboxCard({
    required this.document,
    this.onTap,
    this.onAccept,
    this.onEdit,
    this.dimmed = false,
    this.accepting = false,
  });

  final Document document;
  final VoidCallback? onTap;
  final VoidCallback? onAccept;
  final VoidCallback? onEdit;
  final bool dimmed;
  final bool accepting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final api = ref.watch(paperlessApiProvider);
    final locked = ref.watch(lockedDocumentIdsProvider).isLocked(document.id);
    final correspondents =
        ref.watch(correspondentsProvider).valueOrNull ?? {};

    final showSuggestions = !dimmed && !locked;
    final meta = locked
        ? ''
        : <String>[
            if (document.correspondent != null)
              correspondents[document.correspondent]?.name ?? '',
            if (document.created != null)
              MaterialLocalizations.of(context)
                  .formatMediumDate(document.created!),
          ].where((s) => s.isNotEmpty).join(' · ');

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.xl),
        side: BorderSide(
          color: accepting ? tokens.accentEmphasis : tokens.line,
          width: accepting ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Opacity(
          opacity: dimmed ? 0.55 : 1,
          child: CustomMultiChildLayout(
            delegate: _InboxCardLayout(),
            children: [
              LayoutId(
                id: _CardPart.thumbnail,
                child: ColoredBox(
                  color: tokens.paper,
                  child: locked
                      ? Icon(Icons.lock_outline, size: 56, color: tokens.inkSoft)
                      : CachedNetworkImage(
                          imageUrl: api.thumbnailUrl(document.id),
                          httpHeaders: {'Authorization': api.authToken},
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          errorWidget: (_, __, ___) => Icon(
                            Icons.description_outlined,
                            size: 56,
                            color: tokens.inkSoft,
                          ),
                        ),
                ),
              ),
              LayoutId(
                id: _CardPart.title,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(Spacing.lg, Spacing.md,
                      Spacing.lg, showSuggestions ? 0 : Spacing.sm),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        locked
                            ? context.l10n.commonLockedDocument
                            : document.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (meta.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(meta,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: tokens.inkSoft)),
                      ],
                      const SizedBox(height: Spacing.sm),
                    ],
                  ),
                ),
              ),
              if (showSuggestions)
                LayoutId(
                  id: _CardPart.suggestions,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                        Spacing.lg, 0, Spacing.lg, Spacing.sm),
                    child: _SuggestionChips(document: document),
                  ),
                ),
              if (!dimmed)
                LayoutId(
                  id: _CardPart.buttons,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                        Spacing.sm, 0, Spacing.sm, Spacing.sm),
                    child: Row(
                      children: [
                        TextButton.icon(
                          onPressed: onEdit,
                          icon: Icon(Icons.edit_outlined,
                              size: 18, color: tokens.stamp),
                          label: Text(context.l10n.inboxEdit),
                        ),
                        TextButton.icon(
                          onPressed: onTap,
                          icon:
                              const Icon(Icons.description_outlined, size: 18),
                          label: Text(context.l10n.commonDetails),
                        ),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: onAccept,
                            icon: const Icon(Icons.check, size: 18),
                            label: Text(context.l10n.inboxAccept),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _CardPart { thumbnail, title, suggestions, buttons }

/// Stacks the parts of a card from top to bottom. The buttons always stay on
/// the card, the suggestions get the height they need as far as there is room,
/// and the thumbnail takes what is left.
class _InboxCardLayout extends MultiChildLayoutDelegate {
  @override
  void performLayout(Size size) {
    final wide = BoxConstraints.tightFor(width: size.width);
    double height(_CardPart part, BoxConstraints constraints) =>
        hasChild(part) ? layoutChild(part, constraints).height : 0;

    final buttons = height(_CardPart.buttons, wide);
    final title = height(_CardPart.title, wide);
    final room = math.max(0.0, size.height - buttons - title);
    final suggestions =
        height(_CardPart.suggestions, wide.copyWith(maxHeight: room));
    final thumbnail = room - suggestions;

    layoutChild(_CardPart.thumbnail,
        BoxConstraints.tight(Size(size.width, thumbnail)));
    positionChild(_CardPart.thumbnail, Offset.zero);
    positionChild(_CardPart.title, Offset(0, thumbnail));
    if (hasChild(_CardPart.suggestions)) {
      positionChild(_CardPart.suggestions, Offset(0, thumbnail + title));
    }
    if (hasChild(_CardPart.buttons)) {
      positionChild(_CardPart.buttons, Offset(0, size.height - buttons));
    }
  }

  @override
  bool shouldRelayout(_InboxCardLayout oldDelegate) => false;
}

/// OCR-matched suggestions rendered as the signature stamp chips.
class _SuggestionChips extends ConsumerWidget {
  const _SuggestionChips({required this.document});

  final Document document;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final suggestionsAsync = ref.watch(inboxSuggestionsProvider(document));
    final tags = ref.watch(tagsProvider).valueOrNull ?? {};
    final correspondents = ref.watch(correspondentsProvider).valueOrNull ?? {};
    final docTypes = ref.watch(documentTypesProvider).valueOrNull ?? {};

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 76),
      child: suggestionsAsync.when(
        loading: () => Align(
          alignment: Alignment.centerLeft,
          heightFactor: 1,
          child: Text(context.l10n.inboxReading,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: tokens.inkSoft)),
        ),
        error: (_, __) => const SizedBox.shrink(),
        data: (s) {
          final chips = <(String, IconData)>[
            if (correspondents[s.correspondentId] case final correspondent?)
              (correspondent.name, Icons.person_outline),
            if (docTypes[s.documentTypeId] case final docType?)
              (docType.name, Icons.category_outlined),
            for (final id in s.tagIds.take(4))
              if (tags[id] case final tag?) (tag.name, Icons.sell_outlined),
          ].take(5);
          if (chips.isEmpty) {
            return Align(
              alignment: Alignment.centerLeft,
              heightFactor: 1,
              child: Text(context.l10n.inboxNoSuggestions,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: tokens.inkSoft)),
            );
          }
          return Align(
            alignment: Alignment.centerLeft,
            heightFactor: 1,
            // Read with the card, also the ones that need scrolling to be seen.
            child: Semantics(
              label: [for (final (name, _) in chips) name].join('\n'),
              excludeSemantics: true,
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: Spacing.xs,
                  runSpacing: Spacing.xs,
                  children: [
                    for (final (name, icon) in chips)
                      StampChip(label: name, icon: icon),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Edit sheet: quick assign plus remove-from-inbox — the swipe-left target
/// and the accessible alternative to gestures.
class _EditSheet extends ConsumerStatefulWidget {
  const _EditSheet({required this.document, required this.server});

  final Document document;

  /// Where [document] is.
  final PaperlessApi server;

  @override
  ConsumerState<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends ConsumerState<_EditSheet> {
  int? _correspondentId;
  int? _documentTypeId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _correspondentId = widget.document.correspondent;
    _documentTypeId = widget.document.documentType;
  }

  @override
  Widget build(BuildContext context) {
    final correspondents = ref.watch(correspondentsProvider).valueOrNull ?? {};
    final docTypes = ref.watch(documentTypesProvider).valueOrNull ?? {};

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            Spacing.lg, Spacing.lg, Spacing.lg,
            Spacing.lg + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                ref.watch(lockedDocumentIdsProvider).isLocked(widget.document.id)
                    ? context.l10n.commonLockedDocument
                    : widget.document.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: Spacing.lg),
            MetadataDropdown<Correspondent>(
              label: context.l10n.commonCorrespondent,
              value: correspondents[_correspondentId],
              items: correspondents.values.toList(),
              displayName: (c) => c.name,
              onChanged: (c) => setState(() => _correspondentId = c?.id),
            ),
            const SizedBox(height: Spacing.md),
            MetadataDropdown<DocumentType>(
              label: context.l10n.commonDocumentType,
              value: docTypes[_documentTypeId],
              items: docTypes.values.toList(),
              displayName: (dt) => dt.name,
              onChanged: (dt) => setState(() => _documentTypeId = dt?.id),
            ),
            const SizedBox(height: Spacing.lg),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(context.l10n.commonSave),
            ),
            TextButton.icon(
              onPressed: _saving ? null : _removeFromInbox,
              icon: const Icon(Icons.done_all, size: 18),
              label: Text(context.l10n.inboxRemove),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final api = stillOn(widget.server, ref.read);
      await api.updateDocument(widget.document.id, {
        'correspondent': _correspondentId,
        'document_type': _documentTypeId,
      });
      ref.invalidate(inboxNotifierProvider);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.inboxUpdated)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_updateFailedText(context.l10n, e))),
        );
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _removeFromInbox() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(inboxNotifierProvider.notifier)
          .removeFromInbox(widget.document, widget.server);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is InboxServerChanged
                  ? context.l10n.inboxServerChanged
                  : context.l10n.inboxRemoveFailed(friendlyApiMessage(e)),
            ),
          ),
        );
        setState(() => _saving = false);
      }
    }
  }
}

class _EmptyInbox extends ConsumerWidget {
  const _EmptyInbox({required this.inbox});

  final InboxState inbox;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = AppTokens.of(context);
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final hint = textTheme.bodyMedium?.copyWith(color: tokens.inkSoft);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StampChip(label: l10n.inboxStamp, rotated: true),
            const SizedBox(height: Spacing.lg),
            Text(l10n.inboxEmpty, style: textTheme.titleMedium),
            const SizedBox(height: Spacing.xs),
            Text(l10n.inboxHint, textAlign: TextAlign.center, style: hint),
            const SizedBox(height: Spacing.lg),
            TextButton.icon(
              onPressed: () => GoRouter.of(context).go('/scan'),
              icon: const Icon(Icons.document_scanner_outlined, size: 18),
              label: Text(l10n.inboxScan),
            ),
            if (inbox.hidesOlder) ...[
              const SizedBox(height: Spacing.lg),
              Text(_olderText(l10n, inbox),
                  textAlign: TextAlign.center, style: hint),
              TextButton(
                onPressed: () => _showAll(context, ref, inbox),
                child: Text(l10n.inboxShowAll),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StackSkeleton extends StatelessWidget {
  const _StackSkeleton();

  @override
  Widget build(BuildContext context) {
    final tokens = AppTokens.of(context);
    Widget bar(double w) => Container(
          height: 14,
          width: w,
          decoration: BoxDecoration(
            color: tokens.line,
            borderRadius: BorderRadius.circular(Radii.sm),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          Spacing.xl, Spacing.sm, Spacing.xl, Spacing.lg),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: tokens.paper,
                      borderRadius: BorderRadius.circular(Radii.md),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: Spacing.lg),
              bar(220),
              const SizedBox(height: Spacing.sm),
              bar(140),
              const SizedBox(height: Spacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off,
                size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: Spacing.lg),
            Text(context.l10n.inboxLoadFailed,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: Spacing.sm),
            Text(message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: Spacing.lg),
            FilledButton.tonal(onPressed: onRetry, child: Text(context.l10n.commonRetry)),
          ],
        ),
      ),
    );
  }
}
