// The PDF viewer with search, on the real PDFium.
//
// `flutter test` does not load native libraries, so these tests load the one
// that scripts/pdfium.sh pins. They fetch it if it is missing, and fail, never
// skip, if that does not work.
@TestOn('linux')
library;

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/api/paperless_api.dart';
import 'package:paperless_go/core/services/pdf_encryption/pdf_password.dart'
    show preparePdfPassword;
import 'package:paperless_go/core/services/pdf_encryption/standard_security_handler.dart';
import 'package:paperless_go/features/documents/document_preview_screen.dart';
import 'package:paperless_go/features/documents/pdf_viewer.dart';
import 'package:pdf/pdf.dart' as pw;
import 'package:pdfrx/pdfrx.dart';

import '../../helpers/localized_app.dart';
import '../../helpers/screen_harness.dart';

typedef _Line = ({double x, double y, String text});

const _phrase = 'invoice number forty two';

/// "Invoice number" ends one line and "forty two" starts the next.
const List<_Line> _wrapped = [
  (x: 40, y: 340, text: 'See the enclosed Invoice number'),
  (x: 40, y: 320, text: 'forty two for all of the details'),
];

Future<Uint8List> _pdf(
  int pageCount, {
  Map<int, List<_Line>> lines = const {},
  Set<int> rotated = const {},
  String? password,
}) async {
  final document = pw.PdfDocument();
  final font = pw.PdfFont.helvetica(document);
  for (var number = 1; number <= pageCount; number++) {
    final page = pw.PdfPage(
      document,
      pageFormat: const pw.PdfPageFormat(300, 400),
      rotate: rotated.contains(number)
          ? pw.PdfPageRotation.rotate90
          : pw.PdfPageRotation.none,
    );
    final graphics = page.getGraphics()..setFillColor(pw.PdfColors.black);
    // Something visible, so that the page is a page even without text.
    graphics
      ..drawRect(10, 10, 5, 5)
      ..fillPath();
    for (final line in lines[number] ?? const <_Line>[]) {
      graphics.drawString(font, 14, line.text, line.x, line.y);
    }
  }
  final encryption = password == null
      ? null
      : StandardSecurityHandler(
          document,
          userPassword: preparePdfPassword(password),
        );
  final bytes = await document.save();
  encryption?.dispose();
  return bytes;
}

/// A PDF with this document catalog and an empty page tree.
Uint8List _bare(String catalog) =>
    _file(['<< $catalog >>', '<< /Type /Pages /Kids [] /Count 0 >>']);

/// A PDF with a page for each text. For null, the page tree refers to a page
/// that is not in the file.
Uint8List _damaged(List<String?> pages) {
  const missing = 999;
  final objects = ['<< /Type /Catalog /Pages 2 0 R >>', '', _helvetica];
  final kids = <int>[];
  for (final text in pages) {
    if (text == null) {
      kids.add(missing);
      continue;
    }
    final content = 'BT /F1 14 Tf 40 340 Td ($text) Tj ET';
    objects
      ..add('<< /Length ${content.length} >>\nstream\n$content\nendstream')
      ..add('<< /Type /Page /Parent 2 0 R /Contents ${objects.length} 0 R >>');
    kids.add(objects.length);
  }
  // The pages inherit their size and font from here.
  objects[1] =
      '<< /Type /Pages /Count ${pages.length} /MediaBox [0 0 300 400] '
      '/Resources << /Font << /F1 3 0 R >> >> '
      '/Kids [${kids.map((kid) => '$kid 0 R').join(' ')}] >>';
  return _file(objects);
}

const _helvetica = '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>';

/// A PDF with these objects, numbered from 1. The first is the catalog.
Uint8List _file(List<String> objects) {
  final file = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (final object in objects) {
    offsets.add(file.length);
    file.write('${offsets.length} 0 obj\n$object\nendobj\n');
  }
  final xref = file.length;
  file.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final offset in offsets) {
    file.write('${'$offset'.padLeft(10, '0')} 00000 n \n');
  }
  file.write('trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n');
  return Uint8List.fromList(file.toString().codeUnits);
}

class _FileApi extends PaperlessApi {
  _FileApi(this.file) : super(Dio());
  final File file;

  @override
  Future<File> downloadDocumentTyped(
    int id,
    String Function(String extension) pathFor, {
    String? originalFileName,
  }) async => file;
}

/// A run of rows in a screenshot that have a colour, and how far it reaches.
typedef _Band = ({int top, int bottom, int left, int right});

