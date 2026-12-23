// "Password Protect & Share" and the two compress actions on the document detail
// screen: only the new copy may leave the app, and nothing at all when anything
// fails.
//
// The real protectPdf and compressPdf run here; only the native renderer, the temp directory
// and the share sheet are faked, at their platform channels.
//
// Run: flutter test test/widget/documents/protect_pdf_share_test.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/api/paperless_api.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/database/database_provider.dart';
import 'package:paperless_go/core/models/document.dart';
import 'package:paperless_go/core/services/document_lock_service.dart';
import 'package:paperless_go/core/services/export_destination_providers.dart';
import 'package:paperless_go/core/services/export_destination_service.dart';
import 'package:paperless_go/features/ai_chat/native_chat_providers.dart';
import 'package:paperless_go/features/documents/ai_edit_trail_notifier.dart';
import 'package:paperless_go/features/documents/document_detail_notifier.dart';
import 'package:paperless_go/features/documents/document_detail_screen.dart';
import 'package:saf/saf.dart';

import '../../helpers/fake_saf.dart';
import '../../helpers/fake_thumbnail_cache.dart';
import '../../helpers/localized_app.dart';
import '../../unit/services/pdf_encryption/qpdf.dart';

const _doc = Document(id: 7, title: 'Medical report');
const _renderer = MethodChannel('com.ventoux.paperlessgo/pdf_renderer');
const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');
const _share = MethodChannel('dev.fluttercommunity.plus/share');

const _action = 'Password Protect & Share';
const _progress = 'Protecting...';

class _FakeDetail extends DocumentDetail {
  @override
  Future<Document> build(int id) async => _doc;
}

class _NoTrail extends AiEditTrail {
  @override
  Future<List<AiEditEntry>> build(int documentId) async => const [];
}

class _FakeLocks implements DocumentLockService {
  _FakeLocks({required this.locked});
  final bool locked;

  @override
  Future<bool> isLocked(int documentId) async => locked;

  @override
  Future<Set<int>> getLockedIds() async => locked ? {_doc.id} : {};

  @override
  Future<void> lock(int documentId) async {}

  @override
  Future<void> unlock(int documentId) async {}
}

/// Downloads a file with [extension], or fails.
class _DownloadApi extends PaperlessApi {
  _DownloadApi(this.extension) : super(Dio());
  final String? extension;

  @override
  Future<File> downloadDocumentTyped(
    int id,
    String Function(String extension) pathFor, {
    String? originalFileName,
  }) async {
    final file = File(pathFor(extension ?? 'pdf'))..writeAsStringSync('%PDF');
    if (extension == null) {
      throw DioException.connectionError(
          requestOptions: RequestOptions(), reason: 'down');
    }
    return file;
  }
}

