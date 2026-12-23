// Annotating a PDF: what is drawn lands in the exported file where it was on
// screen, pages keep their size, and no temporary file outlives its use.
//
// Only the native renderer, the temp directory, the share sheet and the folder
// plugin are faked.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/services/export_destination_providers.dart';
import 'package:paperless_go/core/services/export_destination_service.dart';
import 'package:paperless_go/core/services/export_temp_files.dart';
import 'package:paperless_go/features/annotate/annotate_screen.dart';
import 'package:paperless_go/features/annotate/annotation_painter.dart';
import 'package:saf/saf.dart';

import '../../helpers/fake_saf.dart';
import '../../helpers/localized_app.dart';
import '../../helpers/screen_harness.dart';

/// Page sizes in points: portrait, and one that is landscape once rotated.
const _portrait = Size(150, 210);
const _landscape = Size(240, 120);

/// Shown at a third of its pixels, so mixing up the two units shows clearly.
const _large = Size(600, 840);

Uint8List _blank(Size points) => img.encodePng(
      img.fill(
        img.Image(
          width: (points.width * 2).toInt(),
          height: (points.height * 2).toInt(),
        ),
        color: img.ColorRgb8(255, 255, 255),
      ),
    );

typedef _Page = ({List<num> box, img.Image image});

/// The pages of [pdf], in order: the size in points, and the image on it.
List<_Page> _pagesOf(String pdf) {
  final boxes = RegExp(r'/MediaBox\s*\[([^\]]*)\]').allMatches(pdf).toList();
  final images = RegExp('stream\n(\xFF\xD8.*?)\nendstream', dotAll: true)
      .allMatches(pdf)
      .toList();
  expect(images, hasLength(boxes.length));
  return [
    for (final (i, box) in boxes.indexed)
      (
        box: box[1]!.trim().split(RegExp(r'\s+')).map(num.parse).toList(),
        image: img.decodeJpg(latin1.encode(images[i][1]!))!,
      ),
  ];
}

/// The box, in pixels, around everything that is not white.
Rect _inkOf(img.Image image) {
  Rect? ink;
  for (final pixel in image) {
    if (pixel.g > 128 && pixel.b > 128) continue;
    final dot = Rect.fromLTWH(pixel.x * 1.0, pixel.y * 1.0, 1, 1);
    ink = ink?.expandToInclude(dot) ?? dot;
  }
  return ink!;
}

void _expectNear(Rect actual, Rect expected) {
  for (final (a, e) in [
    (actual.left, expected.left),
    (actual.top, expected.top),
    (actual.right, expected.right),
    (actual.bottom, expected.bottom),
  ]) {
    expect(a, closeTo(e, 2), reason: '$actual instead of $expected');
  }
}

