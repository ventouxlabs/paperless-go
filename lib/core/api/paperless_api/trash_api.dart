part of '../paperless_api.dart';

mixin _TrashApi on _DocumentsApi {
  // Trash

  /// Get trashed documents via the real trash endpoint (since ngx 2.10).
  ///
  /// There is no `is_in_trash` filter on `/api/documents/` — DRF ignores
  /// unknown filters, so that endpoint always returns live documents.
  /// `/api/trash/` has no ordering backend, so `ordering` /
  /// `truncate_content` are not supported here.
  Future<PaginatedResponse<Document>> getTrashedDocuments({
    int page = 1,
    int pageSize = 25,
  }) async {
    final response = await _dio.get('api/trash/', queryParameters: {
      'page': page,
      'page_size': pageSize,
    });
    return PaginatedResponse.fromJson(
      response.data as Map<String, dynamic>,
      (json) => Document.fromJson(json as Map<String, dynamic>),
    );
  }

  /// Restore documents from trash via the real trash endpoint.
  Future<void> restoreFromTrash(List<int> documentIds) async {
    await _dio.post('api/trash/', data: {
      'documents': documentIds,
      'action': 'restore',
    });
  }

  /// Permanently delete documents from trash via the real trash endpoint.
  ///
  /// This is not reversible.
  Future<void> emptyTrash(List<int> documentIds) async {
    await _dio.post('api/trash/', data: {
      'documents': documentIds,
      'action': 'empty',
    });
  }

  /// Move documents to trash (soft delete).
  ///
  /// Uses the legacy bulk_edit `delete` method, not `trash` — Paperless-ngx
  /// never accepted 'trash' as a bulk_edit method. `delete` is a legacy
  /// method (accepted at the API version this app sends, version 9) that
  /// upstream soft-deletes into the trash; it will be dropped once API v9
  /// is retired, and its replacement `/api/documents/delete/` only exists
  /// on Paperless-ngx 3.x. `delete` is the one call that works across both
  /// 2.x and 3.x.
  Future<void> trashDocuments(List<int> documentIds) async {
    await bulkEdit(
      documents: documentIds,
      method: 'delete',
    );
  }
}
