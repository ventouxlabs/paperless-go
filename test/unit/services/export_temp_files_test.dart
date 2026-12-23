// The temporary copies made to share or save a document: every download gets
// its own directory, and nothing outlives its use.

import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/api/paperless_api.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/database/cache_repository.dart';
import 'package:paperless_go/core/services/export_temp_files.dart';
import 'package:paperless_go/features/documents/document_detail_notifier.dart';

class _FakeApi extends PaperlessApi {
  _FakeApi(this.gate) : super(Dio());
  final Future<void> Function() gate;

  @override
  Future<File> downloadDocumentTyped(
    int id,
    String Function(String extension) pathFor, {
    String? originalFileName,
  }) async {
    final file = File(pathFor('pdf'))..writeAsStringSync('%PDF');
    await gate();
    return file;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory temp;
  late Directory exports;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('export_temp_');
    exports = Directory('${temp.path}/exports');
    messenger.setMockMethodCallHandler(pathProvider, (_) async => temp.path);
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(pathProvider, null);
    temp.deleteSync(recursive: true);
  });

  ProviderContainer containerWith(Future<void> Function() gate) {
    final container = ProviderContainer(overrides: [
      paperlessApiProvider.overrideWithValue(_FakeApi(gate)),
    ]);
    addTearDown(container.dispose);
    return container;
  }

  test('tokens do not repeat', () {
    expect({for (var i = 0; i < 1000; i++) uniqueFileToken()}, hasLength(1000));
  });

  test('two exports of one document at once do not share a file', () async {
    final gate = Completer<void>();
    final container = containerWith(() => gate.future);
    final first = container.read(documentDownloadProvider(7, 'Bill').future);
    await container.pump();
    final second = container.read(documentDownloadProvider(7, 'Bill').future);
    gate.complete();
    final paths = [await first, await second];

    expect(paths.first, isNot(paths.last));
    for (final path in paths) {
      expect(path, startsWith('${exports.path}/'));
      // The receiving app shows this name.
      expect(path, endsWith('/7_Bill.pdf'));
    }
    deleteTempExport(paths.first);
    expect(File(paths.first).parent.existsSync(), isFalse);
    expect(File(paths.last).existsSync(), isTrue);
    deleteTempExport(paths.last);
    expect(exports.listSync(), isEmpty);
  });

  test('a failed download leaves nothing', () async {
    final container = containerWith(() async =>
        throw DioException.connectionError(
            requestOptions: RequestOptions(), reason: 'down'));
    await expectLater(
        container.read(documentDownloadProvider(7, 'Bill').future),
        throwsA(isA<DioException>()));
    expect(exports.listSync(), isEmpty);
  });

  test('what a killed process left is removed, what is in use is not',
      () async {
    final inUse = await createExportDirectory();
    final stale = File('${exports.path}/stale/7_Bill.pdf')
      ..createSync(recursive: true);
    final unrelated = File('${temp.path}/preview_7.pdf')..createSync();

    final next = await createExportDirectory();
    expect(stale.parent.existsSync(), isFalse);
    expect(inUse.existsSync(), isTrue);
    expect(next.existsSync(), isTrue);
    expect(unrelated.existsSync(), isTrue);
    deleteExportDirectory(inUse);
    deleteExportDirectory(next);
  });

  group('leftovers', () {
    Future<List<String>> nothingQueued() async => const [];

    // Up to v1.1.8 a received file kept the sender's name in the cache, and the
    // queue stored that path.
    test('a file the upload queue points at is kept', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final cache = CacheRepository(db);
      final queued = ['2024_invoice.pdf', 'annotated.pdf', 'preview_3.pdf'];
      for (final name in [...queued, '20240315_143000.jpg', '7_Bill.pdf']) {
        File('${temp.path}/$name').createSync();
      }
      for (final name in queued.take(2)) {
        await cache.enqueueUpload(
            filePath: '${temp.path}/$name', filename: name);
      }
      // A row the app cannot decode, and another path to the same folder.
      await db.customStatement(
        "INSERT INTO pending_uploads (file_path, filename, queued_at) "
        "VALUES ('/data/data/app/cache/preview_3.pdf', 'x', 'not-a-date')",
      );

      await deleteLeftoverExports(
          await findLeftoverExports(), cache.getQueuedFilePaths);
      expect(
        [for (final entry in temp.listSync()) entry.path.split('/').last],
        unorderedEquals(queued),
      );

      // Once the user has deleted the rows, nothing needs the files.
      await db.delete(db.pendingUploads).go();
      await deleteLeftoverExports(
          await findLeftoverExports(), cache.getQueuedFilePaths);
      expect(temp.listSync(), isEmpty);
    });

    test('nothing is deleted when the queue cannot be read', () async {
      final file = File('${temp.path}/preview_7.pdf')..createSync();
      await deleteLeftoverExports(await findLeftoverExports(),
          () async => throw const FormatException('damaged'));
      expect(file.existsSync(), isTrue);
    });

    test('only files this app names, and old export directories, are found',
        () async {
      final ours = [
        'annotated.pdf',
        'annotate_12.pdf',
        'annotate_12.txt',
        'preview_7.pdf',
        'preview_7.docx',
        'compressed_1766400000000.pdf',
        'protected_1766400000000.pdf',
        'compressed_${uniqueFileToken()}.pdf',
        'protected_${uniqueFileToken()}.pdf',
        '7_Bill.pdf',
        '31_Müller 2024_v1.2.jpg',
        'enhanced_1766400000000.jpg',
        'enhanced_1766400000000_0.jpg',
        'cropped_1766400000000_1.jpg',
        'rotated_1766400000000_12.jpg',
        'scan_1766400000000.pdf',
        'scan_1766400000000000_2.pdf',
      ];
      final others = [
        // Received files: the one that starts the app is already there.
        'share_1766400000000_preview_7.pdf',
        'share_1766400000000_scan_1766400000000.pdf',
        // Not names this app makes.
        'annotated (1).pdf',
        'my annotated.pdf',
        'annotate_x.pdf',
        'preview_7',
        'preview_7.pdf.bak!',
        'compressed_report.pdf',
        'protected_12.pdf',
        'scan_report.pdf',
        'scan_1766400000000.jpg',
        'enhanced_photo.jpg',
        'Bill.pdf',
        '7_',
        '1766400000000_0_report.pdf',
      ];
      for (final name in [...ours, ...others]) {
        File('${temp.path}/$name').createSync();
      }
      // The copies a receiving app reads.
      final shared = File('${temp.path}/share_plus/7_Bill.pdf')
        ..createSync(recursive: true);
      Directory('${temp.path}/8_folder.pdf').createSync();
      File('${exports.path}/stale/annotated.pdf').createSync(recursive: true);

      await deleteLeftoverExports(await findLeftoverExports(), nothingQueued);

      expect(exports.listSync(), isEmpty);
      expect(shared.existsSync(), isTrue);
      expect(
        [for (final entry in temp.listSync()) entry.path.split('/').last],
        unorderedEquals([...others, 'exports', 'share_plus', '8_folder.pdf']),
      );
    });

    test('scanned and picked pages go, unless one is queued', () async {
      final page = File('${temp.path}/mlkit_docscan_ui_client/123.jpg');
      final picked = File('${temp.path}/file_picker/1766400000000/Bill.pdf');
      final queued = File('${temp.path}/file_picker/1766400000001/Tax.pdf');
      final scan = File('${temp.path}/scan_1766400000000000_2.pdf');
      for (final file in [page, picked, queued, scan]) {
        file.createSync(recursive: true);
      }

      await deleteLeftoverExports(
        await findLeftoverExports(),
        () async => ['/data/data/app/cache/x/Tax.pdf', scan.path],
      );
      expect(page.existsSync(), isFalse);
      expect(picked.parent.existsSync(), isFalse);
      expect(queued.existsSync(), isTrue);
      expect(scan.existsSync(), isTrue);
    });

    test('a shared file stays for a day, and longer if the clock is wrong',
        () async {
      final ages = {
        'just_shared.pdf': Duration.zero,
        'draft.pdf': const Duration(hours: 23),
        'old.pdf': const Duration(hours: 25),
        'from_the_future.pdf': const Duration(days: -400),
      };
      final folder = Directory('${temp.path}/share_plus')..createSync();
      ages.forEach((name, age) => File('${folder.path}/$name')
        ..createSync()
        ..setLastModifiedSync(DateTime.now().subtract(age)));

      await deleteLeftoverExports(await findLeftoverExports(), nothingQueued);
      expect(
        [for (final entry in folder.listSync()) entry.path.split('/').last],
        unorderedEquals(ages.keys.toList()..remove('old.pdf')),
      );
    });

    test('a file made after the search is kept', () async {
      File('${temp.path}/preview_7.pdf').createSync();
      final leftovers = await findLeftoverExports();
      final running = await createExportDirectory();
      final compressed = File('${temp.path}/compressed_${uniqueFileToken()}.pdf')
        ..createSync();

      await deleteLeftoverExports(leftovers, nothingQueued);
      expect(File('${temp.path}/preview_7.pdf').existsSync(), isFalse);
      expect(running.existsSync(), isTrue);
      expect(compressed.existsSync(), isTrue);
      deleteExportDirectory(running);
    });

    test('a file already gone does not stop the rest', () async {
      final files = [
        for (final id in [1, 2, 3])
          File('${temp.path}/preview_$id.pdf')..createSync(),
      ];
      final leftovers = await findLeftoverExports();
      File(leftovers.first.path).deleteSync();
      await deleteLeftoverExports(leftovers, nothingQueued);
      expect([for (final file in files) file.existsSync()], everyElement(false));
    });

    test('without a cache directory nothing is found or thrown', () async {
      messenger.setMockMethodCallHandler(pathProvider,
          (_) async => throw PlatformException(code: 'unavailable'));
      expect(await findLeftoverExports(), isEmpty);
      messenger.setMockMethodCallHandler(
          pathProvider, (_) async => '${temp.path}/missing');
      expect(await findLeftoverExports(), isEmpty);
    });
  });

  test('deleting a missing file or none does nothing', () {
    deleteTempExport(null);
    deleteTempExport('${temp.path}/missing.pdf');
    expect(temp.existsSync(), isTrue);
  });
}
