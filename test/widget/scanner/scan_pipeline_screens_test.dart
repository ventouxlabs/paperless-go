// Page review, enhancement and PDF preview, run on real image files with the
// real processing isolates and PDF generator.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:paperless_go/features/scanner/enhance_screen.dart';
import 'package:paperless_go/features/scanner/pdf_preview_screen.dart';
import 'package:paperless_go/features/scanner/processing/presets.dart';
import 'package:paperless_go/features/scanner/providers/selected_preset_provider.dart';
import 'package:paperless_go/features/scanner/scan_review_screen.dart';

import '../../helpers/screen_harness.dart';

class _Preset extends SelectedPresetNotifier {
  _Preset(this.preset);
  final ProcessingPreset preset;

  @override
  ProcessingPreset build() => preset;
}

List<Override> _preset(ProcessingPreset preset) => [
  selectedPresetProvider.overrideWith(() => _Preset(preset)),
];

(int, int) _size(String path) {
  final image = img.decodeImage(File(path).readAsBytesSync())!;
  return (image.width, image.height);
}

String _header(String path) =>
    String.fromCharCodes(File(path).readAsBytesSync().take(5));

void main() {
  late Directory dir;
  late List<String> pages;

  setUp(() {
    // Created here so image paths exist before each screen is built.
    dir = Directory.systemTemp.createTempSync('scan_screens_');
    pages = [
      writeJpeg(dir, 'first.jpg'),
      writeJpeg(dir, 'second.jpg', width: 80, height: 50),
    ];
  });

  tearDown(() => dir.deleteSync(recursive: true));

  Finder button(String label) => find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  );

  bool enabled(WidgetTester tester, String label) =>
      tester.widget<ButtonStyleButton>(button(label)).enabled;

  group('ScanReviewScreen', () {
    Future<Visits> pump(
      WidgetTester tester, {
      List<String>? images,
      ProcessingPreset preset = ProcessingPreset.none,
      bool temporaryStorage = true,
    }) async {
      mockTempDirectory(tester, temporaryStorage ? dir : null);
      final visits = await pumpScreen(
        tester,
        ScanReviewScreen(imagePaths: images ?? pages),
        overrides: _preset(preset),
        destinations: ['/scan/upload', '/scan/enhance'],
      );
      await tester.pumpAndSettle();
      return visits;
    }

    Future<List<String>> adjust(WidgetTester tester, Visits visits) async {
      await tester.tap(find.text('Adjust enhancement & quality'));
      await tester.pumpAndSettle();
      expect(visits.all.single.location, '/scan/enhance');
      return visits.all.single.extra! as List<String>;
    }

    testWidgets('says when there are no pages', (tester) async {
      await pump(tester, images: []);
      expect(find.text('No pages'), findsOneWidget);
      expect(find.text('Continue'), findsNothing);
    });

    testWidgets('reordered pages are passed on in their new order', (
      tester,
    ) async {
      final visits = await pump(tester);
      expect(find.text('Review · 2 pages'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);

      await tester.tap(find.byTooltip('Move right'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);

      expect(await adjust(tester, visits), [pages[1], pages[0]]);
    });

    testWidgets('a page can be removed, but never the last one', (
      tester,
    ) async {
      final visits = await pump(tester);

      await tester.tap(find.byTooltip('Remove page'));
      await tester.pumpAndSettle();
      expect(find.text('Review · 1 page'), findsOneWidget);
      await pumpUntil(tester, () => !File(pages[0]).existsSync());

      await tester.tap(find.byTooltip('Remove page'));
      await tester.pumpAndSettle();
      expect(find.text('Cannot remove the last page'), findsOneWidget);
      // The notice sits over the Adjust button.
      ScaffoldMessenger.of(
        tester.element(find.byType(ScanReviewScreen)),
      ).removeCurrentSnackBar();
      await tester.pump();
      expect(await adjust(tester, visits), [pages[1]]);
    });

    testWidgets('rotating replaces the page with a turned image', (
      tester,
    ) async {
      final visits = await pump(tester, images: [pages[0]]);

      await tester.tap(find.byTooltip('Rotate right'));
      await pumpUntil(
        tester,
        () => !File(pages[0]).existsSync(),
        reason: 'the replaced page to be removed',
      );
      await tester.pump();

      final result = (await adjust(tester, visits)).single;
      expect(result, isNot(pages[0]));
      expect(_size(result), (60, 40));
    });

    testWidgets('Continue builds a PDF and hands it to upload', (tester) async {
      final visits = await pump(tester);

      await tester.tap(find.text('Continue'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(enabled(tester, 'Continue'), isFalse);
      await pumpUntil(tester, () => visits.all.isNotEmpty);

      expect(visits.all.single.location, '/scan/upload');
      final extra = visits.all.single.extra! as Map<String, dynamic>;
      expect(_header(extra['filePath'] as String), '%PDF-');
      expect(extra['filename'], endsWith('.pdf'));
      expect(extra['ocrImagePath'], pages[0]);
    });

    testWidgets('Continue reports a failure and can be tried again', (
      tester,
    ) async {
      final visits = await pump(tester, temporaryStorage: false);

      await tester.tap(find.text('Continue'));
      await pumpUntilFound(
        tester,
        find.textContaining('Could not prepare document'),
      );

      expect(visits.all, isEmpty);
      expect(enabled(tester, 'Continue'), isTrue);
    });
  });

  group('EnhanceScreen', () {
    Future<Visits> pump(
      WidgetTester tester, {
      required ProcessingPreset preset,
      bool temporaryStorage = true,
    }) async {
      mockTempDirectory(tester, temporaryStorage ? dir : null);
      return pumpScreen(
        tester,
        EnhanceScreen(imagePaths: pages),
        overrides: _preset(preset),
        destinations: ['/scan/pdf-preview'],
      );
    }

    Future<Map<String, dynamic>> proceed(
      WidgetTester tester,
      Visits visits,
    ) async {
      await pumpUntil(
        tester,
        () => enabled(tester, 'Continue'),
        reason: 'processing to finish',
      );
      await tester.tap(find.text('Continue'));
      await pumpUntil(tester, () => visits.all.isNotEmpty);
      expect(visits.all.single.location, '/scan/pdf-preview');
      return visits.all.single.extra! as Map<String, dynamic>;
    }

    testWidgets('with no preset the originals go on unchanged', (tester) async {
      final visits = await pump(tester, preset: ProcessingPreset.none);
      await pumpUntilFound(tester, find.byType(InteractiveViewer));
      expect(find.text('Enhance (1/2)'), findsOneWidget);

      final extra = await proceed(tester, visits);
      expect(extra['imagePaths'], pages);
      expect(extra['preProcessed'], isFalse);
      expect(extra['ocrImagePath'], pages[0]);
    });

    testWidgets('waits for enhancement, then passes on the enhanced pages', (
      tester,
    ) async {
      final visits = await pump(tester, preset: ProcessingPreset.photo);
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(enabled(tester, 'Continue'), isFalse);

      final extra = await proceed(tester, visits);
      final results = extra['imagePaths'] as List<String>;
      expect(results, hasLength(2));
      for (final result in results) {
        expect(pages, isNot(contains(result)));
        expect(File(result).existsSync(), isTrue);
      }
      expect(extra['preProcessed'], isTrue);
      expect(extra['ocrImagePath'], results.first);
    });

    testWidgets('falls back to the originals when enhancement fails', (
      tester,
    ) async {
      final visits = await pump(
        tester,
        preset: ProcessingPreset.photo,
        temporaryStorage: false,
      );
      final extra = await proceed(tester, visits);
      expect(extra['imagePaths'], pages);
    });

    testWidgets('choosing None drops the enhancement', (tester) async {
      final visits = await pump(tester, preset: ProcessingPreset.photo);
      // The presets are locked until the first pass has finished.
      await pumpUntil(
        tester,
        () => find.byType(LinearProgressIndicator).evaluate().isEmpty,
        reason: 'the first enhancement pass',
      );

      await tester.tap(find.widgetWithText(ChoiceChip, 'None'));
      await tester.pump();

      final extra = await proceed(tester, visits);
      expect(extra['imagePaths'], pages);
      expect(extra['preProcessed'], isFalse);
    });
  });

  group('PdfPreviewScreen', () {
    Future<Visits> pump(
      WidgetTester tester, {
      List<String>? images,
      bool temporaryStorage = true,
    }) async {
      mockTempDirectory(tester, temporaryStorage ? dir : null);
      return pumpScreen(
        tester,
        PdfPreviewScreen(imagePaths: images ?? pages, ocrImagePath: pages[0]),
        destinations: ['/scan/upload'],
      );
    }

    List<File> pdfs() => [
      for (final f in dir.listSync().whereType<File>())
        if (f.path.endsWith('.pdf')) f,
    ];

    testWidgets('generates the PDF, then uploads that file', (tester) async {
      final visits = await pump(tester);
      await tester.pump();
      expect(find.text('Generating PDF...'), findsOneWidget);
      expect(enabled(tester, 'Upload'), isFalse);

      await pumpUntilFound(tester, find.textContaining('PDF ready — '));
      expect(find.text('2 pages'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);

      await tester.tap(find.text('Upload'));
      await pumpUntil(tester, () => visits.all.isNotEmpty);
      final extra = visits.all.single.extra! as Map<String, dynamic>;
      expect(extra['filePath'], pdfs().single.path);
      expect(_header(extra['filePath'] as String), '%PDF-');
      expect(extra['ocrImagePath'], pages[0]);
    });

    testWidgets('changing quality regenerates and replaces the PDF', (
      tester,
    ) async {
      await pump(tester);
      await pumpUntilFound(tester, find.textContaining('PDF ready — '));
      final before = pdfs().single.path;

      await tester.drag(find.byType(Slider), const Offset(-600, 0));
      await tester.pump();
      expect(find.text('30%'), findsOneWidget);
      await pumpUntilFound(tester, find.textContaining('PDF ready — '));

      expect(pdfs().single.path, isNot(before));
    });

    testWidgets('names the page that cannot be read', (tester) async {
      final broken = File('${dir.path}/broken.jpg')
        ..writeAsStringSync('not an image ' * 200);
      // Second, so the preview never has to draw it.
      await pump(tester, images: [pages[0], broken.path]);
      await pumpUntilFound(
        tester,
        find.textContaining('Page 2 could not be read'),
      );
      expect(enabled(tester, 'Upload'), isFalse);
    });

    testWidgets('reports a failure and keeps Upload disabled', (tester) async {
      await pump(tester, temporaryStorage: false);
      await pumpUntilFound(
        tester,
        find.textContaining('PDF generation failed'),
      );
      expect(enabled(tester, 'Upload'), isFalse);
    });
  });
}