void main() {
  late Directory temp;
  late File source;
  late FakeSaf saf;

  /// What was shared: where it was, and what it held at that moment.
  late List<String> sharedPaths;
  late List<String> shared;
  late Future<void> Function() onShare;

  List<String> filesLeft() => [
        for (final entry in temp.listSync(recursive: true))
          if (entry is File) entry.path,
      ];

  Future<void> open(WidgetTester tester, List<Uint8List> pages) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.reset);
    temp = tempDir();
    sharedPaths = [];
    shared = [];
    onShare = () async {};
    FlutterSecureStorage.setMockInitialValues(
        {'downloads_uri': pickedTreeUri, 'downloads_name': 'Download'});
    saf = FakeSaf()..permissions = [grantFor(persistedTreeUri)];
    mockTempDirectory(tester, temp);
    mockChannel(tester, 'com.ventoux.paperlessgo/pdf_renderer', (call) async {
      expect((call.arguments as Map)['scale'], 2.0, reason: '144 DPI');
      return pages;
    });
    mockChannel(tester, 'dev.fluttercommunity.plus/share', (call) async {
      final path = ((call.arguments as Map)['paths'] as List).single as String;
      sharedPaths.add(path);
      shared.add(latin1.decode(File(path).readAsBytesSync()));
      await onShare();
      return 'success';
    });
    source = File('${(await createExportDirectory()).path}/annotate_7.pdf')
      ..writeAsStringSync('%PDF');
    await tester.pumpWidget(ProviderScope(
      overrides: [
        exportDestinationServiceProvider
            .overrideWithValue(ExportDestinationService(
          storage: SecureStorageService(storage: const FlutterSecureStorage()),
          saf: saf,
        )),
      ],
      child: localizedApp(
        home: AnnotateScreen(pdfPath: source.path, title: 'Bill'),
      ),
    ));
    await pumpUntilFound(tester, find.byType(InteractiveViewer));
  }

  /// Where the page is on screen, worked out without the app's own code.
  Rect shownPage(WidgetTester tester, Size points) {
    final canvas = tester.getRect(find.byType(InteractiveViewer));
    final scale = [
      canvas.width / points.width,
      canvas.height / points.height,
    ].reduce((a, b) => a < b ? a : b);
    return Rect.fromCenter(
      center: canvas.center,
      width: points.width * scale,
      height: points.height * scale,
    );
  }

  /// Drags over part of the page: [part] is in fractions of its size.
  Future<void> drag(WidgetTester tester, Size points, Rect part) async {
    final page = shownPage(tester, points);
    Offset at(Offset p) =>
        page.topLeft + Offset(p.dx * page.width, p.dy * page.height);
    final from = at(part.topLeft);
    final to = at(part.bottomRight);
    // A stroke starts where the finger has moved far enough to be a drag.
    final gesture = await tester.startGesture(from - const Offset(40, 0));
    await gesture.moveTo(from);
    await gesture.moveTo(Offset.lerp(from, to, 0.5)!);
    await gesture.moveTo(to);
    await gesture.up();
    await tester.pump();
  }

  Future<List<_Page>> share(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Share'));
    await pumpUntil(tester, () => shared.isNotEmpty);
    return _pagesOf(shared.last);
  }

  testWidgets('redactions cover what they covered on screen, on every page',
      (tester) async {
    await open(tester, [_blank(_portrait), _blank(_landscape)]);
    const onFirst = Rect.fromLTRB(0.2, 0.1, 0.7, 0.3);
    const onSecond = Rect.fromLTRB(0.5, 0.25, 0.75, 0.75);
    await tester.tap(find.text('Redact'));
    await tester.pump();
    await drag(tester, _portrait, onFirst);
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pump();
    await drag(tester, _landscape, onSecond);

    final pages = await share(tester);
    expect(pages, hasLength(2));
    for (final (i, (points, part)) in [
      (_portrait, onFirst),
      (_landscape, onSecond),
    ].indexed) {
      expect(pages[i].box, [0, 0, points.width, points.height]);
      final image = pages[i].image;
      expect(Size(image.width * 1.0, image.height * 1.0), points * 2);
      _expectNear(
        _inkOf(image),
        Rect.fromLTRB(
          part.left * image.width,
          part.top * image.height,
          part.right * image.width,
          part.bottom * image.height,
        ),
      );
    }
  });

  testWidgets('a pen line is as thick on the page as on screen',
      (tester) async {
    await open(tester, [_blank(_large)]);
    // Seven screen pixels, the thickest.
    await tester.tap(find.bySemanticsLabel('Stroke width 7'));
    await tester.pump();
    final shown = shownPage(tester, _large);
    await drag(tester, _large, const Rect.fromLTRB(0.25, 0.5, 0.75, 0.5));

    final page = (await share(tester)).single;
    final pixels = page.image.width / shown.width;
    final ink = _inkOf(page.image);
    expect(ink.height, closeTo(7 * pixels, 1.5));
    expect(ink.center.dy, closeTo(page.image.height / 2, 1.5));
    expect(ink.width,
        closeTo(0.5 * page.image.width + 7 * pixels, 2));
  });

  testWidgets('drawing stays in place when the canvas changes size',
      (tester) async {
    await open(tester, [_blank(_portrait)]);
    await tester.tap(find.text('Redact'));
    await tester.pump();
    const part = Rect.fromLTRB(0.2, 0.1, 0.7, 0.3);
    await drag(tester, _portrait, part);
    // The device is turned.
    tester.view.physicalSize = const Size(800, 400);
    await tester.pump();

    final page = shownPage(tester, _portrait);
    final canvas = tester.getRect(find.byType(InteractiveViewer));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is AnnotationPainter,
      ),
      paints
        ..something((method, arguments) {
          if (method != #clipRect) return false;
          _expectNear(arguments.first as Rect, page.shift(-canvas.topLeft));
          return true;
        }),
    );
    final image = (await share(tester)).single.image;
    _expectNear(
      _inkOf(image),
      Rect.fromLTRB(
        part.left * image.width,
        part.top * image.height,
        part.right * image.width,
        part.bottom * image.height,
      ),
    );
  });

  testWidgets('the shared copy stays until the share sheet closes',
      (tester) async {
    await open(tester, [_blank(_portrait)]);
    final closed = Completer<void>();
    onShare = () => closed.future;
    await share(tester);
    expect(sharedPaths.single, endsWith('/annotated.pdf'));
    expect(filesLeft(), unorderedEquals([source.path, sharedPaths.single]));

    // Leaving the screen meanwhile takes only the downloaded copy.
    await tester.pumpWidget(const SizedBox());
    expect(filesLeft(), sharedPaths);
    closed.complete();
    await tester.pump();
    await tester.pump();
    expect(filesLeft(), isEmpty);
  });

  testWidgets('a failed share deletes the copy and says so', (tester) async {
    await open(tester, [_blank(_portrait)]);
    onShare = () async => throw PlatformException(code: 'no');
    await share(tester);
    await pumpUntilFound(tester, find.textContaining('Share failed'));
    expect(filesLeft(), [source.path]);
  });

  for (final fails in [false, true]) {
    testWidgets(
        'saving to a folder deletes the copy ${fails ? 'on failure' : 'after'}',
        (tester) async {
      await open(tester, [_blank(_portrait)]);
      late List<String> during;
      saf.onPaste = (_) => during = filesLeft();
      if (fails) saf.pasteError = const SafIoException(persistedTreeUri, 'full');
      await tester.tap(find.byTooltip('Save to folder'));
      await pumpUntil(tester, () => filesLeft().length == 2);
      await pumpUntil(tester, () => filesLeft().length == 1);
      expect(during, hasLength(2), reason: 'still there while it is copied');
      expect(filesLeft(), [source.path]);
      expect(saf.pasted, hasLength(fails ? 0 : 1));
    });
  }

  testWidgets('a page that cannot be read shares nothing', (tester) async {
    final page = _blank(_portrait);
    await open(tester, [page, page.sublist(0, page.length ~/ 2)]);
    await tester.tap(find.byTooltip('Share'));
    await pumpUntilFound(tester, find.textContaining('Share failed'));
    expect(shared, isEmpty);
    expect(filesLeft(), [source.path]);
  });

  testWidgets('closing the screen deletes the downloaded copy', (tester) async {
    await open(tester, [_blank(_portrait)]);
    expect(filesLeft(), [source.path]);
    await tester.pumpWidget(const SizedBox());
    expect(filesLeft(), isEmpty);
  });
}
