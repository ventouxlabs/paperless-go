import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:paperless_go/core/services/pdf_encryption/pdf_password.dart';
import 'package:paperless_go/core/services/pdf_tools_service.dart';

import 'pdf_encryption/qpdf.dart';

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
      expect(
        [
          for (final box in RegExp(r'/MediaBox\s*\[([^\]]*)\]')
              .allMatches(latin1.decode(pdf)))
            box[1]!.trim().split(RegExp(r'\s+')).map(num.parse).toList(),
        ],
        [
          [0, 0, 60, 80],
          [0, 0, 90, 40],
          [0, 0, 30, 30],
        ],
      );
    });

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