PaperlessApi _offlineApi() {
  final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) =>
        handler.resolve(Response(requestOptions: options, statusCode: 200)),
  ));
  return PaperlessApi(dio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Directory temp;
  late File original;
  late int downloads;
  late int renders;

  /// Paths passed to the share sheet, and what each file held at that moment.
  late List<String> sharedPaths;
  late List<String> sharedContents;

  /// Whether the downloaded original was still there at that moment.
  late bool originalAtShare;

  /// Holds back or fails the native page rendering.
  Future<void> Function()? onRender;
  late bool shareFails;

  /// What the native renderer returns.
  late List<Uint8List> pages;

  /// The download folder that "Compress & Save" writes to.
  late FakeSaf saf;

  late FakeThumbnailCache thumbnails;

  setUp(() {
    thumbnails = useFakeThumbnailCache();
    temp = Directory.systemTemp.createTempSync('protect_share_');
    original = File('${temp.path}/7_Medical report.pdf')
      ..writeAsStringSync('%PDF-1.4 the unprotected original');
    downloads = 0;
    renders = 0;
    sharedPaths = [];
    sharedContents = [];
    originalAtShare = false;
    onRender = null;
    shareFails = false;

    final page = img.encodePng(img.Image(width: 20, height: 30));
    pages = [page];
    FlutterSecureStorage.setMockInitialValues(
        {'downloads_uri': pickedTreeUri, 'downloads_name': 'Download'});
    saf = FakeSaf()..permissions = [grantFor(persistedTreeUri)];
    messenger.setMockMethodCallHandler(_renderer, (call) async {
      expect((call.arguments as Map)['filePath'], original.path);
      renders++;
      await onRender?.call();
      return pages;
    });
    messenger.setMockMethodCallHandler(_pathProvider, (_) async => temp.path);
    messenger.setMockMethodCallHandler(_share, (call) async {
      final args = call.arguments as Map;
      expect(call.method, 'shareFiles');
      expect(args['mimeTypes'], ['application/pdf']);
      originalAtShare = original.existsSync();
      for (final path in (args['paths'] as List).cast<String>()) {
        sharedPaths.add(path);
        sharedContents.add(latin1.decode(File(path).readAsBytesSync()));
      }
      if (shareFails) throw PlatformException(code: 'share-secret-detail');
      return 'success';
    });
  });

  tearDown(() {
    for (final channel in [_renderer, _pathProvider, _share]) {
      messenger.setMockMethodCallHandler(channel, null);
    }
    temp.deleteSync(recursive: true);
  });

  List<String> protectedFiles() => [
        for (final file in temp.listSync())
          if (file.path.contains('/protected_')) file.path,
      ];

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> pumpDetail(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    bool locked = false,
    Future<String> Function()? download,
    PaperlessApi? api,
    GoRouter? router,
  }) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        paperlessApiProvider.overrideWithValue(api ?? _offlineApi()),
        documentLockServiceProvider
            .overrideWithValue(_FakeLocks(locked: locked)),
        documentDetailProvider(_doc.id).overrideWith(_FakeDetail.new),
        documentDownloadProvider(_doc.id, _doc.title).overrideWith((ref) {
          downloads++;
          return download?.call() ?? Future.value(original.path);
        }),
        appDatabaseProvider.overrideWith((ref) {
          final db = AppDatabase(NativeDatabase.memory());
          ref.onDispose(db.close);
          return db;
        }),
        aiEditTrailProvider(_doc.id).overrideWith(_NoTrail.new),
        chatAvailableProvider.overrideWithValue(false),
        exportDestinationServiceProvider
            .overrideWithValue(ExportDestinationService(
          storage: SecureStorageService(storage: const FlutterSecureStorage()),
          saf: saf,
        )),
        tagsProvider.overrideWith((ref) async => const {}),
        correspondentsProvider.overrideWith((ref) async => const {}),
        documentTypesProvider.overrideWith((ref) async => const {}),
        storagePathsProvider.overrideWith((ref) async => const {}),
      ],
      child: router != null
          ? localizedRouterApp(routerConfig: router)
          : localizedApp(
              locale: locale,
              home: DocumentDetailScreen(documentId: _doc.id),
            ),
    ));
    await settle(tester);
  }

  Future<void> openDialog(
    WidgetTester tester, {
    String more = 'More actions',
    String action = _action,
  }) async {
    await tester.tap(find.byTooltip(more));
    await settle(tester);
    await tester.scrollUntilVisible(find.text(action), 100,
        scrollable: find.byType(Scrollable).last);
    await settle(tester);
    await tester.tap(find.text(action));
    await settle(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
  }

  Finder shareButton() => find.descendant(
      of: find.byType(AlertDialog), matching: find.byType(FilledButton));

  Future<void> submit(
      WidgetTester tester, String password, String confirm) async {
    await tester.enterText(find.byType(TextFormField).first, password);
    await tester.enterText(find.byType(TextFormField).last, confirm);
    await tester.tap(shareButton());
    await tester.pump();
  }

  /// Real files and an isolate are involved, so let real time pass until
  /// [done], then finish the animations.
  Future<void> waitFor(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 1500 && !done(); i++) {
      await tester
          .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(done(), isTrue, reason: 'timed out');
    await settle(tester);
  }

  void expectNothingSharedOrLeft() {
    expect(sharedPaths, isEmpty);
    expect(protectedFiles(), isEmpty);
    expect(find.text(_progress), findsNothing);
  }

  // Keep this first: the real cache is created by the first screen in a file.
  testWidgets('the thumbnail leaves no timer behind', (tester) async {
    await pumpDetail(tester);
    // Real time, in which a real disk cache would finish reading and start its
    // cleanup timer. Under load that happens by chance in any of these tests.
    for (var i = 0; i < 50; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    expect(thumbnails.requested, [endsWith('documents/7/thumb/?v=0')]);
  });

  testWidgets('the action opens a dialog that says text is lost',
      (tester) async {
    await pumpDetail(tester);
    await openDialog(tester);
    expect(find.textContaining('can no longer be selected'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(downloads, 0);
    expectNothingSharedOrLeft();
  });

  testWidgets('both fields are obscured until revealed', (tester) async {
    await pumpDetail(tester);
    await openDialog(tester);
    List<bool> obscured() => [
          for (final field in tester.widgetList<EditableText>(find.descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(EditableText))))
            field.obscureText,
        ];
    expect(obscured(), [true, true]);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(obscured(), [false, false]);
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(obscured(), [true, true]);
  });

  testWidgets('empty, mismatched and unsupported passwords are blocked',
      (tester) async {
    await pumpDetail(tester);
    await openDialog(tester);
    for (final (password, confirm, message) in [
      ('', '', 'Enter a password'),
      ('secret', '', 'The passwords do not match'),
      ('secret', 'Secret', 'The passwords do not match'),
      (
        'пароль',
        'пароль',
        'Use only Latin letters, digits and common symbols',
      ),
    ]) {
      await submit(tester, password, confirm);
      await settle(tester);
      expect(find.text(message), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    }
    expect(downloads, 0);
    expect(renders, 0);
    expectNothingSharedOrLeft();
  });

  qpdfTestWidgets('the shared copy opens with exactly the typed password',
      (tester) async {
    const password = ' Pa ss"Wörd%1 ';
    await pumpDetail(tester);
    await openDialog(tester);
    await submit(tester, password, password);
    await waitFor(tester, () => sharedContents.isNotEmpty);

    final pdf = latin1.encode(sharedContents.single);
    expect(qpdfCheck(pdf, password).exitCode, 0);
    for (final other in [password.trim(), password.toLowerCase()]) {
      expectQpdfRejects(pdf, other);
    }
    await waitFor(tester, () => protectedFiles().isEmpty);
  });

  testWidgets('shares only the encrypted copy, then deletes it',
      (tester) async {
    final rendering = Completer<void>();
    onRender = () => rendering.future;
    await pumpDetail(tester);
    await openDialog(tester);
    await submit(tester, 'secret', 'secret');
    await waitFor(tester, () => renders == 1);
    // Longer than a default snackbar stays up.
    await tester.pump(const Duration(seconds: 10));
    await settle(tester);
    expect(find.text(_progress), findsOneWidget);

    rendering.complete();
    await waitFor(
        tester, () => sharedPaths.isNotEmpty && protectedFiles().isEmpty);

    expect(sharedPaths, hasLength(1));
    expect(sharedPaths.single, startsWith('${temp.path}/protected_'));
    expect(sharedPaths.single, isNot(original.path));
    expect(sharedContents.single, contains('/Encrypt '));
    expect(sharedContents.single, contains('/CFM/AESV3'));
    expect(sharedContents.single, isNot(contains('the unprotected original')));
    expect(originalAtShare, isFalse);
    expect(temp.listSync(), isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a failed render shares nothing and says so', (tester) async {
    onRender = () async => throw PlatformException(
        code: 'RENDER_ERROR', message: '/data/internal/path');
    await pumpDetail(tester);
    await openDialog(tester);
    await submit(tester, 'secret', 'secret');
    await waitFor(tester,
        () => find.textContaining('protection failed').evaluate().isNotEmpty);
    expect(
        find.text('Password protection failed: An unexpected error occurred.'),
        findsOneWidget);
    expectNothingSharedOrLeft();
    expect(temp.listSync(), isEmpty);
  });

  testWidgets('a failed download uses the API error message', (tester) async {
    await pumpDetail(
      tester,
      download: () async => throw DioException.connectionError(
          requestOptions: RequestOptions(path: '/secret'), reason: 'down'),
    );
    await openDialog(tester);
    await submit(tester, 'secret', 'secret');
    await waitFor(tester,
        () => find.textContaining('protection failed').evaluate().isNotEmpty);
    expect(find.textContaining('unexpected error'), findsNothing);
    expect(find.textContaining('/secret'), findsNothing);
    expect(renders, 0);
    expectNothingSharedOrLeft();
  });

  testWidgets('a document that is not a PDF is refused', (tester) async {
    await pumpDetail(tester, download: () async => '${temp.path}/7_note.txt');
    await openDialog(tester);
    await submit(tester, 'secret', 'secret');
    await waitFor(
        tester, () => find.textContaining("isn't a PDF").evaluate().isNotEmpty);
    expect(renders, 0);
    expectNothingSharedOrLeft();
  });

  testWidgets('a share sheet failure is reported and the copy deleted',
      (tester) async {
    shareFails = true;
    await pumpDetail(tester);
    await openDialog(tester);
    await submit(tester, 'secret', 'secret');
    await waitFor(tester,
        () => find.textContaining('protection failed').evaluate().isNotEmpty);
    expect(sharedPaths, isNot(contains(original.path)));
    expect(find.textContaining('share-secret-detail'), findsNothing);
    await waitFor(tester, () => protectedFiles().isEmpty);
    expect(temp.listSync(), isEmpty);
  });

  testWidgets('locking the document meanwhile stops the share', (tester) async {
    final rendering = Completer<void>();
    onRender = () => rendering.future;
    await pumpDetail(tester);
    await openDialog(tester);
    await submit(tester, 'secret', 'secret');
    await waitFor(tester, () => renders == 1);

    await tester.tap(find.byTooltip('More actions'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Lock Document'), 100,
        scrollable: find.byType(Scrollable).last);
    await settle(tester);
    await tester.tap(find.text('Lock Document'));
    await settle(tester);
    expect(find.text('This document is locked'), findsOneWidget);

    rendering.complete();
    await waitFor(tester, () => find.text(_progress).evaluate().isEmpty);
    await waitFor(tester, () => protectedFiles().isEmpty);
    expectNothingSharedOrLeft();
    expect(temp.listSync(), isEmpty);
  });

  testWidgets('a locked document does not offer the action', (tester) async {
    await pumpDetail(tester, locked: true);
    expect(find.text('This document is locked'), findsOneWidget);
    expect(find.byTooltip('More actions'), findsNothing);
  });

  Future<void> compress(WidgetTester tester, String action,
      [String quality = 'Medium']) async {
    await tester.tap(find.byTooltip('More actions'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text(action), 100,
        scrollable: find.byType(Scrollable).last);
    await settle(tester);
    await tester.tap(find.text(action));
    await settle(tester);
    await tester.tap(find.text(quality));
    await tester.pump();
  }

  testWidgets('compress and share sends the compressed copy', (tester) async {
    await pumpDetail(tester);
    await compress(tester, 'Compress & Share');
    await waitFor(tester, () => sharedPaths.isNotEmpty);
    expect(sharedPaths.single, startsWith('${temp.path}/compressed_'));
    expect(sharedContents.single, startsWith('%PDF'));
    expect(originalAtShare, isFalse);
    expect(temp.listSync(), isEmpty);
  });

  testWidgets('sharing keeps the original until the share sheet closes',
      (tester) async {
    await pumpDetail(tester);
    // While the sheet is open, nothing has been deleted yet.
    final sheetClosed = Completer<void>();
    messenger.setMockMethodCallHandler(_share, (call) async {
      sharedPaths.addAll(((call.arguments as Map)['paths'] as List).cast());
      await sheetClosed.future;
      return 'success';
    });
    await tester.tap(find.byTooltip('Share'));
    await waitFor(tester, () => sharedPaths.isNotEmpty);
    expect(sharedPaths, [original.path]);
    expect(original.existsSync(), isTrue);

    sheetClosed.complete();
    await settle(tester);
    expect(temp.listSync(), isEmpty);
  });

  testWidgets('a failed share still deletes the original', (tester) async {
    shareFails = true;
    await pumpDetail(tester);
    await tester.tap(find.byTooltip('Share'));
    await waitFor(tester, () => sharedPaths.isNotEmpty);
    expect(originalAtShare, isTrue);
    expect(temp.listSync(), isEmpty);
  });

  testWidgets('saving deletes the temporary copies only once they are saved',
      (tester) async {
    late List<String> tempAtPaste;
    saf.onPaste =
        (_) => tempAtPaste = [for (final f in temp.listSync()) f.path];
    await pumpDetail(tester);
    await compress(tester, 'Compress & Save');
    await waitFor(tester, () => saf.pasted.isNotEmpty);
    expect(tempAtPaste, [saf.pasted.single.src]);
    expect(saf.pasted.single.src, startsWith('${temp.path}/compressed_'));
    expect(temp.listSync(), isEmpty);
  });

  Future<void> choose(WidgetTester tester, String action) async {
    await tester.tap(find.byTooltip('More actions'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text(action), 100,
        scrollable: find.byType(Scrollable).last);
    await settle(tester);
    await tester.tap(find.text(action));
    await tester.pump();
  }

  testWidgets('saving to a folder deletes the original only once it is saved',
      (tester) async {
    late List<String> tempAtPaste;
    saf.onPaste =
        (_) => tempAtPaste = [for (final f in temp.listSync()) f.path];
    await pumpDetail(tester);
    await choose(tester, 'Save to folder');
    await waitFor(tester, () => saf.pasted.isNotEmpty);
    expect(saf.pasted.single.src, original.path);
    expect(saf.pasted.single.name, 'Medical report.pdf');
    expect(tempAtPaste, [original.path]);
    expect(temp.listSync(), isEmpty);
  });

  testWidgets('a failed save to a folder deletes the original too',
      (tester) async {
    saf.pasteError = const SafIoException(persistedTreeUri, 'full');
    await pumpDetail(tester);
    await choose(tester, 'Save to folder');
    await waitFor(tester, () => temp.listSync().isEmpty);
    expect(downloads, 1);
    expect(saf.pasted, isEmpty);
    expect(find.textContaining('could not be written'), findsOneWidget);
  });

  group('annotating', () {
    List<String> downloaded() => [
          for (final entry in temp.listSync(recursive: true))
            if (entry is File && entry.path != original.path) entry.path,
        ];

    testWidgets('hands the download to the screen that deletes it',
        (tester) async {
      Map<String, dynamic>? extra;
      final router = GoRouter(routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => DocumentDetailScreen(documentId: _doc.id),
        ),
        GoRoute(
          path: '/annotate',
          builder: (_, state) {
            extra = state.extra as Map<String, dynamic>;
            return const SizedBox();
          },
        ),
      ]);
      addTearDown(router.dispose);
      await pumpDetail(tester, api: _DownloadApi('pdf'), router: router);
      await choose(tester, 'Annotate');
      await waitFor(tester, () => extra != null);
      expect(extra!['pdfPath'], endsWith('/annotate_7.pdf'));
      expect(downloaded(), [extra!['pdfPath']]);
    });

    // Not a PDF, and a download that failed after writing part of the file.
    for (final extension in ['txt', null]) {
      testWidgets('leaves nothing when the download is ${extension ?? 'cut'}',
          (tester) async {
        await pumpDetail(tester, api: _DownloadApi(extension));
        await choose(tester, 'Annotate');
        await waitFor(
            tester, () => find.byType(SnackBar).evaluate().isNotEmpty);
        expect(downloaded(), isEmpty);
        expect(Directory('${temp.path}/exports').listSync(), isEmpty);
      });
    }
  });

  for (final action in ['Compress & Share', 'Compress & Save']) {
    testWidgets('$action with an unreadable page sends nothing and says so',
        (tester) async {
      // The empty page makes the decoder throw an Error if it gets that far.
      pages = [pages.single, Uint8List(0), pages.single];
      await pumpDetail(tester);
      await compress(tester, action);
      await waitFor(tester,
          () => find.textContaining('Compress failed').evaluate().isNotEmpty);
      expect(find.text('Compress failed: An unexpected error occurred.'),
          findsOneWidget);
      expect(find.text('Compressing...'), findsNothing);
      expect(renders, 1);
      expect(sharedPaths, isEmpty);
      expect(saf.pasted, isEmpty);
      expect(temp.listSync(), isEmpty);
    });
  }

  for (final (label, quality) in [
    ('Low (smallest file)', 30),
    ('Medium', 60),
    ('High (best quality)', 85),
  ]) {
    testWidgets('compressing at $label encodes pages at $quality',
        (tester) async {
      final page = img.Image(width: 20, height: 30);
      for (final pixel in page) {
        pixel.setRgb(pixel.x * 12, pixel.y * 8, (pixel.x * pixel.y) % 256);
      }
      pages = [img.encodePng(page)];
      await pumpDetail(tester);
      await compress(tester, 'Compress & Share', label);
      await waitFor(tester, () => sharedContents.isNotEmpty);
      expect(
          sharedContents.single,
          contains(
              latin1.decode(img.encodeJpg(page, quality: quality))));
    });
  }

  testWidgets('the dialog is in French and fits a narrow screen',
      (tester) async {
    tester.view.physicalSize = const Size(320, 560);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpDetail(tester, locale: const Locale('fr'));
    await openDialog(tester,
        more: 'Autres actions', action: 'Protéger par mot de passe et partager');
    expect(find.textContaining('ne peut plus être sélectionné'), findsOneWidget);
    expect(find.text('Mot de passe'), findsOneWidget);
    expect(find.text('Confirmer le mot de passe'), findsOneWidget);
    expect(find.byTooltip('Afficher le mot de passe'), findsOneWidget);
    await submit(tester, '', '');
    await settle(tester);
    expect(find.text('Saisissez un mot de passe'), findsOneWidget);
    await submit(tester, 'a', 'b');
    await settle(tester);
    expect(find.text('Les mots de passe ne correspondent pas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
