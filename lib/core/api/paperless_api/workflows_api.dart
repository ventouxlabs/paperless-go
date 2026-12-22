part of '../paperless_api.dart';

mixin _WorkflowsApi on _PaperlessApiBase {
  // Workflows

  Future<List<Workflow>> getWorkflows() async {
    final response = await _dio.get('api/workflows/', queryParameters: {
      'page_size': 10000,
    });
    final data = response.data;
    final List results =
        data is Map ? (data['results'] as List? ?? []) : (data as List);
    return results
        .map((e) => Workflow.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Workflow> toggleWorkflow(int id, {required bool enabled}) async {
    final response = await _dio.patch('api/workflows/$id/', data: {
      'enabled': enabled,
    });
    return Workflow.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteWorkflow(int id) async {
    await _dio.delete('api/workflows/$id/');
  }
}
