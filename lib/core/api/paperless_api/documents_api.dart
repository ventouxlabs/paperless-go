part of '../paperless_api.dart';

mixin _DocumentsApi on _PaperlessApiBase {
  // Documents

  Future<PaginatedResponse<Document>> getDocuments({
    int page = 1,
    int pageSize = 25,
    String? query,
    String ordering = '-created',
    bool? isInInbox,
    List<int>? tagIds,
    int? correspondentId,
    int? documentTypeId,
    int? moreLikeId,
    bool truncateContent = true,
    DateTime? createdDateFrom,
    DateTime? createdDateTo,
    DateTime? addedAfter,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'page_size': pageSize,
      'ordering': ordering,
      'truncate_content': truncateContent,
    };
    if (query != null && query.isNotEmpty) params['query'] = query;
    if (isInInbox != null) params['is_in_inbox'] = isInInbox;
    if (moreLikeId != null) params['more_like_id'] = moreLikeId;
    if (tagIds != null && tagIds.isNotEmpty) {
      params['tags__id__all'] = tagIds;
    }
    if (correspondentId != null) params['correspondent__id'] = correspondentId;
    if (documentTypeId != null) params['document_type__id'] = documentTypeId;
    if (createdDateFrom != null) {
      params['created__date__gte'] =
          createdDateFrom.toIso8601String().split('T').first;
    }
    if (createdDateTo != null) {
      params['created__date__lte'] =
          createdDateTo.toIso8601String().split('T').first;
    }
    if (addedAfter != null) {
      params['added__gt'] = addedAfter.toUtc().toIso8601String();
    }

    final response = await _dio.get('api/documents/', queryParameters: params);
    return PaginatedResponse.fromJson(
      response.data as Map<String, dynamic>,
      (json) => Document.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<Document> getDocument(int id) async {
    final response = await _dio.get('api/documents/$id/');
    final data = response.data;
    // A captive portal or an access proxy can answer 200 with an HTML page;
    // callers catch DioException, not a cast's TypeError.
    if (data is! Map<String, dynamic>) {
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
        message: 'document: expected a JSON object',
      );
    }
    return Document.fromJson(data);
  }

  Future<Document> updateDocument(int id, Map<String, dynamic> data) async {
    final response = await _dio.patch('api/documents/$id/', data: data);
    return Document.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteDocument(int id) async {
    await _dio.delete('api/documents/$id/');
  }

  // Download

  /// Download document [id] to the path [pathFor] builds from the file
  /// extension the response calls for.
  ///
  /// The endpoint serves the archived PDF only when there is one; otherwise
  /// it serves the original (text, image, …) as-is, so the extension comes
  /// from the response headers, then [originalFileName] (#43).
  Future<File> downloadDocumentTyped(
    int id,
    String Function(String extension) pathFor, {
    String? originalFileName,
  }) async {
    String? path;
    await _dio.download(
      'api/documents/$id/download/',
      // Must not throw: an exception here escapes before Dio has consumed or
      // cancelled the response stream. `.first` rather than Headers.value(),
      // which throws when a header is repeated.
      (Headers headers) => path = pathFor(
        downloadExtension(
          contentDisposition: headers['content-disposition']?.first,
          contentType: headers[Headers.contentTypeHeader]?.first,
          originalFileName: originalFileName,
        ),
      ),
      options: Options(receiveTimeout: const Duration(minutes: 5)),
    );
    final written = path;
    if (written == null) {
      throw StateError('Download of document $id finished without a path');
    }
    // The type can change (an original archived later), so a copy under the
    // old extension would otherwise linger in the cache.
    await deleteOtherTypeVariants(written);
    return File(written);
  }

  /// Build the preview URL for a document PDF.
  String previewUrl(int documentId) {
    final base = _dio.options.baseUrl;
    return '${base}api/documents/$documentId/preview/';
  }

  Future<void> bulkEdit({
    required List<int> documents,
    required String method,
    Map<String, dynamic>? parameters,
  }) async {
    await _dio.post('api/documents/bulk_edit/', data: {
      'documents': documents,
      'method': method,
      if (parameters != null) 'parameters': parameters,
    });
  }

  /// Build the thumbnail URL for a document.
  String thumbnailUrl(int documentId) {
    final base = _dio.options.baseUrl;
    return '${base}api/documents/$documentId/thumb/';
  }

  // Upload

  /// Upload a document via multipart POST.
  /// Returns the task UUID for polling consumption status.
  Future<String> uploadDocument({
    required String filePath,
    required String filename,
    String? title,
    int? correspondent,
    int? documentType,
    int? storagePath,
    List<int>? tags,
    DateTime? created,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    final formMap = <String, dynamic>{
      'document': await MultipartFile.fromFile(filePath, filename: filename),
      if (title != null && title.isNotEmpty) 'title': title,
      if (correspondent != null) 'correspondent': correspondent,
      if (documentType != null) 'document_type': documentType,
      if (storagePath != null) 'storage_path': storagePath,
      if (created != null) 'created': created.toIso8601String().split('T').first,
    };
    final formData = FormData.fromMap(formMap);
    // Add tags as separate entries so Dio sends repeated 'tags' fields
    if (tags != null) {
      for (final tag in tags) {
        formData.fields.add(MapEntry('tags', tag.toString()));
      }
    }

    final response = await _dio.post(
      'api/documents/post_document/',
      data: formData,
      onSendProgress: onSendProgress,
      options: Options(
        sendTimeout: const Duration(minutes: 5),
        receiveTimeout: const Duration(minutes: 5),
      ),
    );

    // Response is a task UUID string (e.g., "abc-123-...")
    final taskId = response.data.toString().replaceAll('"', '').trim();
    return taskId;
  }

  /// Re-run OCR on documents.
  ///
  /// Uses bulk_edit `reprocess` — 'redo_ocr' is not an accepted choice on
  /// Paperless-ngx 2.20 or 3.x. Like `delete`, `reprocess` is a legacy
  /// method upstream will drop with API v9 (replacement
  /// `/api/documents/reprocess/` is 3.x-only).
  Future<void> reprocessDocuments(List<int> documentIds) async {
    await bulkEdit(
      documents: documentIds,
      method: 'reprocess',
    );
  }
}
