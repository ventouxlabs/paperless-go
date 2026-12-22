part of '../paperless_api.dart';

mixin _ShareLinksApi on _PaperlessApiBase {
  // Share Links

  /// Get the unexpired share links of a document.
  ///
  /// `api/share_links/` cannot filter by document: it returns every link the
  /// user may see. This endpoint answers 403 without permission to change the
  /// document.
  Future<List<Map<String, dynamic>>> getShareLinks(int documentId) async {
    final response = await _dio.get('api/documents/$documentId/share_links/');
    return (response.data as List<dynamic>).cast<Map<String, dynamic>>();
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
