import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../core/api/api_providers.dart';
import '../../core/api/paperless_api.dart';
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
  final int currentPage;
  final String? loadMoreError;

  /// Which documents are listed, and for which server.
  final InboxStart start;

  /// How many documents [start] hides, or null if that is not known.
  final int? olderCount;

  bool get hidesOlder => start.since != null && olderCount != 0;

  /// Whether to offer to start fresh before showing the documents.
  final bool offerStartFresh;

  const InboxState({
    this.documents = const [],
    this.totalCount = 0,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.currentPage = 1,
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
    int? currentPage,
    String? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return InboxState(
      documents: documents ?? this.documents,
      totalCount: totalCount ?? this.totalCount,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      loadMoreError:
          clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
      start: start,
      olderCount: olderCount,
      offerStartFresh: offerStartFresh,
    );
  }
}

@riverpod
class InboxNotifier extends _$InboxNotifier {
  static const _pageSize = 25;

  /// More than this to sort, and the app offers to start fresh.
  static const offerAbove = 50;

  @override
  Future<InboxState> build() async {
    final api = ref.watch(paperlessApiProvider);
    return _load(api, await ref.watch(inboxStartProvider.future));
  }

  Future<InboxState> _load(PaperlessApi api, InboxStart start) async {
    final since = start.since;
    final counting = since == null ? null : _countAll(api);
    final response = await api.getDocuments(
      isInInbox: true,
      pageSize: _pageSize,
      ordering: '-added',
      addedAfter: since,
    );
    final total = await counting;
    return InboxState(
      documents: response.results,
      totalCount: response.count,
      hasMore: response.next != null,
      currentPage: 1,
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

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    final loadingState = current.copyWith(isLoadingMore: true);
    state = AsyncData(loadingState);

    try {
      final api = ref.read(paperlessApiProvider);
      final nextPage = current.currentPage + 1;
      final response = await api.getDocuments(
        isInInbox: true,
        pageSize: _pageSize,
        page: nextPage,
        ordering: '-added',
        addedAfter: current.start.since,
      );

      // A concurrent refresh replaced the list while this page was in flight —
      // discard the stale page instead of appending to a fresh list.
      // identical() relies on AsyncData(x).valueOrNull returning the same
      // instance; do NOT weaken to == (a refresh yields an equal-by-value state
      // and the guard would stop firing).
      if (_changedSince(loadingState)) return;
      state = AsyncData(loadingState.copyWith(
        documents: [...loadingState.documents, ...response.results],
        isLoadingMore: false,
        hasMore: response.next != null,
        currentPage: nextPage,
      ));
    } catch (e) {
      if (_changedSince(loadingState)) return;
      state = AsyncData(loadingState.copyWith(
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
    // out of date. See the note in [loadMore] on identical().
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
    if (current == null ||
        !identical(api, ref.read(paperlessApiProvider)) ||
        !current.documents.any((d) => d.id == documentId)) {
      return;
    }
    state = AsyncData(current.copyWith(
      documents: current.documents.where((d) => d.id != documentId).toList(),
      totalCount: (current.totalCount - 1).clamp(0, current.totalCount),
      // A page on its way no longer fits this list and will be ignored.
      isLoadingMore: false,
    ));
  }

  /// Accept OCR/match suggestions for [doc]: applies suggested tags,
  /// correspondent, and document type in a single update that also strips the
  /// inbox tags (so accepting files the document out of the inbox).
  ///
  /// Returns the document's previous values for those fields so the caller
  /// can offer Undo via [undoAccept]. Throws on API failure. A concurrent
  /// accept/remove in flight for the same document is a no-op returning null.
  Future<Map<String, dynamic>?> acceptSuggestions(
    Document doc,
    MetadataSuggestions suggestions,
  ) async {
    if (!_removing.add(doc.id)) return null;
    try {
      final api = ref.read(paperlessApiProvider);
      final tagsMap = await ref.read(tagsProvider.future);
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

  /// Revert a previously accepted document to [previous] (from
  /// [acceptSuggestions]) and reload the inbox so it reappears.
  Future<void> undoAccept(int documentId, Map<String, dynamic> previous) async {
    final api = ref.read(paperlessApiProvider);
    await api.updateDocument(documentId, previous);
    ref.invalidateSelf();
  }

  /// Remove a document from inbox by removing inbox tags.
  /// Throws on API failure so the caller can handle rollback. A concurrent
  /// remove already in flight for the same document is a no-op.
  Future<void> removeFromInbox(Document doc) async {
    if (!_removing.add(doc.id)) return;
    try {
      final api = ref.read(paperlessApiProvider);
      final tagsMap = await ref.read(tagsProvider.future);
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