void main() {
  const boundary = ValueKey('screenshot');

  setUpAll(() {
    final fetch = Process.runSync('bash', [
      'scripts/pdfium.sh',
      'fetch',
      'linux-x64',
    ]);
    if (fetch.exitCode != 0) {
      fail('scripts/pdfium.sh could not provide PDFium:\n${fetch.stderr}');
    }
    Pdfrx.pdfiumModulePath = File(
      '.dart_tool/hooks_runner/shared/pdfium_dart/build/'
      'chromium_7811/linux-x64/libpdfium.so',
    ).absolute.path;
  });

  Future<void> open(
    WidgetTester tester,
    Uint8List bytes, {
    String? query,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 800);
    addTearDown(tester.view.reset);
    final dir = tempDir();
    mockTempDirectory(tester, dir);
    final file = File('${dir.path}/preview.pdf')..writeAsBytesSync(bytes);
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: ProviderScope(
          overrides: [paperlessApiProvider.overrideWithValue(_FileApi(file))],
          child: localizedApp(
            debugShowCheckedModeBanner: false,
            home: DocumentPreviewScreen(documentId: 7, initialQuery: query),
          ),
        ),
      ),
    );
  }

  /// Lets the engine finish before its files and library go away.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<List<_Band>> bandsOf(WidgetTester tester, Color highlight) async {
    final render = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(boundary),
    );
    late ByteData pixels;
    late int width;
    await tester.runAsync(() async {
      final image = await render.toImage();
      width = image.width;
      pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      image.dispose();
    });
    final wanted = Color.alphaBlend(highlight, Colors.white);
    bool matches(int offset) =>
        (pixels.getUint8(offset) - wanted.r * 255).abs() <= 3 &&
        (pixels.getUint8(offset + 1) - wanted.g * 255).abs() <= 3 &&
        (pixels.getUint8(offset + 2) - wanted.b * 255).abs() <= 3;
    final bands = <_Band>[];
    for (var y = 0; y * width * 4 < pixels.lengthInBytes; y++) {
      final xs = [
        for (var x = 0; x < width; x++)
          if (matches((y * width + x) * 4)) x,
      ];
      if (xs.isEmpty) continue;
      if (bands.isNotEmpty && bands.last.bottom == y - 1) {
        final last = bands.removeLast();
        bands.add((
          top: last.top,
          bottom: y,
          left: xs.first < last.left ? xs.first : last.left,
          right: xs.last > last.right ? xs.last : last.right,
        ));
      } else {
        bands.add((top: y, bottom: y, left: xs.first, right: xs.last));
      }
    }
    return bands;
  }

  Future<void> settleHighlights(WidgetTester tester) async {
    // The scroll to the match, then the rendering of the page it shows.
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('finds a wrapped phrase on far pages and highlights each line', (
    tester,
  ) async {
    // Long enough that progressive loading would leave the last pages out.
    final bytes = await _pdf(300, lines: {150: _wrapped, 300: _wrapped});
    await open(tester, bytes, query: _phrase);
    await pumpUntilFound(tester, find.text('1 of 2'));
    await settleHighlights(tester);
    expect(find.text('Page 150 of 300'), findsOneWidget);

    final lines = await bandsOf(tester, pdfCurrentMatchColor);
    expect(lines, hasLength(2), reason: 'one highlight per line');
    // The page is about 2 pixels per point wide. The words before the phrase on
    // the first line and after it on the second must stay clear.
    expect(lines[0].left, greaterThan(lines[1].right));
    expect(await bandsOf(tester, pdfMatchColor), isEmpty);

    await tester.tap(find.byTooltip('Next match'));
    await settleHighlights(tester);
    expect(find.text('2 of 2'), findsOneWidget);
    expect(find.text('Page 300 of 300'), findsOneWidget);
    expect(await bandsOf(tester, pdfCurrentMatchColor), hasLength(2));
    await close(tester);
  });

  testWidgets('finds an accented word hyphenated at a line end', (
    tester,
  ) async {
    final bytes = await _pdf(
      1,
      lines: {
        1: [
          (x: 40, y: 340, text: 'Une longue pré-'),
          (x: 40, y: 320, text: 'férence à lire, une'),
          (x: 40, y: 280, text: 'PREFERENCE et une bien-'),
          (x: 40, y: 260, text: 'aimée'),
        ],
      },
    );
    await open(tester, bytes, query: 'preference');
    await pumpUntilFound(tester, find.text('1 of 2'));
    await settleHighlights(tester);
    final word = await bandsOf(tester, pdfCurrentMatchColor);
    expect(word, hasLength(2), reason: 'one highlight per line');
    // At 2 pixels per point: only the end of the first line and the start of
    // the second one.
    expect(word[0].left, greaterThan(word[1].left + 60));
    expect(word[1].right, lessThan(240));
    expect(await bandsOf(tester, pdfMatchColor), hasLength(1));

    for (final query in ['bien-aimée', 'bienaimee']) {
      await tester.enterText(find.byType(TextField), query);
      await pumpUntilFound(tester, find.text('1 of 1'));
      await settleHighlights(tester);
      expect(await bandsOf(tester, pdfCurrentMatchColor), hasLength(2));
    }
    await close(tester);
  });

  testWidgets('sets the current match apart from the others', (tester) async {
    final bytes = await _pdf(
      1,
      lines: {
        1: [
          (x: 40, y: 340, text: 'Tax'),
          (x: 40, y: 300, text: 'some tax'),
          (x: 40, y: 260, text: 'nothing'),
          (x: 40, y: 220, text: 'TAX'),
        ],
      },
    );
    await open(tester, bytes, query: 'tax');
    await pumpUntilFound(tester, find.text('1 of 3'));
    await settleHighlights(tester);
    final current = await bandsOf(tester, pdfCurrentMatchColor);
    final others = await bandsOf(tester, pdfMatchColor);
    expect(current, hasLength(1));
    expect(others, hasLength(2));
    expect(current.single.bottom, lessThan(others.first.top));

    await tester.tap(find.byTooltip('Next match'));
    await settleHighlights(tester);
    expect(await bandsOf(tester, pdfCurrentMatchColor), [others.first]);

    await tester.tap(find.byTooltip('Close search'));
    await settleHighlights(tester);
    expect(await bandsOf(tester, pdfCurrentMatchColor), isEmpty);
    expect(await bandsOf(tester, pdfMatchColor), isEmpty);
    await close(tester);
  });

  testWidgets('shows a match found before the pages are laid out', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 800);
    addTearDown(tester.view.reset);
    final dir = tempDir();
    mockTempDirectory(tester, dir);
    const tax = [
      (x: 100.0, y: 220.0, text: 'tax'),
      (x: 100.0, y: 180.0, text: 'tax'),
    ];
    final bytes = await _pdf(9, lines: {5: tax});
    final file = File('${dir.path}/direct.pdf')..writeAsBytesSync(bytes);
    final pdf = (await tester.runAsync(() => openPdfPreview(file.path)))!;
    addTearDown(pdf.dispose);
    await tester.runAsync(() => pdf.search!.search('tax'));
    expect(pdf.search!.total, 2);
    expect(pdf.position.value, isNull);

    // Without the screen, whose own repaints would hide a missing one here.
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: pdf.buildView(errorBuilder: (error) => Text('$error')),
        ),
      ),
    );
    await settleHighlights(tester);
    expect(pdf.position.value, (page: 5, count: 9));
    final first = await bandsOf(tester, pdfCurrentMatchColor);
    final second = await bandsOf(tester, pdfMatchColor);
    expect(first.single.bottom, lessThan(second.single.top));

    pdf.search!.next();
    await settleHighlights(tester);
    expect(await bandsOf(tester, pdfCurrentMatchColor), second);
    await close(tester);
  });

  testWidgets('highlights text in place on a rotated page', (tester) async {
    final bytes = await _pdf(
      1,
      rotated: {1},
      lines: {
        1: [(x: 40, y: 340, text: 'tax')],
      },
    );
    await open(tester, bytes, query: 'tax');
    await pumpUntilFound(tester, find.text('1 of 1'));
    await settleHighlights(tester);
    final band = (await bandsOf(tester, pdfCurrentMatchColor)).single;
    // Turned clockwise, the text runs down the page near its right edge.
    expect(band.bottom - band.top, greaterThan(band.right - band.left));
    expect(band.left, greaterThan(400));
    await close(tester);
  });

  testWidgets('says when the file has no text', (tester) async {
    await open(tester, await _pdf(2), query: 'tax');
    await pumpUntilFound(tester, find.text('No searchable text in this file'));
    expect(find.text('Page 1 of 2'), findsOneWidget);
    await close(tester);
  });

  for (final (where, pages, shown) in [
    ('first', [null, 'nothing', 'some tax'], 3),
    ('middle', ['nothing', null, 'some tax'], 3),
    ('last', ['nothing', 'some tax', null], 2),
  ]) {
    testWidgets('leaves out a $where page that cannot be loaded', (
      tester,
    ) async {
      await open(tester, _damaged(pages), query: 'tax');
      await pumpUntilFound(tester, find.text('1 of 1'));
      await settleHighlights(tester);
      expect(
        find.text('1 page could not be loaded. Search may be incomplete.'),
        findsOneWidget,
      );
      // The number of the page in the file, not among those left.
      expect(find.text('Page $shown of 3'), findsOneWidget);
      expect(await bandsOf(tester, pdfCurrentMatchColor), hasLength(1));
      await close(tester);
    });
  }

  testWidgets('says nothing about pages when all of them load', (tester) async {
    await open(tester, _damaged(['one tax', 'two']), query: 'tax');
    await pumpUntilFound(tester, find.text('1 of 1'));
    expect(find.textContaining('could not be loaded'), findsNothing);
    await close(tester);
  });

  for (final (name, bytes) in [
    ('that needs a password', () => _pdf(1, password: 'secret')),
    (
      'that is cut off',
      () async => Uint8List.sublistView(await _pdf(3), 0, 200),
    ),
    ('that is not a PDF inside', () async => Uint8List.fromList([1, 2, 3])),
    ('that is empty', () async => Uint8List(0)),
    // PDFium opens these two, but finds no pages.
    ('without pages', () async => _bare('/Type /Catalog /Pages 2 0 R')),
    ('without a page tree', () async => _bare('/Type /Catalog')),
    ('whose pages all cannot be loaded', () async => _damaged([null, null])),
  ]) {
    testWidgets('shows an error for a file $name', (tester) async {
      await open(tester, await bytes(), query: 'tax');
      await pumpUntilFound(tester, find.text('Failed to load document'));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await close(tester);
    });
  }
}
