part of '../paperless_api.dart';

mixin _SearchApi on _PaperlessApiBase {
  // Search Autocomplete

  Future<List<String>> searchAutocomplete(String term, {int limit = 10}) async {
    final response = await _dio.get('api/search/auto_complete/', queryParameters: {
      'term': term,
      'limit': limit,
    });
    final data = response.data;
    if (data is List) {
      return data.map((e) => e.toString()).toList();
    }
    return [];
  }
}
