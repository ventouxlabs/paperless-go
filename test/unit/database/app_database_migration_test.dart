import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/database/cache_repository.dart';
import 'package:paperless_go/core/services/document_lock_service.dart';
import 'package:paperless_go/core/services/edit_queue_service.dart';
import 'package:paperless_go/core/services/template_service.dart';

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
  'CREATE TABLE "locked_documents" ("document_id" INTEGER NOT NULL, '
      'PRIMARY KEY ("document_id"))',
  'CREATE TABLE "ai_edits" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
      '"document_id" INTEGER NOT NULL, "field_name" TEXT NOT NULL, '
      '"old_value" TEXT NULL, "new_value" TEXT NULL, "source" TEXT NOT NULL, '
      '"applied_at" INTEGER NOT NULL)',
  'CREATE TABLE "pending_edits" ("id" INTEGER NOT NULL PRIMARY KEY '
      'AUTOINCREMENT, "document_id" INTEGER NOT NULL, "field" TEXT NOT NULL, '
      '"value" TEXT NOT NULL, "queued_at" INTEGER NOT NULL)',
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
    expect(version.data['user_version'], 12);
  });

  test('rows from before they named a server stay with the active one', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          _v9.forEach(raw.execute);
          raw.execute('INSERT INTO locked_documents VALUES (5), (6)');
          raw.execute(
            'INSERT INTO document_templates (json_data) '
            "VALUES ('{\"name\":\"Filed\"}')",
          );
          raw.execute(
            'INSERT INTO ai_edits (document_id, field_name, source, '
            "applied_at) VALUES (5, 'title', 'chat', 1700000000)",
          );
          raw.execute(
            'INSERT INTO pending_edits (document_id, field, value, queued_at) '
            "VALUES (5, 'title', 'New', 1700000000)",
          );
        },
      ),
    );
    addTearDown(db.close);
    const a = 'https://a.test';
    const b = 'https://b.test';

    // Still there before anything has claimed them.
    expect(await TemplateService(db, b).getAll(), hasLength(1));

    await CacheRepository(db).claimUnscoped(a, 'account-a');

    // Locks name no server, so no switch or new address lifts them.
    expect(await DocumentLockService(db).getLockedIds(), {5, 6});
    expect(await TemplateService(db, a).getAll(), hasLength(1));
    expect(await TemplateService(db, b).getAll(), isEmpty);
    expect(
      (await db.select(db.aiEdits).get()).map((e) => e.serverUrl),
      [a],
    );
    expect(
      await EditQueueService(db, a, 'account-a').pending(),
      hasLength(1),
    );
    expect(await EditQueueService(db, a, 'other').pending(), isEmpty);
    expect(await EditQueueService(db, b, 'account-a').pending(), isEmpty);
  });

  test('a failed upgrade changes nothing and can run again', () async {
    final dir = Directory.systemTemp.createTempSync('migration_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    AppDatabase open(void Function(dynamic raw) setup) =>
        AppDatabase(NativeDatabase(file, setup: setup));

    // The last step of the upgrade fails: its column is already there.
    final broken = open((raw) {
      _v9.forEach(raw.execute);
      raw.execute('ALTER TABLE pending_edits ADD COLUMN account_id TEXT');
    });
    await expectLater(broken.select(broken.pendingEdits).get(), throwsA(anything));
    await broken.close();

    Object? version;
    List<Object?> columns = const [];
    final repaired = open((raw) {
      version = raw.select('PRAGMA user_version').first['user_version'];
      columns = [
        for (final row in raw.select('PRAGMA table_info(pending_uploads)'))
          row['name'],
      ];
      raw.execute('ALTER TABLE pending_edits DROP COLUMN account_id');
    });
    addTearDown(repaired.close);
    expect(await repaired.select(repaired.pendingEdits).get(), isEmpty);
    expect(version, 9);
    expect(columns, isNot(contains('account_id')));
    expect(columns, isNot(contains('storage_path')));
    final after = await repaired.customSelect('PRAGMA user_version').getSingle();
    expect(after.data['user_version'], 12);
  });
}
