import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../core/api/api_providers.dart';
import '../../core/models/document.dart';
import '../../core/models/note.dart';
import '../../core/services/export_destination_service.dart';
import '../../core/services/export_temp_files.dart';

part 'document_detail_notifier.g.dart';

@riverpod
class DocumentDetail extends _$DocumentDetail {
  @override
  Future<Document> build(int id) async {
    final api = ref.watch(paperlessApiProvider);
    return api.getDocument(id);
  }

  Future<void> updateField(Map<String, dynamic> data) async {
    final previous = state;
    try {
      final api = ref.read(paperlessApiProvider);
      final updated = await api.updateDocument(id, data);
      // Paperless's PATCH reply omits user_can_change (3.2.1): keep what the
      // GET said rather than turning "can change" into "unknown".
      state = AsyncData(updated.copyWith(
        userCanChange:
            updated.userCanChange ?? previous.valueOrNull?.userCanChange,
      ));
    } catch (e) {
      state = previous;
      rethrow;
    }
  }

  Future<void> setTags(List<int> tagIds) async {
    await updateField({'tags': tagIds});
  }

  Future<void> addTag(int tagId) async {
    final doc = state.valueOrNull;
    if (doc == null) return;
    if (doc.tags.contains(tagId)) return;
    await setTags([...doc.tags, tagId]);
  }

  Future<void> removeTag(int tagId) async {
    final doc = state.valueOrNull;
    if (doc == null) return;
    await setTags(doc.tags.where((id) => id != tagId).toList());
  }
}

@riverpod
class DocumentNotes extends _$DocumentNotes {
  @override
  Future<List<Note>> build(int documentId) async {
    final api = ref.watch(paperlessApiProvider);
    return api.getNotes(documentId);
  }

  Future<void> addNote(String text) async {
    try {
      final api = ref.read(paperlessApiProvider);
      await api.addNote(documentId, text);
      ref.invalidateSelf();
    } catch (_) {
      rethrow;
    }
  }

  Future<void> deleteNote(int noteId) async {
    try {
      final api = ref.read(paperlessApiProvider);
      await api.deleteNote(documentId, noteId);
      ref.invalidateSelf();
    } catch (_) {
      rethrow;
    }
  }
}

/// Downloads a document to a temporary file and returns its path. The caller
/// deletes it with [deleteTempExport] once it has been used.
@riverpod
Future<String> documentDownload(Ref ref, int documentId, String title) async {
  final api = ref.watch(paperlessApiProvider);
  final safeName = sanitizeExportName(title, fallback: 'document_$documentId');
  final dir = await createExportDirectory();
  try {
    // The extension follows what the server sent, not an assumed PDF (#43).
    final file = await api.downloadDocumentTyped(
      documentId,
      (extension) => '${dir.path}/${documentId}_$safeName.$extension',
    );
    return file.path;
  } on Exception {
    deleteExportDirectory(dir);
    rethrow;
  }
}
