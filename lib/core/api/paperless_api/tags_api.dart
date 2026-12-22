part of '../paperless_api.dart';

mixin _TagsApi on _PaperlessApiBase {
  // Tags

  Future<PaginatedResponse<Tag>> getTags({int pageSize = 100}) async {
    final response = await _dio.get('api/tags/', queryParameters: {
      'page_size': pageSize,
    });
    return PaginatedResponse.fromJson(
      response.data as Map<String, dynamic>,
      (json) => Tag.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<Tag> createTag(Map<String, dynamic> data) async {
    final response = await _dio.post('api/tags/', data: data);
    return Tag.fromJson(response.data as Map<String, dynamic>);
  }

  Future<Tag> updateTag(int id, Map<String, dynamic> data) async {
    final response = await _dio.patch('api/tags/$id/', data: data);
    return Tag.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteTag(int id) async {
    await _dio.delete('api/tags/$id/');
  }
}
