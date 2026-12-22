part of '../paperless_api.dart';

mixin _DocumentTypesApi on _PaperlessApiBase {
  // Document Types

  Future<PaginatedResponse<DocumentType>> getDocumentTypes({
    int pageSize = 100,
  }) async {
    final response = await _dio.get('api/document_types/', queryParameters: {
      'page_size': pageSize,
    });
    return PaginatedResponse.fromJson(
      response.data as Map<String, dynamic>,
      (json) => DocumentType.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<DocumentType> createDocumentType(Map<String, dynamic> data) async {
    final response = await _dio.post('api/document_types/', data: data);
    return DocumentType.fromJson(response.data as Map<String, dynamic>);
  }

  Future<DocumentType> updateDocumentType(int id, Map<String, dynamic> data) async {
    final response = await _dio.patch('api/document_types/$id/', data: data);
    return DocumentType.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteDocumentType(int id) async {
    await _dio.delete('api/document_types/$id/');
  }
}
