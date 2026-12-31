import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/database/cache_repository.dart';
import 'package:paperless_go/core/models/document_template.dart';
import 'package:paperless_go/core/models/storage_path.dart';
import 'package:paperless_go/core/services/pending_upload_store.dart';
import 'package:paperless_go/core/services/template_service.dart';
import 'package:paperless_go/features/scanner/processing/metadata_matcher.dart';
import 'package:paperless_go/features/scanner/providers/metadata_suggestion_provider.dart';
import 'package:paperless_go/features/scanner/upload_notifier.dart';
import 'package:paperless_go/features/scanner/upload_screen.dart';

import '../../helpers/screen_harness.dart';

const _postPath = 'api/documents/post_document/';

/// Holds every template load open until the test finishes it.
class _GatedTemplates extends TemplateService {
  _GatedTemplates(super.db);

  final loads = <Completer<List<DocumentTemplate>>>[];

  @override
  Future<List<DocumentTemplate>> getAll() {
    loads.add(Completer());
    return loads.last.future;
  }
}

void main() {
  late FakeServer server;
  late AppDatabase database;
  late Directory dir;
  late Directory queueDir;
  late String filePath;
  late List<String> notifications;
  late List<String> titles;

  setUpAll(() {
    // The plugin registrant does not run under `flutter test`.
    AndroidFlutterLocalNotificationsPlugin.registerWith();
  });

  setUp(() {
    server = FakeServer()
      ..on('GET api/correspondents/', page([named(1, 'Acme Energy')]))
      ..on('GET api/document_types/', page([named(2, 'Bill')]))
      ..on(
        'GET api/storage_paths/',
        page([named(5, 'Household'), named(6, 'Archive')]),
      )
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
    TemplateService? templates,
  }) async {
    dir = tempDir();
    queueDir = Directory('${dir.path}/queue');
    filePath = '${dir.path}/invoice.pdf';
    File(filePath).writeAsStringSync('%PDF-1.4 test');
    notifications = [];
    titles = [];
    mockChannel(tester, 'dexterous.com/flutter/local_notifications', (
      call,
    ) async {
      notifications.add(call.method);
      if (call.method == 'show') titles.add(call.arguments['title'] as String);
      return null;
    });
    final ocrImage = suggestions == null ? null : writeJpeg(dir, 'page.jpg');

    final visits = await pumpScreen(
      tester,
      Builder(
        builder: (context) => UploadScreen(
          params:
              GoRouterState.of(context).extra as Map<String, dynamic>? ??
              {
                'filePath': filePath,
                'filename': 'invoice.pdf',
                if (ocrImage != null) 'ocrImagePath': ocrImage,
                ...extra,
              },
        ),
      ),
      overrides: [
        ...serverOverrides(server, database),
        if (templates != null)
          templateServiceProvider.overrideWithValue(templates),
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
    expect(request.field('storage_path'), isEmpty);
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
      storagePathId: 5,
      tagIds: [3, 4],
    );
    // Nothing else watches the template list, so this first tap has to load it.
    await pumpUpload(tester);
    await tester.tap(find.byTooltip('Apply template'));
    await tester.pumpAndSettle();
    expect(find.text('No templates saved yet'), findsNothing);
    await tester.tap(find.text('Power bill'));
    await tester.pumpAndSettle();
    expect(find.text('Applied template "Power bill"'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Household'), findsOneWidget);

    final request = await submit(tester);
    expect(request.field('correspondent'), ['1']);
    expect(request.field('document_type'), ['2']);
    expect(request.field('storage_path'), ['5']);
    expect(request.field('tags'), ['3', '4']);
  });

  Future<void> applyFiledTemplate(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Apply template'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filed'));
    await tester.pumpAndSettle();
  }

  testWidgets('scanned pages are uploaded with the template storage path', (
    tester,
  ) async {
    await TemplateService(database).create(name: 'Filed', storagePathId: 5);
    final pages = tempDir();
    mockTempDirectory(tester, pages);
    await pumpUpload(
      tester,
      extra: {
        'imagePaths': [writeJpeg(pages, 'page-1.jpg')],
      },
    );
    await applyFiledTemplate(tester);

    final request = await submit(tester);
    expect(request.uploadedFilename, 'scan.pdf');
    expect(request.field('storage_path'), ['5']);
  });

  testWidgets('the applied storage path can be changed, then saved', (
    tester,
  ) async {
    await TemplateService(database).create(name: 'Filed', storagePathId: 5);
    await pumpUpload(tester);
    await applyFiledTemplate(tester);

    await tester.tap(find.text('Edit details'));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    await tester.tap(
      find.descendant(of: sheet, matching: find.text('Household')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Archive'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Household'), findsNothing);

    await tester.tap(find.text('Save as template'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Template name'),
      'Archived',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final saved = await TemplateService(database).getAll();
    expect(saved.last.name, 'Archived');
    expect(saved.last.storagePathId, 6);

    final request = await submit(tester);
    expect(request.field('storage_path'), ['6']);
  });

  testWidgets('choosing None for the storage path sends none', (tester) async {
    await TemplateService(database).create(name: 'Filed', storagePathId: 5);
    await pumpUpload(tester);
    await applyFiledTemplate(tester);

    await tester.tap(find.text('Edit details'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Household'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('None').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Household'), findsNothing);

    final request = await submit(tester);
    expect(request.field('storage_path'), isEmpty);
  });

  testWidgets('a storage path whose name cannot load is shown and removable', (
    tester,
  ) async {
    server.on('GET api/storage_paths/', {'detail': 'Forbidden'}, status: 403);
    await TemplateService(database).create(name: 'Filed', storagePathId: 5);
    await pumpUpload(tester);
    await applyFiledTemplate(tester);
    final chip = find.widgetWithText(InputChip, 'Storage Path');
    expect(chip, findsOneWidget);

    // The sheet has no storage path field now, so saving it changes nothing.
    await tester.tap(find.text('Edit details'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(chip, findsOneWidget);

    tester.widget<InputChip>(chip).onDeleted!();
    await tester.pumpAndSettle();
    expect(chip, findsNothing);

    final request = await submit(tester);
    expect(request.field('storage_path'), isEmpty);
  });

  Future<void> createOldTemplate() => TemplateService(database).create(
    name: 'Filed',
    correspondentId: 11,
    documentTypeId: 12,
    storagePathId: 15,
    tagIds: [3, 13, 14],
  );

  const leftOut =
      'Applied template "Filed". Left out, not found on the server: '
      'Correspondent, Document Type, Storage Path, 2 tags';

  for (final scanned in [false, true]) {
    testWidgets('ids deleted on the server are left out and named, with '
        '${scanned ? 'scanned pages' : 'a file'}', (tester) async {
      await createOldTemplate();
      final pages = tempDir();
      mockTempDirectory(tester, pages);
      await pumpUpload(
        tester,
        extra: {
          if (scanned) 'imagePaths': [writeJpeg(pages, 'page-1.jpg')],
        },
      );
      await applyFiledTemplate(tester);
      expect(find.text(leftOut), findsOneWidget);
      expect(find.widgetWithText(InputChip, 'Storage Path'), findsNothing);
      expect(find.widgetWithText(InputChip, 'Invoice'), findsOneWidget);

      final request = await submit(tester);
      expect(request.field('correspondent'), isEmpty);
      expect(request.field('document_type'), isEmpty);
      expect(request.field('storage_path'), isEmpty);
      expect(request.field('tags'), ['3']);
      // The saved template is left as it was.
      final saved = (await TemplateService(database).getAll()).single;
      expect(saved.storagePathId, 15);
      expect(saved.tagIds, [3, 13, 14]);
    });
  }

  for (final (why, reply) in <(String, Reply)>[
    ('forbidden', (_) => jsonReply({'detail': 'Forbidden'}, status: 403)),
    (
      'unreachable',
      (_) => throw DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.connectionError,
      ),
    ),
    (
      'incomplete',
      (_) => jsonReply({...page([]), 'next': 'https://paperless.test/?page=2'}),
    ),
  ]) {
    testWidgets('ids are kept when the lists are $why', (tester) async {
      for (final list in [
        'correspondents',
        'document_types',
        'storage_paths',
        'tags',
      ]) {
        server.replies['GET api/$list/'] = reply;
      }
      await createOldTemplate();
      await pumpUpload(tester);
      await applyFiledTemplate(tester);
      expect(find.text('Applied template "Filed"'), findsOneWidget);

      final request = await submit(tester);
      expect(request.field('correspondent'), ['11']);
      expect(request.field('document_type'), ['12']);
      expect(request.field('storage_path'), ['15']);
      expect(request.field('tags'), ['3', '13', '14']);
    });
  }

  testWidgets('a cached list is not taken as proof that an id is gone', (
    tester,
  ) async {
    // The cache predates the storage path that the template names.
    await CacheRepository(database).cacheStoragePaths({
      5: const StoragePath(id: 5, name: 'Household', slug: 'household'),
    });
    server.on('GET api/storage_paths/', {'detail': 'Down'}, status: 503);
    await TemplateService(database).create(name: 'Filed', storagePathId: 15);
    await pumpUpload(tester);
    await applyFiledTemplate(tester);

    final request = await submit(tester);
    expect(request.field('storage_path'), ['15']);
  });

  testWidgets('upload waits for the check, which gives up on a silent server', (
    tester,
  ) async {
    await createOldTemplate();
    await pumpUpload(tester);
    final silent = Completer<ResponseBody>();
    for (final list in [
      'correspondents',
      'document_types',
      'storage_paths',
      'tags',
    ]) {
      server.replies['GET api/$list/'] = (_) => silent.future;
    }
    await tester.tap(find.byTooltip('Apply template'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filed'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final upload = find.ancestor(
      of: find.text('Upload'),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    );
    expect(tester.widget<ButtonStyleButton>(upload).enabled, isFalse);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(tester.widget<ButtonStyleButton>(upload).enabled, isTrue);
    expect(find.text('Applied template "Filed"'), findsOneWidget);
  });

  for (final scanned in [false, true]) {
    testWidgets('a template storage path is queued offline with '
        '${scanned ? 'scanned pages' : 'a file'}', (tester) async {
      server.replies['POST $_postPath'] = (_) => throw DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.connectionError,
      );
      await TemplateService(database).create(name: 'Filed', storagePathId: 5);
      final pages = tempDir();
      mockTempDirectory(tester, pages);
      await pumpUpload(
        tester,
        extra: {
          if (scanned) 'imagePaths': [writeJpeg(pages, 'page-1.jpg')],
        },
      );
      await applyFiledTemplate(tester);

      await submit(tester);
      await pumpUntilFound(
        tester,
        find.text('No connection — upload queued for later'),
      );
      await tester.pumpAndSettle();

      final row = (await database.select(database.pendingUploads).get()).single;
      expect(row.storagePath, 5);
    });
  }

  testWidgets('apply template says when none are saved', (tester) async {
    await pumpUpload(tester);
    await tester.tap(find.byTooltip('Apply template'));
    await tester.pumpAndSettle();

    expect(find.text('No templates saved yet'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('a template list that fails to load says so and can be retried', (
    tester,
  ) async {
    final templates = _GatedTemplates(database);
    await pumpUpload(tester, templates: templates);

    await tester.tap(find.byTooltip('Apply template'));
    templates.loads.single.completeError(Exception('database is locked'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Failed to load'), findsOneWidget);
    expect(find.text('No templates saved yet'), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);

    await tester.tap(find.byTooltip('Apply template'));
    await tester.pump();
    expect(templates.loads, hasLength(2));
    templates.loads.last.complete(const [
      DocumentTemplate(id: 1, name: 'Power bill'),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Power bill'), findsOneWidget);
  });

  testWidgets('tapping again while templates load opens one picker', (
    tester,
  ) async {
    final templates = _GatedTemplates(database);
    await pumpUpload(tester, templates: templates);

    await tester.tap(find.byTooltip('Apply template'));
    await tester.pump();
    await tester.tap(find.byTooltip('Apply template'));
    await tester.pump();
    for (final load in templates.loads) {
      load.complete(const [DocumentTemplate(id: 1, name: 'Power bill')]);
    }
    await tester.pumpAndSettle();

    expect(templates.loads, hasLength(1));
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  for (final (fails, closing) in [
    (false, false),
    (true, false),
    (false, true),
    (true, true),
  ]) {
    testWidgets(
      '${closing ? 'while the screen is closing' : 'once it has closed'}, '
      'a template load that ${fails ? 'fails' : 'finishes'} shows nothing',
      (tester) async {
        final templates = _GatedTemplates(database);
        await pumpUpload(tester, templates: templates);

        await tester.tap(find.byTooltip('Apply template'));
        await tester.pump();
        GoRouter.of(tester.element(find.byType(UploadScreen))).pop();
        if (closing) {
          // Part way through the transition the screen is still mounted.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          expect(find.byType(UploadScreen), findsOneWidget);
        } else {
          await tester.pumpAndSettle();
          expect(find.byType(UploadScreen), findsNothing);
        }

        if (fails) {
          templates.loads.single.completeError(Exception('database is locked'));
        } else {
          templates.loads.single.complete(const [
            DocumentTemplate(id: 1, name: 'Power bill'),
          ]);
        }
        await tester.pumpAndSettle();

        expect(find.byType(UploadScreen), findsNothing);
        expect(tester.takeException(), isNull);
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
      },
    );
  }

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
      suggestions: const MetadataSuggestions(
        correspondentId: 1,
        tagIds: [3, 4],
      ),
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
    expect(row.tagsJson, '[3,4]');
    expect(row.serverUrl, 'https://paperless.test');
    expect(row.filePath, startsWith(queueDir.path));
    expect(File(row.filePath).readAsStringSync(), '%PDF-1.4 test');
    expect(visits.all.single.location, '/scan');
  });

  testWidgets('the end of an earlier upload does not close an unsent one', (
    tester,
  ) async {
    var done = false;
    server.replies['GET api/tasks/'] = (_) => jsonReply([
      {'status': done ? 'SUCCESS' : 'PENDING'},
    ]);
    final visits = await pumpUpload(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(UploadScreen)),
    );
    await tester.runAsync(
      () => container
          .read(uploadNotifierProvider('earlier').notifier)
          .uploadFile(
            filePath: filePath,
            filename: 'earlier.pdf',
            isShown: () => false,
          ),
    );
    await tester.pump();
    expect(find.text('Upload'), findsOneWidget);

    done = true;
    await tester.pump(const Duration(seconds: 2));
    await pumpUntil(
      tester,
      () =>
          container.read(uploadNotifierProvider('earlier')).status ==
          UploadStatus.success,
    );
    await tester.pump();

    expect(visits.all, isEmpty);
    expect(find.text('Upload'), findsOneWidget);
  });

  group('a document shared in while an earlier one is on its way', () {
    late Map<String, Completer<ResponseBody>> posts;
    late Map<String, FutureOr<Object>> tasks;

    setUp(() {
      posts = {'invoice.pdf': Completer(), 'next.pdf': Completer()};
      tasks = {};
      server.replies['POST $_postPath'] = (request) =>
          posts[request.uploadedFilename]!.future;
      server.replies['GET api/tasks/'] = (request) async {
        final task = await tasks[request.query['task_id']];
        return task is int
            ? jsonReply({'detail': 'no'}, status: task)
            : jsonReply([
                task ?? {'status': 'PENDING'},
              ]);
      };
    });

    void accept(String name) => posts[name]!.complete(jsonReply(name));

    Future<void> send(WidgetTester tester, String name) async {
      await tester.tap(find.text('Upload'));
      await pumpUntil(
        tester,
        () => server
            .sent('POST', _postPath)
            .any((r) => r.uploadedFilename == name),
        reason: 'the request for $name',
      );
    }

    Future<void> shareNext(WidgetTester tester) async {
      final next = File('${dir.path}/next.pdf')..writeAsStringSync('%PDF next');
      unawaited(
        GoRouter.of(tester.element(find.byType(UploadScreen))).push(
          '/under-test',
          extra: {'filePath': next.path, 'filename': 'next.pdf'},
        ),
      );
      // The earlier screen spins behind this one, so nothing ever settles.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('next.pdf'), findsOneWidget);
    }

    Future<void> back(WidgetTester tester) async {
      GoRouter.of(tester.element(find.text('next.pdf'))).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    /// Long enough for the answer to a status check to reach the screens.
    Future<void> poll(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 2));
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump();
      }
    }

    Future<void> notified(WidgetTester tester) =>
        pumpUntil(tester, () => titles.isNotEmpty, reason: 'a notification');

    Future<List<PendingUpload>> queued() =>
        database.select(database.pendingUploads).get();

    testWidgets('stays open when the earlier one succeeds', (tester) async {
      final visits = await pumpUpload(tester);
      await send(tester, 'invoice.pdf');
      accept('invoice.pdf');
      await pumpUntilFound(tester, find.text('Processing document...'));
      await shareNext(tester);

      tasks['invoice.pdf'] = {'status': 'SUCCESS', 'related_document': '42'};
      await poll(tester);

      expect(visits.all, isEmpty);
      expect(find.text('next.pdf'), findsOneWidget);
      expect(find.text('Upload'), findsOneWidget);
      await notified(tester);
      expect(titles, ['Document processed']);

      await back(tester);
      expect(find.text('Document uploaded successfully!'), findsOneWidget);
      expect(visits.all.single.location, '/scan');
    });

    for (final scanned in [false, true]) {
      testWidgets('leaves a rejected ${scanned ? 'scan' : 'file'} in the '
          'queue', (tester) async {
        final pages = tempDir();
        mockTempDirectory(tester, pages);
        posts['scan.pdf'] = Completer();
        final name = scanned ? 'scan.pdf' : 'invoice.pdf';
        final visits = await pumpUpload(
          tester,
          suggestions: const MetadataSuggestions(correspondentId: 1),
          extra: {
            if (scanned) 'imagePaths': [writeJpeg(pages, 'page-1.jpg')],
          },
        );
        await send(tester, name);
        await shareNext(tester);
        await send(tester, 'next.pdf');

        posts[name]!.complete(jsonReply({'detail': 'no'}, status: 413));
        await notified(tester);

        final row = (await queued()).single;
        expect(row.filename, name);
        expect(row.correspondent, 1);
        expect(row.serverUrl, 'https://paperless.test');
        expect(row.isFailed, isTrue);
        expect(row.lastError, contains('413'));
        expect(row.filePath, startsWith(queueDir.path));
        expect(
          String.fromCharCodes(File(row.filePath).readAsBytesSync()),
          startsWith('%PDF-'),
        );
        expect(titles, ['Upload did not complete']);
        expect(find.text('Uploading...'), findsOneWidget);
        expect(find.text('Upload'), findsNothing);

        accept('next.pdf');
        tasks['next.pdf'] = {'status': 'SUCCESS'};
        await pumpUntil(tester, () => visits.all.isNotEmpty);
        expect(visits.all.single.location, '/scan');
        expect(await queued(), hasLength(1));
      });
    }

    testWidgets(
      'is not touched when the earlier one can no longer be checked',
      (tester) async {
        final visits = await pumpUpload(tester);
        await send(tester, 'invoice.pdf');
        accept('invoice.pdf');
        await pumpUntilFound(tester, find.text('Processing document...'));
        await shareNext(tester);
        final check = Completer<Object>();
        tasks['invoice.pdf'] = check.future;
        await poll(tester);
        await send(tester, 'next.pdf');

        check.complete(401);
        await poll(tester);

        expect(find.text('Uploading...'), findsOneWidget);
        expect(find.text('Upload'), findsNothing);
        expect(visits.all, isEmpty);
        await notified(tester);
        expect((await queued()).single.lastError, contains('Authentication'));
        expect(titles, ['Upload did not complete']);
      },
    );

    for (final (result, title) in [
      ({'status': 'SUCCESS', 'related_document': '42'}, 'Document processed'),
      (
        {'status': 'FAILURE', 'result': 'Cannot read this file'},
        'Upload did not complete',
      ),
    ]) {
      testWidgets('does not hide an earlier ${result['status']}', (
        tester,
      ) async {
        final visits = await pumpUpload(tester);
        await send(tester, 'invoice.pdf');
        accept('invoice.pdf');
        await pumpUntilFound(tester, find.text('Processing document...'));
        await shareNext(tester);
        await send(tester, 'next.pdf');
        accept('next.pdf');
        await poll(tester);

        tasks['invoice.pdf'] = result;
        await notified(tester);

        expect(titles, [title]);
        expect(visits.all, isEmpty);
        final failed = result['status'] == 'FAILURE';
        expect(await queued(), hasLength(failed ? 1 : 0));
      });
    }

    testWidgets('gives way to the outcome of the earlier one', (tester) async {
      final visits = await pumpUpload(tester);
      await send(tester, 'invoice.pdf');
      await shareNext(tester);
      posts['invoice.pdf']!.complete(jsonReply({'detail': 'no'}, status: 413));
      await notified(tester);
      expect(find.textContaining('Upload failed: '), findsNothing);

      await back(tester);

      expect(find.textContaining('Upload failed: '), findsOneWidget);
      expect(find.text('Review'), findsOneWidget);
      expect(visits.all.single.location, '/scan');
      expect(await queued(), hasLength(1));
    });
  });

  testWidgets('a rejected upload whose screen was left goes to the queue', (
    tester,
  ) async {
    final post = Completer<ResponseBody>();
    server.replies['POST $_postPath'] = (_) => post.future;
    await pumpUpload(tester);
    await submit(tester);
    GoRouter.of(tester.element(find.byType(UploadScreen))).pop();
    await tester.pumpAndSettle();

    post.complete(jsonReply({'detail': 'no'}, status: 500));
    await pumpUntil(tester, () => titles.isNotEmpty);

    expect(titles, ['Upload did not complete']);
    final row = (await database.select(database.pendingUploads).get()).single;
    expect(row.isFailed, isTrue);
    expect(File(row.filePath).existsSync(), isTrue);
  });
}
