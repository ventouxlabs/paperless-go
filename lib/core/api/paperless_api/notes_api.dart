part of '../paperless_api.dart';

mixin _NotesApi on _PaperlessApiBase {
  // Notes

  Future<List<Note>> getNotes(int documentId) async {
    final response = await _dio.get('api/documents/$documentId/notes/');
    final list = response.data as List<dynamic>;
    return list.map((e) => Note.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<Note>> addNote(int documentId, String note) async {
    final response = await _dio.post(
      'api/documents/$documentId/notes/',
      data: {'note': note},
    );
    final list = response.data as List<dynamic>;
    return list.map((e) => Note.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> deleteNote(int documentId, int noteId) async {
    await _dio.delete('api/documents/$documentId/notes/$noteId/');
  }
}
