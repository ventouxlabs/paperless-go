import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../core/api/api_providers.dart';
import '../../core/api/paperless_api.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/models/document.dart';
import '../../core/api/api_error_mapper.dart';
import '../scanner/processing/metadata_matcher.dart';
import 'inbox_start.dart';

part 'inbox_notifier.g.dart';

class InboxState {
  final List<Document> documents;
  final int totalCount;
  final bool isLoadingMore;
  final bool hasMore;
  final String? loadMoreError;

  /// Which documents are listed, and for which server.
  final InboxStart start;

  /// How many documents [start] hides, or null if that is not known.
  final int? olderCount;

  bool get hidesOlder => start.since != null && olderCount != 0;

  /// Whether to offer to start fresh before showing the documents.
  final bool offerStartFresh;

  /// Whether nothing is listed although the server may have more.
  bool get isUnsettled => documents.isEmpty && hasMore;

  /// Whether to load more now. Not after a failure: the next filing, a refresh
  /// or Retry tries again.
  bool get runsLow =>
      hasMore && !isLoadingMore && loadMoreError == null && documents.length < 5;

  const InboxState({
    this.documents = const [],
    this.totalCount = 0,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.loadMoreError,
    this.start = const InboxStart(),
    this.olderCount,
    this.offerStartFresh = false,
  });

  InboxState copyWith({
    List<Document>? documents,
    int? totalCount,
    bool? isLoadingMore,
    bool? hasMore,
    String? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return InboxState(
      documents: documents ?? this.documents,
      totalCount: totalCount ?? this.totalCount,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      loadMoreError:
          clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
      start: start,
      olderCount: olderCount,
      offerStartFresh: offerStartFresh,
    );
  }
}

/// The user has moved to another server, where the same document id is another
/// document, or has signed out.
class InboxServerChanged implements Exception {
  const InboxServerChanged();
}

/// The client to write with to a document that was on [server]. Throws
/// [InboxServerChanged] if that is not the server open now.
PaperlessApi stillOn(
  PaperlessApi server,
  T Function<T>(ProviderListenable<T> provider) read,
) {
  try {
    final open = read(paperlessApiProvider);
    if (open.baseUrl == server.baseUrl) return open;
  } on NotAuthenticatedException {
    // Signed out.
  }
  throw const InboxServerChanged();
}

/// Reverts a document filed on [server] to [previous] (from
/// [InboxNotifier.acceptSuggestions]) and reloads the inbox so it reappears.
///
/// Not a method of the notifier, which is gone once the user leaves the inbox.
Future<void> undoAccept(
  ProviderContainer container,
  PaperlessApi server,
  int documentId,
  Map<String, dynamic> previous,
) async {
  await stillOn(server, container.read).updateDocument(documentId, previous);
  container.invalidate(inboxNotifierProvider);
}

@riverpod
class InboxNotifier extends _$InboxNotifier {
  static const _pageSize = 25;

  /// More than this to sort, and the app offers to start fresh.
  static const offerAbove = 50;

  @override
  Future<InboxState> build() async {
    _page = null;
    final api = ref.watch(paperlessApiProvider);
    return _load(api, await ref.watch(inboxStartProvider.future));
  }

  Future<InboxState> _load(PaperlessApi api, InboxStart start) async {
    final since = start.since;
    final filedBefore = _filed.length;
    final counting = since == null ? null : _countAll(api);
    final response = await api.getDocuments(
      isInInbox: true,
      pageSize: _pageSize,
      ordering: '-added',
      addedAfter: since,
    );
    final total = await counting;
    final documents = _unfiled(response.results, filedBefore);
    return InboxState(
      documents: documents,
      totalCount: response.count - (response.results.length - documents.length),
      hasMore: response.next != null,
      start: start,
      olderCount:
          total == null ? null : (total - response.count).clamp(0, total),
      offerStartFresh: !start.answered && response.count > offerAbove,
    );
  }

  /// Only says how many are hidden, so it may not fail, nor hold up the
  /// list for long.
  Future<int?> _countAll(PaperlessApi api) async {
    try {
      final all = await api
          .getDocuments(isInInbox: true, pageSize: 1)
          .timeout(const Duration(seconds: 5));
      return all.count;
    } on Exception {
      return null;
    }
  }

