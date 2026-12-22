part of '../paperless_api.dart';

mixin _StoragePathsApi on _PaperlessApiBase {
  // Storage Paths

  Future<PaginatedResponse<StoragePath>> getStoragePaths({
    int pageSize = 100,
  }) async {
    final response = await _dio.get('api/storage_paths/', queryParameters: {
      'page_size': pageSize,
    });
    return PaginatedResponse.fromJson(
      response.data as Map<String, dynamic>,
      (json) => StoragePath.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<StoragePath> createStoragePath(Map<String, dynamic> data) async {
    final response = await _dio.post('api/storage_paths/', data: data);
    return StoragePath.fromJson(response.data as Map<String, dynamic>);
  }

  Future<StoragePath> updateStoragePath(int id, Map<String, dynamic> data) async {
    final response = await _dio.patch('api/storage_paths/$id/', data: data);
    return StoragePath.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteStoragePath(int id) async {
    await _dio.delete('api/storage_paths/$id/');
  }
}
