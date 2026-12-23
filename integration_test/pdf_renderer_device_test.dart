// Android's PDF renderer behind the app's platform channel: page sizes, files
// it cannot read, and rendering off the main thread.
//
// flutter test integration_test/pdf_renderer_device_test.dart -d <emulator-id>
//
// `flutter test` uninstalls the debug app afterwards, so use an emulator.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:paperless_go/core/services/pdf_renderer_channel.dart';
import 'package:paperless_go/features/annotate/annotation_export.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';

/// A page to make: its size in points before the rotation is applied.
typedef _PageSpec = ({double width, double height, PdfPageRotation rotation});

Future<Uint8List> _pdf(List<_PageSpec> pages, {int lines = 1}) {
  final doc = PdfDocument();
  for (final page in pages) {
    final canvas = PdfPage(
      doc,
      pageFormat: PdfPageFormat(page.width, page.height),
      rotate: page.rotation,
    ).getGraphics();
    for (var i = 0; i < lines; i++) {
      canvas
        ..drawLine(0, i * page.height / lines, page.width, page.height / 2)
        ..strokePath();
    }
  }
  return doc.save();
}

/// How many times this process has [path] open.
int _openCount(String path) {
  var count = 0;
  for (final entry in Directory('/proc/self/fd').listSync(followLinks: false)) {
    try {
      if (Link(entry.path).targetSync() == path) count++;
    } on FileSystemException {
      // Closed meanwhile, such as the one that lists this directory.
    }
  }
  return count;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const portrait = (
    width: 300.0,
    height: 501.0,
    rotation: PdfPageRotation.none,
  );
  late Directory dir;

  setUp(() async {
    final temp = await getTemporaryDirectory();
    // /data/user/0 is a link, which /proc/self/fd shows resolved.
    dir = Directory(
      temp.createTempSync('renderer_test_').resolveSymbolicLinksSync(),
    );
  });
  tearDown(() => dir.deleteSync(recursive: true));

  File write(String name, List<int> bytes) =>
      File('${dir.path}/$name')..writeAsBytesSync(bytes);

  testWidgets('annotating keeps the size of rotated and mixed pages', (
    tester,
  ) async {
    final source = write(
      'mixed.pdf',
      await _pdf([
        portrait,
        (width: 300, height: 501, rotation: PdfPageRotation.rotate90),
        (width: 612, height: 792, rotation: PdfPageRotation.none),
        (width: 595.28, height: 841.89, rotation: PdfPageRotation.rotate270),
      ]),
    );
    Future<List<Size>> sizes(File file, double scale) async => [
      for (final page in await PdfRendererChannel.renderPages(
        file.path,
        scale: scale,
      ))
        pngSize(page),
    ];
    final inPoints = await sizes(source, 1);
    expect(inPoints.take(3), const [
      Size(300, 501),
      Size(501, 300),
      Size(612, 792),
    ]);
    // Android reports whole points, and has applied the rotation.
    expect(inPoints.last.width, closeTo(841.89, 1));
    expect(inPoints.last.height, closeTo(595.28, 1));

    final pages = await PdfRendererChannel.renderPages(source.path, scale: 2);
    final annotated = write(
      'annotated.pdf',
      await buildAnnotatedPdf(
        compositeImages: pages,
        renderScale: 2,
        jpegQuality: 85,
      ),
    );
    expect(await sizes(annotated, 1), inPoints);
    expect(await PdfRendererChannel.getPageCount(annotated.path), 4);
  });

  testWidgets('a file that cannot be read is closed, and the next one works', (
    tester,
  ) async {
    final damaged = write('damaged.pdf', '%PDF-1.4 nothing else'.codeUnits);
    final good = write('good.pdf', await _pdf([portrait]));
    for (var i = 0; i < 3; i++) {
      await expectLater(
        PdfRendererChannel.renderPages(damaged.path),
        throwsA(isA<PlatformException>()),
      );
      await expectLater(
        PdfRendererChannel.getPageCount(damaged.path),
        throwsA(isA<PlatformException>()),
      );
    }
    await expectLater(
      PdfRendererChannel.renderPages('${dir.path}/missing.pdf'),
      throwsA(isA<PlatformException>()),
    );
    expect(_openCount(damaged.path), 0);

    // The check above can tell an open file.
    final open = good.openSync();
    expect(_openCount(good.path), 1);
    open.closeSync();
    expect(await PdfRendererChannel.renderPages(good.path), hasLength(1));
    expect(_openCount(good.path), 0);
  });

  testWidgets('a page too large to render is reported, and the file closed', (
    tester,
  ) async {
    final file = write('large.pdf', await _pdf([portrait, portrait]));
    await expectLater(
      PdfRendererChannel.renderPages(file.path, scale: 1000),
      throwsA(isA<PlatformException>()),
    );
    expect(_openCount(file.path), 0);
    expect(await PdfRendererChannel.renderPages(file.path), hasLength(2));
  });

  testWidgets('the main thread answers other calls while pages render', (
    tester,
  ) async {
    final file = write(
      'long.pdf',
      await _pdf(List.filled(12, portrait), lines: 300),
    );
    final finished = <String>[];
    // Two at once, which one PdfRenderer at a time must serve in turn.
    final renders = [
      for (var i = 0; i < 2; i++)
        PdfRendererChannel.renderPages(file.path, scale: 3).then((pages) {
          finished.add('render');
          return pages;
        }),
    ];
    await SystemChannels.platform
        .invokeMethod<Object?>('Clipboard.hasStrings', 'text/plain')
        .then((_) => finished.add('other'));
    for (final pages in await Future.wait(renders)) {
      expect(pages, hasLength(12));
    }
    expect(finished, ['other', 'render', 'render']);
  });
}
