import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/database/cache_repository.dart';

/// `pending_uploads` and `document_templates` as schema version 9 created them.
const _v9 = [
  'CREATE TABLE "pending_uploads" ("id" INTEGER NOT NULL PRIMARY KEY '
      'AUTOINCREMENT, "file_path" TEXT NOT NULL, "filename" TEXT NOT NULL, '
      '"title" TEXT NULL, "correspondent" INTEGER NULL, "document_type" '
      'INTEGER NULL, "tags_json" TEXT NULL, "created" INTEGER NULL, '
      '"queued_at" INTEGER NOT NULL, "retry_count" INTEGER NOT NULL DEFAULT 0, '
      '"last_error" TEXT NULL, "is_failed" INTEGER NOT NULL DEFAULT 0 '
      'CHECK ("is_failed" IN (0, 1)), "server_url" TEXT NULL, '
      '"expired_at" INTEGER NULL)',
  'CREATE TABLE "document_templates" ("id" INTEGER NOT NULL PRIMARY KEY '
      'AUTOINCREMENT, "json_data" TEXT NOT NULL)',
  'PRAGMA user_version = 9',
];

void main() {
  test('upgrading from version 9 keeps queued uploads and templates', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          _v9.forEach(raw.execute);
          raw.execute(
            'INSERT INTO pending_uploads (id, file_path, filename, title, '
            'correspondent, document_type, tags_json, created, queued_at, '
            'retry_count, last_error, is_failed, server_url, expired_at) '
            "VALUES (7, '/queue/a.pdf', 'a.pdf', 'Bill', 1, 2, '[3,4]', "
            "1700000000, 1700000100, 2, 'boom', 1, 'https://s', 1700000200)",
          );
          raw.execute(
            'INSERT INTO pending_uploads (id, file_path, filename, queued_at) '
            "VALUES (8, '/queue/b.pdf', 'b.pdf', 1700000300)",
          );
          raw.execute(
            'INSERT INTO document_templates (json_data) '
            "VALUES ('{\"name\":\"Filed\"}')",
          );
        },
      ),
    );
    addTearDown(db.close);
    final cache = CacheRepository(db);

    final rows = await cache.getPendingUploads();
    expect(rows.map((r) => r.id), [7, 8]);
    expect(await cache.countUnreadablePendingUploads(), 0);
    DateTime at(int s) => DateTime.fromMillisecondsSinceEpoch(s * 1000);
    expect(
      rows.first,
      PendingUpload(
        id: 7,
        filePath: '/queue/a.pdf',
        filename: 'a.pdf',
        title: 'Bill',
        correspondent: 1,
        documentType: 2,
        tagsJson: '[3,4]',
        created: at(1700000000),
        queuedAt: at(1700000100),
        retryCount: 2,
        lastError: 'boom',
        isFailed: true,
        serverUrl: 'https://s',
        expiredAt: at(1700000200),
      ),
    );
    expect(rows.last.storagePath, isNull);
    expect(rows.map((r) => r.accountId), [null, null]);
    expect(await db.select(db.documentTemplates).get(), hasLength(1));

    await cache.enqueueUpload(
      filePath: '/queue/c.pdf',
      filename: 'c.pdf',
      storagePath: 5,
    );
    expect((await cache.getPendingUploads()).last.storagePath, 5);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data['user_version'], 11);
  });
}
