import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:paperless_go/core/services/pdf_encryption/pdf_password.dart';
import 'package:paperless_go/core/services/pdf_tools_service.dart';

import 'pdf_encryption/qpdf.dart';

/// A file on a full disk: half of what is written arrives, then it fails.
class _FullDiskFile implements File {
  _FullDiskFile(this._real);
  final File _real;

  @override
  String get path => _real.path;

  @override
  Directory get parent => _real.parent;

  @override
  bool existsSync() => _real.existsSync();

  @override
  void deleteSync({bool recursive = false}) => _real.deleteSync();

  @override
  Future<File> writeAsBytes(
    List<int> bytes, {
    FileMode mode = FileMode.write,
    bool flush = false,
  }) async {
    _real.writeAsBytesSync(bytes.sublist(0, bytes.length ~/ 2));
    throw FileSystemException('No space left on device', path);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CompressionQuality', () {
    test('low gives quality 30', () {
      expect(CompressionQuality.low.jpegQuality, 30);
    });

    test('medium gives quality 60', () {
      expect(CompressionQuality.medium.jpegQuality, 60);
    });

    test('high gives quality 85', () {
      expect(CompressionQuality.high.jpegQuality, 85);
    });

    test('labels are human-readable', () {
      expect(CompressionQuality.low.label, 'Low (smallest file)');
      expect(CompressionQuality.medium.label, 'Medium');
      expect(CompressionQuality.high.label, 'High (best quality)');
    });
  });

  group('estimateCompressedSize', () {
    test('estimates size based on quality ratio', () {
      final estimate = estimateCompressedSize(
        originalBytes: 1000000,
        quality: CompressionQuality.low,
      );
      expect(estimate, 300000);
    });

    test('high quality retains most of original size', () {
      final estimate = estimateCompressedSize(
        originalBytes: 1000000,
        quality: CompressionQuality.high,
      );
      expect(estimate, 850000);
    });
  });

  group('compressPdf and protectPdf', () {
    const renderer = MethodChannel('com.ventoux.paperlessgo/pdf_renderer');
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late Directory outputDir;
    late List<Uint8List> pages;
    late int renderCalls;
    late double renderScale;

    Uint8List page(int width, int height, int seed) {
      final image = img.Image(width: width, height: height);
      for (final pixel in image) {
        pixel.setRgb((pixel.x * 7 + seed) % 256, (pixel.y * 5) % 256, seed);
      }
      return img.encodePng(image);
    }

    setUp(() async {
      outputDir = await Directory.systemTemp.createTemp('protect_pdf_');
      pages = [page(60, 80, 10), page(90, 40, 200)];
      renderCalls = 0;
      messenger.setMockMethodCallHandler(renderer, (call) async {
        expect(call.method, 'renderPages');
        expect((call.arguments as Map)['filePath'], '/input.pdf');
        renderCalls++;
        renderScale = (call.arguments as Map)['scale'] as double;
        return pages;
      });
      messenger.setMockMethodCallHandler(
          pathProvider, (_) async => outputDir.path);
    });

    tearDown(() {
      messenger.setMockMethodCallHandler(renderer, null);
      messenger.setMockMethodCallHandler(pathProvider, null);
      outputDir.deleteSync(recursive: true);
    });

    /// The JPEG streams of the images in [pdf], in the order they were written.
    List<String> jpegStreams(List<int> pdf) => [
          for (final match in RegExp('stream\n(\xFF\xD8.*?)\nendstream',
                  dotAll: true)
              .allMatches(latin1.decode(pdf)))
            base64Encode(latin1.encode(match[1]!)),
        ];

    List<List<num>> mediaBoxes(List<int> pdf) => [
          for (final box in RegExp(r'/MediaBox\s*\[([^\]]*)\]')
              .allMatches(latin1.decode(pdf)))
            box[1]!.trim().split(RegExp(r'\s+')).map(num.parse).toList(),
        ];

    test('compressing keeps every page in order', () async {
      pages.add(page(30, 30, 90));
      final path = await compressPdf(
          inputPath: '/input.pdf', quality: CompressionQuality.medium);
      expect(path, startsWith('${outputDir.path}/compressed_'));
      final pdf = File(path).readAsBytesSync();
      expect(jpegStreams(pdf), [
        for (final png in pages)
          base64Encode(img.encodeJpg(img.decodePng(png)!,
              quality: CompressionQuality.medium.jpegQuality)),
      ]);
      // In points: the renderer makes 1.5 pixels of each.
      expect(mediaBoxes(pdf), [
        [0, 0, 40, 54],
        [0, 0, 60, 27],
        [0, 0, 20, 20],
      ]);
    });

    // What PdfRendererPlugin.kt does: whole points, with the page's rotation
    // applied, times the scale, rounded down.
    const pageSizes = [(595, 842), (842, 595), (612, 1009), (71, 33)];

    for (final (name, make) in [
      (
        'compressing',
        () => compressPdf(
            inputPath: '/input.pdf', quality: CompressionQuality.low),
      ),
      (
        'protecting',
        () => protectPdf(inputPath: '/input.pdf', password: 'pass'),
      ),
    ]) {
      test('$name keeps the size of each page and its pixels', () async {
        messenger.setMockMethodCallHandler(renderer, (call) async {
          final scale = (call.arguments as Map)['scale'] as double;
          renderScale = scale;
          return [
            for (final (w, h) in pageSizes)
              page((w * scale).toInt(), (h * scale).toInt(), 5),
          ];
        });
        final pdf = File(await make()).readAsBytesSync();
        expect(mediaBoxes(pdf), [
          for (final (w, h) in pageSizes) [0, 0, w, h],
        ]);
        expect(renderScale, 1.5);
        final text = latin1.decode(pdf);
        for (final (w, h) in pageSizes) {
          expect(text, contains('/Width ${(w * 1.5).toInt()}'));
          expect(text, contains('/Height ${(h * 1.5).toInt()}'));
        }
      });

      test('$name twice at once gives two files', () async {
        final paths = await Future.wait([make(), make()]);
        expect(paths.toSet(), hasLength(2));
        for (final path in paths) {
          expect(path, matches(RegExp(r'_[0-9a-f]{16}\.pdf$')));
          expect(File(path).existsSync(), isTrue);
        }
      });

      test('$name leaves no partial file when the disk is full', () async {
        final realFile = File.new;
        final written = <String>[];
        await expectLater(
          IOOverrides.runZoned(
            make,
            createFile: (path) {
              final file = Zone.root.run(() => realFile(path));
              if (!path.startsWith(outputDir.path)) return file;
              written.add(path);
              return _FullDiskFile(file);
            },
          ),
          throwsA(isA<FileSystemException>()),
        );
        expect(written, isNotEmpty);
        expect(outputDir.listSync(), isEmpty);
      });
    }

    test('compressing fails instead of dropping pages', () async {
      final good = page(10, 10, 1);
      for (final broken in [
        <Uint8List>[],
        for (final bad in [
          Uint8List.fromList([1, 2, 3]),
          // The decoder throws a RangeError, not an Exception, on these.
          Uint8List(0),
          good.sublist(0, 20),
          good.sublist(0, good.length - 1),
        ])
          [good, bad, good],
      ]) {
        pages = broken;
        await expectLater(
            compressPdf(
                inputPath: '/input.pdf', quality: CompressionQuality.medium),
            throwsFormatException);
      }
      expect(outputDir.listSync(), isEmpty);
    });

    test('writes an encrypted file with no readable page images', () async {
      final path = await protectPdf(inputPath: '/input.pdf', password: 'pass');
      expect(path, startsWith('${outputDir.path}/protected_'));
      final text = latin1.decode(File(path).readAsBytesSync());
      expect(text, contains('/Encrypt '));
      expect(text, contains('/CFM/AESV3'));
      expect(text, contains('/DCTDecode'));
      expect(text, isNot(contains('JFIF')));
    });

    test('rejects a bad password before reading the document', () async {
      for (final password in ['', 'пароль']) {
        await expectLater(
            protectPdf(inputPath: '/input.pdf', password: password),
            throwsA(isA<PdfPasswordException>()));
      }
      expect(renderCalls, 0);
    });

    test('fails instead of dropping pages', () async {
      for (final broken in [
        <Uint8List>[],
        [page(10, 10, 1), Uint8List.fromList([1, 2, 3])],
      ]) {
        pages = broken;
        await expectLater(
            protectPdf(inputPath: '/input.pdf', password: 'pass'),
            throwsFormatException);
      }
      expect(outputDir.listSync(), isEmpty);
    });

    qpdfTest('only the password opens it, and every page is there', () async {
      final path = await protectPdf(inputPath: '/input.pdf', password: 'pass');
      final pdf = File(path).readAsBytesSync();
      expect(qpdfCheck(pdf, 'pass').exitCode, 0);
      expectQpdfRejects(pdf, 'wrong');
      expectQpdfRejects(pdf, '');

      final images = [
        for (final object in qpdfObjects(pdf, 'pass').values)
          if (object['stream']?['dict']?['/Subtype'] == '/Image')
            object['stream']['data'],
      ];
      expect(images, [
        for (final png in pages)
          base64Encode(img.encodeJpg(img.decodePng(png)!,
              quality: CompressionQuality.high.jpegQuality)),
      ]);
    });
  });
}
