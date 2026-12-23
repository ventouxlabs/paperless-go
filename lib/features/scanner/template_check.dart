import '../../core/api/paperless_api.dart';
import '../../core/models/api_response.dart';
import '../../core/models/document_template.dart';

/// A template with the ids the server no longer lists taken out, and what was
/// taken out.
typedef CheckedTemplate = ({
  DocumentTemplate template,
  bool droppedCorrespondent,
  bool droppedDocumentType,
  bool droppedStoragePath,
  int droppedTags,
});

/// Takes out of [template] the ids that the server's lists do not contain,
/// because an upload naming a deleted one is rejected as a whole.
///
/// The server is asked directly: the list providers fall back to the offline
/// cache, which cannot show that something was deleted. An id is kept whenever
/// its list cannot be read in full.
Future<CheckedTemplate> checkTemplate(
  DocumentTemplate template,
  PaperlessApi api, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  const all = 10000;
  Future<Set<int>?> ids<T>(
    bool needed,
    Future<PaginatedResponse<T>> Function() fetch,
    int Function(T) idOf,
  ) async {
    if (!needed) return null;
    try {
      final response = await fetch().timeout(timeout);
      if (response.next != null) return null;
      return {for (final item in response.results) idOf(item)};
    } catch (_) {
      // Offline, forbidden or unreadable: nothing is known to be missing.
      return null;
    }
  }

  final (correspondents, documentTypes, storagePaths, tags) = await (
    ids(
      template.correspondentId != null,
      () => api.getCorrespondents(pageSize: all),
      (c) => c.id,
    ),
    ids(
      template.documentTypeId != null,
      () => api.getDocumentTypes(pageSize: all),
      (d) => d.id,
    ),
    ids(
      template.storagePathId != null,
      () => api.getStoragePaths(pageSize: all),
      (s) => s.id,
    ),
    ids(
      template.tagIds.isNotEmpty,
      () => api.getTags(pageSize: all),
      (t) => t.id,
    ),
  ).wait;

  bool missing(int? id, Set<int>? known) =>
      id != null && known != null && !known.contains(id);
  final noCorrespondent = missing(template.correspondentId, correspondents);
  final noDocumentType = missing(template.documentTypeId, documentTypes);
  final noStoragePath = missing(template.storagePathId, storagePaths);
  final keptTags = [
    for (final id in template.tagIds)
      if (!missing(id, tags)) id,
  ];

  return (
    template: template.copyWith(
      correspondentId: noCorrespondent ? null : template.correspondentId,
      documentTypeId: noDocumentType ? null : template.documentTypeId,
      storagePathId: noStoragePath ? null : template.storagePathId,
      tagIds: keptTags,
    ),
    droppedCorrespondent: noCorrespondent,
    droppedDocumentType: noDocumentType,
    droppedStoragePath: noStoragePath,
    droppedTags: template.tagIds.length - keptTags.length,
  );
}
