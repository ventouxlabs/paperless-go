import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/services/pending_upload_store.dart';
import 'package:paperless_go/core/services/template_service.dart';
import 'package:paperless_go/features/scanner/processing/metadata_matcher.dart';
import 'package:paperless_go/features/scanner/providers/metadata_suggestion_provider.dart';
import 'package:paperless_go/features/scanner/upload_screen.dart';

import '../../helpers/screen_harness.dart';

const _postPath = 'api/documents/post_document/';

void main() {
  late FakeServer server;
  late AppDatabase database;
  late Directory dir;
  late Directory queueDir;
  late String filePath;
  late List<String> notifications;

  setUpAll(() {
    // The plugin registrant does not run under `flutter test`.
    AndroidFlutterLocalNotificationsPlugin.registerWith();
  });

  setUp(() {
    server = FakeServer()
      ..on('GET api/correspondents/', page([named(1, 'Acme Energy')]))
      ..on('GET api/document_types/', page([named(2, 'Bill')]))
      ..on('GET api/tags/', page([named(3, 'Invoice'), named(4, 'Utilities')]))
      ..on('POST $_postPath', 'task-1')
      ..on('GET api/tasks/', [
        {'status': 'SUCCESS', 'related_document': '42'},
      ]);
    database = memoryDatabase();
  });

  tearDown(() => database.close());

  Future<Visits> pumpUpload(
    WidgetTester tester, {
    Map<String, dynamic> extra = const {},
    MetadataSuggestions? suggestions,
  }) async {
    dir = tempDir();
    queueDir = Directory('${dir.path}/queue');
    filePath = '${dir.path}/invoice.pdf';
    File(filePath).writeAsStringSync('%PDF-1.4 test');
    notifications = [];
    mockChannel(tester, 'dexterous.com/flutter/local_notifications', (
      call,
    ) async {
      notifications.add(call.method);
      return null;
    });
    final ocrImage = suggestions == null ? null : writeJpeg(dir, 'page.jpg');

    final visits = await pumpScreen(
      tester,
      UploadScreen(
        params: {
          'filePath': filePath,
          'filename': 'invoice.pdf',
          if (ocrImage != null) 'ocrImagePath': ocrImage,
          ...extra,
        },
      ),
      overrides: [
        ...serverOverrides(server, database),
        pendingUploadStoreProvider.overrideWith(
          (ref) async => PendingUploadStore(queueDir),
        ),
        if (ocrImage != null)
          metadataSuggestionsProvider(
            ocrImage,
          ).overrideWith((ref) async => suggestions!),
      ],
      destinations: ['/scan'],
    );
    await tester.pumpAndSettle();
    return visits;
  }

  Future<SentRequest> submit(WidgetTester tester) async {
    await tester.tap(find.text('Upload'));
    await pumpUntil(
      tester,
      () => server.sent('POST', _postPath).isNotEmpty,
      reason: 'the upload request',
    );
    return server.sent('POST', _postPath).single;
  }

  testWidgets('details entered by hand are sent, and success returns to scan', (
    tester,
  ) async {
    final visits = await pumpUpload(tester);
    expect(find.text('Upload File'), findsOneWidget);
    expect(find.text('invoice.pdf'), findsOneWidget);
    expect(find.text('No metadata yet — add details below'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      '  March power bill ',
    );
    await tester.tap(find.text('Edit details'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('None').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Acme Energy').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Search tags to add…'),
      'util',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ActionChip, 'Utilities'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(InputChip, 'Acme Energy'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Utilities'), findsOneWidget);

    final request = await submit(tester);
    expect(request.uploadedFilename, 'invoice.pdf');
    expect(request.field('title'), ['March power bill']);
    expect(request.field('correspondent'), ['1']);
    expect(request.field('tags'), ['4']);
    expect(request.field('document_type'), isEmpty);
    expect(request.field('created'), isEmpty);

    await pumpUntilFound(tester, find.text('Processing document...'));
    expect(find.text('Upload'), findsNothing, reason: 'no double submit');

    await tester.pump(const Duration(seconds: 2)); // the task poll interval
    await tester.pumpAndSettle();
    expect(server.sent('GET', 'api/tasks/').single.query['task_id'], 'task-1');
    expect(find.text('Document uploaded successfully!'), findsOneWidget);
    expect(visits.all.single.location, '/scan');
    expect(notifications, contains('show'));
  });

  testWidgets('OCR suggestions fill the form and a rejected one is not sent', (
    tester,
  ) async {
    await pumpUpload(
      tester,
      suggestions: MetadataSuggestions(
        correspondentId: 1,
        documentTypeId: 2,
        tagIds: const [3],
        detectedDate: DateTime(2026, 3, 14),
      ),
    );
    expect(find.text('Acme Energy'), findsOneWidget);
    expect(find.text('Bill'), findsOneWidget);
    expect(find.text('Invoice'), findsOneWidget);
    expect(find.text('Mar 14, 2026'), findsOneWidget);

    // Remove the correspondent; it can still be re-accepted, but is not.
    await tester.tap(
      find
          .descendant(
            of: find.ancestor(
              of: find.text('Acme Energy'),
              matching: find.byType(Row),
            ),
            matching: find.byIcon(Icons.close),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Add Acme Energy'), findsOneWidget);

    final request = await submit(tester);
    expect(request.field('correspondent'), isEmpty);
    expect(request.field('document_type'), ['2']);
    expect(request.field('tags'), ['3']);
    expect(request.field('created'), ['2026-03-14']);
    expect(request.field('title'), isEmpty);
  });

  testWidgets('an applied template is what gets uploaded', (tester) async {
    await TemplateService(database).create(
      name: 'Power bill',
      correspondentId: 1,
      documentTypeId: 2,
      tagIds: [3, 4],
    );
    await pumpUpload(tester);
    // Hold the template list loaded, as the Templates screen does when it is
    // further down the stack. The picker only reads what is already loaded.
    final templates = ProviderScope.containerOf(
      tester.element(find.byType(UploadScreen)),
    ).listen(templatesProvider, (_, __) {});
    addTearDown(templates.close);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Apply template'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Power bill'));
    await tester.pumpAndSettle();
    expect(find.text('Applied template "Power bill"'), findsOneWidget);

    final request = await submit(tester);
    expect(request.field('correspondent'), ['1']);
    expect(request.field('document_type'), ['2']);
    expect(request.field('tags'), ['3', '4']);
  });

  testWidgets('the current details can be saved as a template', (tester) async {
    await pumpUpload(
      tester,
      suggestions: const MetadataSuggestions(correspondentId: 1, tagIds: [4]),
    );
    await tester.tap(find.text('Save as template'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Template name'),
      'Energy',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Saved template "Energy"'), findsOneWidget);
    final saved = (await TemplateService(database).getAll()).single;
    expect(saved.name, 'Energy');
    expect(saved.correspondentId, 1);
    expect(saved.tagIds, [4]);
  });

  testWidgets('a rejected upload says why, stays put and is not queued', (
    tester,
  ) async {
    server.on('POST $_postPath', {
      'document': ['Unsupported file type'],
    }, status: 400);
    final visits = await pumpUpload(tester);

    await submit(tester);
    await pumpUntilFound(tester, find.textContaining('Upload failed: '));

    expect(find.text('Upload'), findsOneWidget, reason: 'can try again');
    expect(visits.all, isEmpty);
    expect(await database.select(database.pendingUploads).get(), isEmpty);
  });

  testWidgets('a server-side processing failure shows the server message', (
    tester,
  ) async {
    server.on('GET api/tasks/', [
      {'status': 'FAILURE', 'result': 'It is a duplicate'},
    ]);
    final visits = await pumpUpload(tester);

    await submit(tester);
    await pumpUntilFound(tester, find.text('Processing document...'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Upload failed: It is a duplicate'), findsOneWidget);
    expect(find.text('Upload'), findsOneWidget);
    expect(visits.all, isEmpty);
  });

  testWidgets('an unreachable server queues a durable copy with its details', (
    tester,
  ) async {
    server.replies['POST $_postPath'] = (_) => throw DioException(
      requestOptions: RequestOptions(),
      type: DioExceptionType.connectionError,
    );
    final visits = await pumpUpload(
      tester,
      suggestions: const MetadataSuggestions(correspondentId: 1, tagIds: [3]),
    );
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Later');

    await submit(tester);
    await pumpUntilFound(
      tester,
      find.text('No connection — upload queued for later'),
    );
    await tester.pumpAndSettle();

    final row = (await database.select(database.pendingUploads).get()).single;
    expect(row.title, 'Later');
    expect(row.filename, 'invoice.pdf');
    expect(row.correspondent, 1);
    expect(row.serverUrl, 'https://paperless.test');
    expect(row.filePath, startsWith(queueDir.path));
    expect(File(row.filePath).readAsStringSync(), '%PDF-1.4 test');
    expect(visits.all.single.location, '/scan');
  });
}
