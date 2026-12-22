part of '../paperless_api.dart';

mixin _ShareLinksApi on _PaperlessApiBase {
  // Share Links

  /// Get the share links of a document, newest first.
  ///
  /// The document's own endpoint lists all its unexpired links, but answers 403
  /// without permission to change the document. Such a user can still create
  /// links, so the ones they may see are then picked from `api/share_links/`,
  /// which cannot filter by document, and `complete` is false.
  Future<({List<Map<String, dynamic>> links, bool complete})> getShareLinks(
    int documentId,
  ) async {
    try {
      final response = await _dio.get('api/documents/$documentId/share_links/');
      return (
        links: (response.data as List<dynamic>).cast<Map<String, dynamic>>(),
        complete: true,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode != 403) rethrow;
    }
    final response = await _dio.get('api/share_links/', queryParameters: {
      'page_size': 10000,
      'ordering': '-created',
    });
    final results = (response.data as Map<String, dynamic>)['results'];
    return (
      links: [
        for (final link in (results as List<dynamic>)
            .cast<Map<String, dynamic>>())
          if (link['document'] == documentId) link,
      ],
      complete: false,
    );
  }

  /// Create a share link for a document.
  ///
  /// [expiration] is sent in UTC: the server reads a time without an offset in
  /// its own time zone. Null means the link does not expire.
  Future<Map<String, dynamic>> createShareLink({
    required int documentId,
    required ShareLinkFileVersion fileVersion,
    DateTime? expiration,
  }) async {
    final response = await _dio.post('api/share_links/', data: {
      'document': documentId,
      'file_version': fileVersion.name,
      if (expiration != null)
        'expiration': expiration.toUtc().toIso8601String(),
    });
    return response.data as Map<String, dynamic>;
  }

  /// Delete a share link.
  Future<void> deleteShareLink(int linkId) async {
    await _dio.delete('api/share_links/$linkId/');
  }
}
