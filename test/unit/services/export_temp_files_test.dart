// The temporary copies made to share or save a document: every download gets
// its own directory, and nothing outlives its use.

import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/api/paperless_api.dart';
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

  test('deleting a missing file or none does nothing', () {
    deleteTempExport(null);
    deleteTempExport('${temp.path}/missing.pdf');
    expect(temp.existsSync(), isTrue);
  });
}