  /// Hides the documents of [inbox] and shows only those added later.
  /// Returns false if the choice could not be saved.
  Future<bool> startFresh(InboxState inbox) async {
    // The server's own time of the newest one: the phone's clock may be off,
    // and a document that arrived since this list loaded stays visible.
    DateTime? newest;
    for (final added in inbox.documents.map((d) => d.added).nonNulls) {
      if (newest == null || added.isAfter(newest)) newest = added;
    }
    return ref.read(inboxStartProvider.notifier).set(
          InboxStart(
            serverUrl: inbox.start.serverUrl,
            since: newest ?? DateTime.now(),
            answered: true,
          ),
        );
  }

  /// The page being loaded; replacing the whole list calls it off.
  Object? _page;

  /// Every document filed so far, oldest first.
  final List<int> _filed = [];

  /// [found] without what was filed since [_filed] had [filedBefore] entries:
  /// the server may have answered before it filed them.
  List<Document> _unfiled(List<Document> found, int filedBefore) {
    final filed = _filed.skip(filedBefore).toSet();
    return found.where((d) => !filed.contains(d.id)).toList();
  }

  /// Adds the next documents behind those listed.
  ///
  /// Always asks from the top, for one page more than is listed. What was filed
  /// has left the server's list, so that holds those still listed here and the
  /// ones after them, while a second page would skip as many as were filed.
  Future<void> loadMore() async {
    final before = state.valueOrNull;
    if (state.isLoading ||
        state.hasError ||
        before == null ||
        before.isLoadingMore ||
        !before.hasMore) {
      return;
    }

    final page = _page = Object();
    final filedBefore = _filed.length;
    state = AsyncData(
      before.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    // The list as it is when the answer comes: documents may have been filed
    // meanwhile. Null if it was replaced, or is about to be.
    InboxState? listed() {
      final now = state;
      if (now.isLoading || now.hasError || !identical(_page, page)) return null;
      final inbox = now.valueOrNull;
      return inbox != null && inbox.isLoadingMore ? inbox : null;
    }

    try {
      final response = await ref.read(paperlessApiProvider).getDocuments(
            isInInbox: true,
            pageSize: before.documents.length + _pageSize,
            ordering: '-added',
            addedAfter: before.start.since,
          );
      final inbox = listed();
      if (inbox == null) return;

      final results = response.results;
      final onPage = {for (final d in results) d.id};
      // One that belongs on this page but is not there was sorted elsewhere,
      // unless it is being filed from here: then the filing takes it off.
      bool goneFromServer(Document d) {
        if (onPage.contains(d.id) || _removing.contains(d.id)) return false;
        final added = d.added;
        final last = results.lastOrNull?.added;
        return response.next == null ||
            (added != null && last != null && added.isAfter(last));
      }

      final kept = [
        for (final d in inbox.documents)
          if (!goneFromServer(d)) d,
      ];
      final unfiled = _unfiled(results, filedBefore);
      final known = {for (final d in kept) d.id};
      final added = [
        for (final d in unfiled)
          if (known.add(d.id)) d,
      ];
      // Filed on the server but still listed; the end of the filing counts it.
      final beingFiled = kept
          .where((d) => _removing.contains(d.id) && !onPage.contains(d.id))
          .length;
      state = AsyncData(inbox.copyWith(
        documents: [...kept, ...added],
        totalCount:
            response.count - (results.length - unfiled.length) + beingFiled,
        isLoadingMore: false,
        // An answer with nothing new must not be asked for again and again.
        hasMore: response.next != null &&
            (added.isNotEmpty || unfiled.length < results.length),
      ));
    } catch (e) {
      final inbox = listed();
      if (inbox == null) return;
      state = AsyncData(inbox.copyWith(
        isLoadingMore: false,
        loadMoreError: friendlyApiMessage(e),
      ));
    }
  }

  /// Whether an answer asked for when the state was [shown] is out of date.
  /// While reloading and after a failed load, as in a server switch, the old
  /// value is still there, but its documents are not the new server's.
  bool _changedSince(InboxState shown) =>
      state.isLoading ||
      state.hasError ||
      !identical(state.valueOrNull, shown);

  /// Asks the server for new documents while the current ones stay on screen.
  /// Throws, with nothing changed, if that fails.
  ///
  /// With [keepFirst] the first document stays first, so the card someone is
  /// about to act on is not replaced under their finger.
  Future<void> refresh({bool keepFirst = false}) async {
    final before = state.valueOrNull;
    // A load under way brings what is new. After a failed one nothing is on
    // screen. In both cases [before] may be of the server just left.
    if (state.isLoading || state.hasError || before == null) {
      if (!state.isLoading) ref.invalidateSelf();
      await future;
      return;
    }
    var loaded = await _load(ref.read(paperlessApiProvider), before.start);
    // Something was filed, loaded or switched meanwhile, so this answer may be
    // out of date. identical() relies on
    // AsyncData(x).valueOrNull returning the same instance; do NOT weaken to
    // == (a refresh may yield an equal state and the guard would not fire).
    if (_changedSince(before)) return;
    final first = before.documents.firstOrNull?.id;
    final index = loaded.documents.indexWhere((d) => d.id == first);
    if (keepFirst && index > 0) {
      loaded = loaded.copyWith(documents: [
        loaded.documents[index],
        ...loaded.documents.take(index),
        ...loaded.documents.skip(index + 1),
      ]);
    }
    state = AsyncData(loaded);
  }

  /// Document ids with a remove-from-inbox in flight. Guards against the swipe
  /// gesture and the actions menu both firing for the same document, which would
  /// issue a redundant API write and decrement totalCount twice.
  final Set<int> _removing = {};

  /// Takes a document filed through [api] off the list, unless the list is
  /// being replaced by another server's.
  void _drop(int documentId, PaperlessApi api) {
    final current = state.valueOrNull;
    if (!identical(api, ref.read(paperlessApiProvider))) return;
    _filed.add(documentId);
    if (current == null || !current.documents.any((d) => d.id == documentId)) {
      return;
    }
    final rest = current.documents.where((d) => d.id != documentId).toList();
    state = AsyncData(current.copyWith(
      documents: rest,
      totalCount: (current.totalCount - 1).clamp(0, current.totalCount),
      // Others may have arrived: only the server knows that nothing is left.
      hasMore: rest.isEmpty || current.hasMore,
      clearLoadMoreError: true,
    ));
  }

  /// Accept OCR/match suggestions for [doc]: applies suggested tags,
  /// correspondent, and document type in a single update that also strips the
  /// inbox tags (so accepting files the document out of the inbox).
  ///
  /// [server] is the one [doc] was shown from; if the user has left it, this
  /// throws [InboxServerChanged] and writes nothing.
  ///
  /// Returns the document's previous values for those fields so the caller
  /// can offer Undo via [undoAccept]. Throws on API failure. A concurrent
  /// accept/remove in flight for the same document is a no-op returning null.
  Future<Map<String, dynamic>?> acceptSuggestions(
    Document doc,
    MetadataSuggestions suggestions,
    PaperlessApi server,
  ) async {
    if (!_removing.add(doc.id)) return null;
    try {
      final tagsMap = await ref.read(tagsProvider.future);
      final api = stillOn(server, ref.read);
      final inboxTagIds =
          tagsMap.values.where((t) => t.isInboxTag).map((t) => t.id).toSet();

      final newTags = <int>{
        ...doc.tags.where((id) => !inboxTagIds.contains(id)),
        ...suggestions.tagIds,
      }.toList();

      final previous = <String, dynamic>{
        'tags': doc.tags,
        'correspondent': doc.correspondent,
        'document_type': doc.documentType,
      };

      final data = <String, dynamic>{'tags': newTags};
      if (suggestions.correspondentId != null && doc.correspondent == null) {
        data['correspondent'] = suggestions.correspondentId;
      }
      if (suggestions.documentTypeId != null && doc.documentType == null) {
        data['document_type'] = suggestions.documentTypeId;
      }

      await api.updateDocument(doc.id, data);

      _drop(doc.id, api);
      return previous;
    } finally {
      _removing.remove(doc.id);
    }
  }

  /// Remove a document from inbox by removing inbox tags.
  /// Throws on API failure so the caller can handle rollback. A concurrent
  /// remove already in flight for the same document is a no-op. For [server]
  /// see [acceptSuggestions].
  Future<void> removeFromInbox(Document doc, PaperlessApi server) async {
    if (!_removing.add(doc.id)) return;
    try {
      final tagsMap = await ref.read(tagsProvider.future);
      final api = stillOn(server, ref.read);
      final inboxTagIds = tagsMap.values
          .where((t) => t.isInboxTag)
          .map((t) => t.id)
          .toSet();
      final newTags =
          doc.tags.where((id) => !inboxTagIds.contains(id)).toList();

      // API call first — if it fails, exception propagates to caller
      await api.updateDocument(doc.id, {'tags': newTags});

      // Only update local state on success
      _drop(doc.id, api);
    } finally {
      _removing.remove(doc.id);
    }
  }
}
