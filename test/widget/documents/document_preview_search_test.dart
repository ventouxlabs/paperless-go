// The search controls of the document preview, on a fake PDF viewer. The real
// one is covered by pdf_viewer_test.dart.

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/app.dart';
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/api/paperless_api.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/services/document_lock_service.dart';
import 'package:paperless_go/core/theme.dart';
import 'package:paperless_go/features/documents/document_detail_screen.dart';
import 'package:paperless_go/features/documents/document_preview_screen.dart';
import 'package:paperless_go/features/documents/pdf_preview_document.dart';
import 'package:paperless_go/features/search/search_screen.dart';

import '../../helpers/fake_thumbnail_cache.dart';
import '../../helpers/localized_app.dart';
import '../../helpers/screen_harness.dart';

class _PdfApi extends PaperlessApi {
  _PdfApi() : super(Dio());

  @override
  Future<File> downloadDocumentTyped(
    int id,
    String Function(String extension) pathFor, {
    String? originalFileName,
  }) async => File(pathFor('pdf'));
}

class _FakePdf implements PdfPreviewDocument {
  _FakePdf(
    List<String> pages, {
    bool canSearch = true,
    this.missingPageCount = 0,
  })
    : position = ValueNotifier((page: 1, count: pages.length)) {
    if (!canSearch) return;
    search = PdfTextSearch(
      pageCount: pages.length,
      loadText: (page) async => pages[page - 1],
      reveal: (match) =>
          position.value = (page: match.page, count: pages.length),
    );
  }

  bool disposed = false;

  @override
  final int missingPageCount;

  @override
  final ValueNotifier<PdfPagePosition?> position;

  @override
  PdfTextSearch? search;

  @override
  Widget buildView({required Widget Function(Object error) errorBuilder}) =>
      const Text('pages');

  @override
  void dispose() => disposed = true;
}

const _pages = ['Tax and tax', 'nothing here', 'one more TAX'];

