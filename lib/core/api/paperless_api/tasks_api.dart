part of '../paperless_api.dart';

mixin _TasksApi on _PaperlessApiBase {
  // Task polling

  /// Poll a consumption task's status.
  /// Returns a map with 'status' key: 'PENDING', 'STARTED', 'SUCCESS', 'FAILURE'.
  Future<Map<String, dynamic>> getTaskStatus(String taskId) async {
    final response = await _dio.get(
      'api/tasks/',
      queryParameters: {'task_id': taskId},
    );
    final tasks = response.data as List<dynamic>;
    if (tasks.isEmpty) {
      return {'status': 'PENDING'};
    }
    return tasks.first as Map<String, dynamic>;
  }
}
