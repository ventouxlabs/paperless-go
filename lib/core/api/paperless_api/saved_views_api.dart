part of '../paperless_api.dart';

mixin _SavedViewsApi on _PaperlessApiBase {
  // Saved Views

  Future<PaginatedResponse<SavedView>> getSavedViews({int pageSize = 100}) async {
    final response = await _dio.get('api/saved_views/', queryParameters: {
      'page_size': pageSize,
    });
    return PaginatedResponse.fromJson(
      response.data as Map<String, dynamic>,
      (json) => SavedView.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<SavedView> createSavedView({
    required String name,
    required List<FilterRule> filterRules,
    required String sortField,
    required bool sortReverse,
    bool showOnDashboard = false,
    bool showInSidebar = false,
  }) async {
    final response = await _dio.post('api/saved_views/', data: {
      'name': name,
      'filter_rules': filterRules.map((r) => r.toJson()).toList(),
      'sort_field': sortField,
      'sort_reverse': sortReverse,
      'show_on_dashboard': showOnDashboard,
      'show_in_sidebar': showInSidebar,
    });
    return SavedView.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteSavedView(int id) async {
    await _dio.delete('api/saved_views/$id/');
  }

  Future<SavedView> updateSavedView(
    int id, {
    String? name,
    bool? showOnDashboard,
    bool? showInSidebar,
  }) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (showOnDashboard != null) data['show_on_dashboard'] = showOnDashboard;
    if (showInSidebar != null) data['show_in_sidebar'] = showInSidebar;
    if (data.isEmpty) throw ArgumentError('At least one field must be provided to updateSavedView');
    final response = await _dio.patch('api/saved_views/$id/', data: data);
    return SavedView.fromJson(response.data as Map<String, dynamic>);
  }
}