void main() {
  setUp(useFakeThumbnailCache);

  Future<void> pumpPreview(
    WidgetTester tester,
    PdfPreviewOpener open, {
    String? query,
    Locale locale = const Locale('en'),
    Size size = const Size(360, 640),
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    mockTempDirectory(tester, tempDir());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          paperlessApiProvider.overrideWithValue(_PdfApi()),
          pdfPreviewOpenerProvider.overrideWithValue(open),
        ],
        child: localizedApp(
          theme: AppTheme.light(),
          locale: locale,
          home: DocumentPreviewScreen(documentId: 7, initialQuery: query),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final inAppBar = find.descendant(
    of: find.byType(AppBar),
    matching: find.byType(TextField),
  );

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(inAppBar, text);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
  }

  bool enabled(WidgetTester tester, String tooltip) =>
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip(tooltip),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed !=
      null;

  testWidgets('searches from the app bar and steps through the matches', (
    tester,
  ) async {
    await pumpPreview(tester, (_) async => _FakePdf(_pages));
    expect(inAppBar, findsNothing);
    expect(find.text('Page 1 of 3'), findsOneWidget);

    await tester.tap(find.byTooltip('Search in document'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(inAppBar).focusNode!.hasFocus, isTrue);
    expect(enabled(tester, 'Next match'), isFalse);

    await type(tester, 'tax');
    expect(find.text('1 of 3'), findsOneWidget);
    expect(find.bySemanticsLabel('Match 1 of 3'), findsOneWidget);

    await tester.tap(find.byTooltip('Next match'));
    await tester.pump();
    expect(find.text('2 of 3'), findsOneWidget);
    expect(find.text('Page 1 of 3'), findsOneWidget);

    // The keyboard's search key goes on as well.
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(find.text('3 of 3'), findsOneWidget);
    expect(find.text('Page 3 of 3'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous match'));
    await tester.pump();
    expect(find.text('2 of 3'), findsOneWidget);
  });

  testWidgets('says when nothing matches, and closing clears the search', (
    tester,
  ) async {
    final pdf = _FakePdf(_pages);
    await pumpPreview(tester, (_) async => pdf);
    await tester.tap(find.byTooltip('Search in document'));
    await tester.pump();
    await type(tester, 'absent');
    expect(find.text('No matches'), findsOneWidget);
    expect(enabled(tester, 'Next match'), isFalse);

    await type(tester, 'tax');
    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(inAppBar, findsNothing);
    expect(pdf.search!.total, 0, reason: 'no highlights may stay behind');
  });

  testWidgets('says when the file has no text', (tester) async {
    await pumpPreview(tester, (_) async => _FakePdf(['', '']), query: 'tax');
    expect(find.text('No searchable text in this file'), findsOneWidget);
  });

  testWidgets('opens with the given term searched', (tester) async {
    await pumpPreview(
      tester,
      (_) async => _FakePdf(['nothing', 'Tax rate 2027']),
      query: '"tax rate"',
    );
    expect(tester.widget<TextField>(inAppBar).controller!.text, 'tax rate');
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.text('1 of 1'), findsOneWidget);
    expect(find.text('Page 2 of 2'), findsOneWidget);
  });

  testWidgets('opens with separate words marked when they are no phrase', (
    tester,
  ) async {
    await pumpPreview(
      tester,
      (_) async => _FakePdf(['nothing', 'Rate of the tax']),
      query: 'type:invoice tax rate',
    );
    expect(tester.widget<TextField>(inAppBar).controller!.text, 'tax rate');
    expect(find.text('1 of 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Next match'));
    await tester.pump();
    expect(find.text('2 of 2'), findsOneWidget);

    // An edit prefers the phrase, and falls back to the words again.
    await type(tester, 'the tax');
    expect(find.text('1 of 1'), findsOneWidget);
    await type(tester, 'tax rat');
    expect(find.text('1 of 2'), findsOneWidget);
    await type(tester, 'tax rate');
    expect(find.text('1 of 2'), findsOneWidget);

    // Typed into an empty field, it is a phrase.
    await type(tester, '');
    await type(tester, 'tax rate');
    expect(find.text('No matches'), findsOneWidget);
  });

  testWidgets('a phrase the preview was opened with stays one when edited', (
    tester,
  ) async {
    await pumpPreview(
      tester,
      (_) async => _FakePdf(['tax rate', 'Rates and tax']),
      query: '"tax rate"',
    );
    expect(find.text('1 of 1'), findsOneWidget);
    await type(tester, 'tax rates');
    expect(find.text('No matches'), findsOneWidget);
    await type(tester, 'tax rat');
    expect(find.text('1 of 1'), findsOneWidget);
  });

  testWidgets('a search opened by hand is for a phrase', (tester) async {
    await pumpPreview(
      tester,
      (_) async => _FakePdf(['Rate of the tax']),
      query: 'tax rate',
    );
    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search in document'));
    await tester.pumpAndSettle();
    await type(tester, 'tax rate');
    expect(find.text('No matches'), findsOneWidget);
  });

  testWidgets('does not open the search without words to look for', (
    tester,
  ) async {
    await pumpPreview(
      tester,
      (_) async => _FakePdf(_pages),
      query: 'tag:unpaid',
    );
    expect(find.text('pages'), findsOneWidget);
    expect(inAppBar, findsNothing);
  });

  for (final (language, message) in [
    ('en', '2 pages could not be loaded. Search may be incomplete.'),
    (
      'fr',
      '2 pages n’ont pas pu être chargées. '
          'La recherche peut être incomplète.',
    ),
  ]) {
    testWidgets('says that pages are missing ($language)', (tester) async {
      await pumpPreview(
        tester,
        (_) async => _FakePdf(_pages, missingPageCount: 2),
        locale: Locale(language),
        size: const Size(320, 640),
        textScale: 2,
      );
      expect(find.text(message), findsOneWidget);
      expect(find.text('pages'), findsOneWidget);
    });
  }

  testWidgets('shows no search control when the viewer cannot search', (
    tester,
  ) async {
    await pumpPreview(
      tester,
      (_) async => _FakePdf(_pages, canSearch: false),
      query: 'tax',
    );
    expect(find.text('pages'), findsOneWidget);
    expect(find.text('Page 1 of 3'), findsOneWidget);
    expect(find.byIcon(Icons.search), findsNothing);
    expect(inAppBar, findsNothing);
  });

  testWidgets('a PDF that cannot be opened shows the error', (tester) async {
    await pumpPreview(
      tester,
      (_) async => throw Exception('damaged'),
      query: 'tax',
    );
    expect(find.text('Failed to load document'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(inAppBar, findsNothing);
  });

  testWidgets('closes the PDF with the screen', (tester) async {
    final pdf = _FakePdf(_pages);
    await pumpPreview(tester, (_) async => pdf, query: 'tax');
    await tester.pumpWidget(const SizedBox());
    expect(pdf.disposed, isTrue);
  });

  for (final textScale in [1.0, 2.0]) {
    testWidgets('French fits a narrow screen at text scale $textScale', (
      tester,
    ) async {
      await pumpPreview(
        tester,
        (_) async => _FakePdf(_pages),
        query: 'tax',
        locale: const Locale('fr'),
        size: const Size(320, 640),
        textScale: textScale,
      );
      // An overflow would fail the test.
      expect(find.text('1 sur 3'), findsOneWidget);
      expect(find.byTooltip('Occurrence suivante'), findsOneWidget);
      final bar = tester.getRect(find.byType(AppBar));
      expect(bar.bottom, greaterThan(tester.getRect(find.text('1 sur 3')).bottom));
    });
  }

  testWidgets('a full-text search carries its term to the preview', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 1000);
    addTearDown(tester.view.reset);
    final dir = tempDir();
    mockTempDirectory(tester, dir);
    mockChannel(
      tester,
      'plugins.it_nomads.com/flutter_secure_storage',
      (call) async => call.method == 'readAll' ? <String, String>{} : null,
    );
    mockChannel(
      tester,
      'dev.fluttercommunity.plus/connectivity',
      (call) async => ['wifi'],
    );
    mockChannel(
      tester,
      'dev.fluttercommunity.plus/connectivity_status',
      (call) async => null,
    );
    final document = {
      'id': 7,
      'title': 'Report',
      'tags': <int>[],
      'created': '2027-03-01',
    };
    final server = FakeServer()
      ..on('GET api/documents/', page([document]))
      ..on('GET api/documents/7/notes/', <Object>[])
      ..on('GET api/documents/7/share_links/', <Object>[])
      ..on('GET api/documents/7/', document)
      ..replies['GET api/documents/7/download/'] = (_) =>
          ResponseBody.fromBytes(
            '%PDF-1.4'.codeUnits,
            200,
            headers: {
              Headers.contentTypeHeader: ['application/pdf'],
              'content-disposition': ['attachment; filename="report.pdf"'],
            },
          );
    final database = memoryDatabase();
    addTearDown(database.close);
    final container = ProviderContainer(
      overrides: [
        ...serverOverrides(server, database),
        documentLockServiceProvider.overrideWithValue(_Unlocked()),
        pdfPreviewOpenerProvider.overrideWithValue(
          (_) async => _FakePdf(['nothing', 'Tax & rate']),
        ),
      ],
    );
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: localizedRouterApp(routerConfig: router),
      ),
    );
    await container.read(authStateProvider.future);
    await tester.pump();
    router.go('/search');
    await pumpUntilFound(tester, find.byType(SearchScreen));

    await tester.enterText(find.byType(TextField), 'tax & rate');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await pumpUntilFound(tester, find.text('Report'));
    await tester.pump(const Duration(seconds: 1)); // The route transition.
    await tester.tap(find.text('Report'));
    await pumpUntilFound(tester, find.byType(DocumentDetailScreen));
    await pumpUntilFound(tester, find.bySemanticsLabel('Preview document'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.bySemanticsLabel('Preview document'));
    await pumpUntilFound(tester, find.text('1 of 1'));
    expect(tester.widget<TextField>(inAppBar).controller!.text, 'tax & rate');
  });
}

class _Unlocked implements DocumentLockService {
  @override
  Future<bool> isLocked(int documentId) async => false;

  @override
  Future<Set<int>> getLockedIds() async => {};

  @override
  Future<void> lock(int documentId) async {}

  @override
  Future<void> unlock(int documentId) async {}
}
