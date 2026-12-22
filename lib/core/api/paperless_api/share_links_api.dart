part of '../paperless_api.dart';

mixin _ShareLinksApi on _PaperlessApiBase {
  // Share Links

  /// Get share links for a document.
  Future<List<Map<String, dynamic>>> getShareLinks(int documentId) async {
    final response = await _dio.get('api/share_links/', queryParameters: {
      'document': documentId,
    });
    final data = response.data;
    if (data is Map<String, dynamic> && data.containsKey('results')) {
      return (data['results'] as List<dynamic>).cast<Map<String, dynamic>>();
    }
    if (data is List) {
      return data.cast<Map<String, dynamic>>();
    }
    return [];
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
