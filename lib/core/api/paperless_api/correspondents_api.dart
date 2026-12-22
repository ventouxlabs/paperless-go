part of '../paperless_api.dart';

mixin _CorrespondentsApi on _PaperlessApiBase {
  // Correspondents

  Future<PaginatedResponse<Correspondent>> getCorrespondents({
    int pageSize = 100,
  }) async {
    final response = await _dio.get('api/correspondents/', queryParameters: {
      'page_size': pageSize,
    });
    return PaginatedResponse.fromJson(
      response.data as Map<String, dynamic>,
      (json) => Correspondent.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<Correspondent> createCorrespondent(Map<String, dynamic> data) async {
    final response = await _dio.post('api/correspondents/', data: data);
    return Correspondent.fromJson(response.data as Map<String, dynamic>);
  }

  Future<Correspondent> updateCorrespondent(int id, Map<String, dynamic> data) async {
    final response = await _dio.patch('api/correspondents/$id/', data: data);
    return Correspondent.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteCorrespondent(int id) async {
    await _dio.delete('api/correspondents/$id/');
  }
}
