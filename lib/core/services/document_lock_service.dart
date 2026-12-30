import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../auth/auth_provider.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';

part 'document_lock_service.g.dart';

class DocumentLockService {
  final AppDatabase _db;

  /// The signed-in server, or empty.
  final String _server;

  DocumentLockService(this._db, [this._server = '']);

  Expression<bool> _here($LockedDocumentsTable t) =>
      t.serverUrl.isIn(['', _server]);

  Future<bool> isLocked(int documentId) async {
    final row = await (_db.select(_db.lockedDocuments)
          ..where((t) => t.documentId.equals(documentId) & _here(t)))
        .get();
    return row.isNotEmpty;
  }

  Future<void> lock(int documentId) async {
    await _db.into(_db.lockedDocuments).insertOnConflictUpdate(
          LockedDocumentsCompanion.insert(
            documentId: documentId,
            serverUrl: Value(_server),
          ),
        );
  }

  Future<void> unlock(int documentId) async {
    await (_db.delete(_db.lockedDocuments)
          ..where((t) => t.documentId.equals(documentId) & _here(t)))
        .go();
  }

  Future<Set<int>> getLockedIds() async {
    final rows = await (_db.select(_db.lockedDocuments)..where(_here)).get();
    return rows.map((r) => r.documentId).toSet();
  }
}

@Riverpod(keepAlive: true)
DocumentLockService documentLockService(Ref ref) {
  final db = ref.watch(appDatabaseProvider);
  final server = ref.watch(
    authStateProvider.select((auth) => auth.valueOrNull?.serverUrl),
  );
  return DocumentLockService(db, server ?? '');
}

/// IDs of all documents behind a per-document lock. Invalidate after
/// lock/unlock so list views and thumbnails update.
final lockedDocumentIdsProvider = FutureProvider<Set<int>>((ref) {
  return ref.watch(documentLockServiceProvider).getLockedIds();
});

extension LockedIdsX on AsyncValue<Set<int>> {
  /// Fails closed: until the lock set has loaded (or if it errored), every
  /// document is treated as locked so thumbnails are never leaked.
  /// Reloading means another server: its predecessor's set says nothing.
  bool isLocked(int id) => isReloading || (valueOrNull?.contains(id) ?? true);
}
