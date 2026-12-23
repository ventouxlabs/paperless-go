import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:paperless_go/features/scanner/processing/crop_rotate.dart';
import 'package:paperless_go/features/scanner/processing/image_enhancer.dart';
import 'package:paperless_go/features/scanner/processing/presets.dart';

/// Pages that finish processing together must each keep their own file. A name
/// taken from the clock alone repeats within a millisecond, so one page would
/// overwrite another.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Enough that many operations finish within the same millisecond.
  const operations = 200;
  const channel = MethodChannel('plugins.flutter.io/path_provider');

  late Directory sourceDir;
  late Directory outputDir;

  setUp(() async {
    sourceDir = await Directory.systemTemp.createTemp('scan_names_src_');
    outputDir = await Directory.systemTemp.createTemp('scan_names_out_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getTemporaryDirectory') return outputDir.path;
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    sourceDir.deleteSync(recursive: true);
    outputDir.deleteSync(recursive: true);
  });

  String sourcePage() {
    final file = File('${sourceDir.path}/page.jpg')
      ..writeAsBytesSync(img.encodeJpg(img.Image(width: 8, height: 8)));
    return file.path;
  }

  Future<void> expectOwnFiles(Future<String> Function(String) operation) async {
    final input = sourcePage();
    final paths = await Future.wait([
      for (var i = 0; i < operations; i++) operation(input),
    ]);

    expect(paths.toSet(), hasLength(operations));
    expect(outputDir.listSync(), hasLength(operations));
  }

  test('concurrent rotations write separate files', () async {
    await expectOwnFiles(
      (input) => CropRotate.rotateImage90(inputPath: input, clockwise: true),
    );
  });

  test('concurrent crops write separate files', () async {
    await expectOwnFiles(
      (input) => CropRotate.cropImage(
        inputPath: input,
        cropNormalized: const Rect.fromLTWH(0, 0, 0.5, 0.5),
      ),
    );
  });

  test('concurrent enhancements write separate files', () async {
    await expectOwnFiles(
      (input) => ImageEnhancer.enhanceImage(
        inputPath: input,
        preset: ProcessingPreset.none,
      ),
    );
  });

  test('concurrent enhancements with progress write separate files', () async {
    await expectOwnFiles((input) async {
      final done = await ImageEnhancer.enhanceImageWithProgress(
        inputPath: input,
        preset: ProcessingPreset.none,
      ).firstWhere((message) => message is ProcessingComplete);
      return String.fromCharCodes((done as ProcessingComplete).result);
    });
  });
}
