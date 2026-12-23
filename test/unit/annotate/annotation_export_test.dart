import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart' show Color, Offset, Rect, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:paperless_go/features/annotate/annotation_export.dart';
import 'package:paperless_go/features/annotate/annotation_model.dart';
import 'package:paperless_go/features/annotate/annotation_painter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('buildAnnotatedPdf', () {
    /// What the native renderer makes of a page of [width] x [height] points.
    Uint8List rendered(double width, double height) => img.encodePng(
          img.Image(width: (width * 2).toInt(), height: (height * 2).toInt()),
        );

    test('returns non-empty bytes for empty page list', () async {
      final result = await buildAnnotatedPdf(
        compositeImages: [],
        renderScale: 2,
        jpegQuality: 85,
      );
      expect(result, isNotEmpty);
    });

    test('every page keeps its own size, and all rendered pixels', () async {
      // A4, the same page turned by its rotation, letter, and an odd size.
      final sizes = [(595, 841), (841, 595), (612, 792), (101, 333)];
      final result = await buildAnnotatedPdf(
        compositeImages: [
          for (final (w, h) in sizes) rendered(w.toDouble(), h.toDouble()),
        ],
        renderScale: 2,
        jpegQuality: 85,
      );
      final pdf = latin1.decode(result);
      final boxes = [
        for (final box in RegExp(r'/MediaBox\s*\[([^\]]*)\]').allMatches(pdf))
          box[1]!.trim().split(RegExp(r'\s+')).map(num.parse).toList(),
      ];
      expect(boxes, [
        for (final (w, h) in sizes) [0, 0, w, h],
      ]);
      expect(
        [
          for (final match
              in RegExp('stream\n(\xFF\xD8.*?)\nendstream', dotAll: true)
                  .allMatches(pdf))
            switch (img.decodeJpg(latin1.encode(match[1]!))!) {
              final image => (image.width, image.height),
            },
        ],
        [for (final (w, h) in sizes) (w * 2, h * 2)],
      );
    });

    test('an unreadable page fails instead of going missing', () async {
      for (final page in [Uint8List(0), rendered(9, 9).sublist(0, 40)]) {
        await expectLater(
          buildAnnotatedPdf(
            compositeImages: [rendered(9, 9), page],
            renderScale: 2,
            jpegQuality: 85,
          ),
          throwsFormatException,
        );
      }
    });
  });

  test('pngSize reads the size, and refuses what has none', () {
    expect(
      pngSize(img.encodePng(img.Image(width: 300, height: 7))),
      const Size(300, 7),
    );
    expect(() => pngSize(Uint8List(23)), throwsFormatException);
  });

  test('a page is shown centred and as large as fits', () {
    expect(
      annotationPageRect(const Size(200, 100), const Size(400, 400)),
      const Rect.fromLTWH(0, 100, 400, 200),
    );
    expect(
      annotationPageRect(const Size(100, 200), const Size(50, 50)),
      const Rect.fromLTWH(12.5, 0, 25, 50),
    );
  });

  test('strokes are drawn at their page pixels', () async {
    final result = await compositePageImage(
      pageImagePng: img.encodePng(
        img.fill(img.Image(width: 60, height: 40),
            color: img.ColorRgb8(255, 255, 255)),
      ),
      strokes: const [
        Stroke(
          tool: AnnotationTool.redact,
          points: [Offset(10, 5), Offset(30, 25)],
          color: Color(0xFF000000),
          strokeWidth: 1,
        ),
      ],
      pageSize: const Size(60, 40),
    );
    final image = img.decodePng(result)!;
    expect((image.width, image.height), (60, 40));
    for (final pixel in image) {
      final inside =
          pixel.x >= 10 && pixel.x < 30 && pixel.y >= 5 && pixel.y < 25;
      expect(pixel.r, inside ? 0 : 255, reason: '${pixel.x},${pixel.y}');
    }
  });
}
