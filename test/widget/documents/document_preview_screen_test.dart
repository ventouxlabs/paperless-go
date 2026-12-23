// #43: a document Paperless never archived (plain text, an image, …) must not
// be fed to the PDF viewer. The preview says what the file is and offers to
// share it instead of failing with "Failed to load PDF".

import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/api/paperless_api.dart';
import 'package:paperless_go/features/documents/document_preview_screen.dart';
import 'package:paperless_go/features/documents/pdf_preview_document.dart';

import '../../helpers/localized_app.dart';
import '../../helpers/screen_harness.dart';

/// Serves a text original, the way /download/ does for an unarchived document.
class _TextDocumentApi extends PaperlessApi {
  _TextDocumentApi(this.dir) : super(Dio());

  final Directory dir;

  @override
  Future<File> downloadDocumentTyped(
    int id,
    String Function(String extension) pathFor, {
    String? originalFileName,
  }) async => File(pathFor('txt'))..writeAsStringSync('plain text');
}

/// Writes a file with [extension], then waits for [gate].
class _GatedApi extends PaperlessApi {
  _GatedApi(this.extension, this.gate) : super(Dio());

  final String extension;
  final Future<void> gate;

  @override
  Future<File> downloadDocumentTyped(
    int id,
    String Function(String extension) pathFor, {
    String? originalFileName,
  }) async {
    final file = File(pathFor(extension))..writeAsStringSync('%PDF');
    await gate;
    return file;
  }
}

class _OpenPdf implements PdfPreviewDocument {
  @override
  int get missingPageCount => 0;

  @override
  final position = ValueNotifier<PdfPagePosition?>((page: 1, count: 1));

  @override
  PdfTextSearch? get search => null;

  @override
  Widget buildView({required Widget Function(Object error) errorBuilder}) =>
      const Text('pages');

  @override
  void dispose() {}
}

void main() {
  for (final (language, message, share) in [
    ('en', 'No preview for .txt files', 'Share'),
    ('fr', 'Aucun aperçu pour les fichiers .txt', 'Partager'),
  ]) {
    testWidgets(
      'a text document shows a no-preview panel with Share ($language)',
      (tester) async {
        final dir = Directory.systemTemp.createTempSync('preview_test_');
        addTearDown(() => dir.deleteSync(recursive: true));
        // path_provider has no platform implementation under flutter_test.
        const channel = MethodChannel('plugins.flutter.io/path_provider');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(
          channel,
          (call) async =>
              call.method == 'getTemporaryDirectory' ? dir.path : null,
        );
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

        await tester.runAsync(() async {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                paperlessApiProvider.overrideWith(
                  (ref) => _TextDocumentApi(dir),
                ),
              ],
              child: localizedApp(
                locale: Locale(language),
                home: const DocumentPreviewScreen(documentId: 20),
              ),
            ),
          );
          for (
            var i = 0;
            i < 100 && find.byType(FilledButton).evaluate().isEmpty;
            i++
          ) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
            await tester.pump();
          }
        });

        expect(find.text(message), findsOneWidget);
        expect(find.text('Failed to load document'), findsNothing);
        expect(find.widgetWithText(FilledButton, share), findsOneWidget);
      },
    );
  }

  group('the downloaded file', () {
    late Directory temp;

    List<String> files() => [
      for (final entry in temp.listSync(recursive: true))
        if (entry is File) entry.uri.pathSegments.last,
    ];

    Future<void> open(
      WidgetTester tester,
      String extension, {
      Future<void>? gate,
      PdfPreviewOpener? opener,
    }) async {
      temp = tempDir();
      mockTempDirectory(tester, temp);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            paperlessApiProvider.overrideWithValue(
              _GatedApi(extension, gate ?? Future.value()),
            ),
            pdfPreviewOpenerProvider.overrideWithValue(
              opener ?? (_) async => _OpenPdf(),
            ),
          ],
          child: localizedApp(
            home: const DocumentPreviewScreen(documentId: 20),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('stays while the PDF is shown, and goes with the screen', (
      tester,
    ) async {
      await open(tester, 'pdf');
      expect(find.text('pages'), findsOneWidget);
      expect(files(), ['preview_20.pdf']);
      await tester.pumpWidget(const SizedBox());
      expect(files(), isEmpty);
    });

    testWidgets('goes when the screen closes during the download', (
      tester,
    ) async {
      final gate = Completer<void>();
      await open(tester, 'pdf', gate: gate.future);
      expect(files(), ['preview_20.pdf']);
      await tester.pumpWidget(const SizedBox());
      gate.complete();
      await tester.pump();
      expect(files(), isEmpty);
    });

    testWidgets('goes when the PDF cannot be opened', (tester) async {
      await open(
        tester,
        'pdf',
        opener: (_) async => throw const FormatException('damaged'),
      );
      expect(find.text('Failed to load document'), findsOneWidget);
      expect(files(), isEmpty);
    });

    testWidgets('stays until a share started before closing is over', (
      tester,
    ) async {
      final shared = Completer<void>();
      mockChannel(tester, 'dev.fluttercommunity.plus/share', (call) async {
        await shared.future;
        return 'success';
      });
      await open(tester, 'txt');
      await tester.tap(find.text('Share'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      expect(files(), ['preview_20.txt']);
      shared.complete();
      await tester.pump();
      expect(files(), isEmpty);
    });
  });
}
