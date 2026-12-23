import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/services/pdf_tools_service.dart';
import 'annotation_model.dart';
import 'annotation_painter.dart';

/// The size in pixels of a rendered page, read from its PNG header.
///
/// Throws [FormatException] if [png] is too short to have one.
Size pngSize(Uint8List png) {
  if (png.length < 24) throw const FormatException('A page could not be read');
  final header = ByteData.sublistView(png, 16, 24);
  return Size(
    header.getUint32(0).toDouble(),
    header.getUint32(4).toDouble(),
  );
}

/// Composites annotation strokes, in pixels of the page image, onto that image.
/// Returns PNG bytes of the composited result.
Future<Uint8List> compositePageImage({
  required Uint8List pageImagePng,
  required List<Stroke> strokes,
  required Size pageSize,
}) async {
  if (strokes.isEmpty) return pageImagePng;

  final codec = await ui.instantiateImageCodec(pageImagePng);
  final frame = await codec.getNextFrame();
  final pageImage = frame.image;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, Offset.zero & pageSize);

  canvas.drawImage(pageImage, Offset.zero, Paint());

  AnnotationPainter(strokes: strokes, pageSize: pageSize)
      .paint(canvas, pageSize);

  final picture = recorder.endRecording();
  final composited = await picture.toImage(
    pageSize.width.toInt(),
    pageSize.height.toInt(),
  );
  final byteData = await composited.toByteData(format: ui.ImageByteFormat.png);

  pageImage.dispose();
  composited.dispose();

  return byteData!.buffer.asUint8List();
}

/// Builds a PDF from composited page images, which have [renderScale] pixels
/// per point. Every page keeps its original size.
///
/// Throws [FormatException] if a page cannot be read.
Future<Uint8List> buildAnnotatedPdf({
  required List<Uint8List> compositeImages,
  required double renderScale,
  required int jpegQuality,
}) async {
  final doc = pw.Document();

  for (final pngBytes in compositeImages) {
    doc.addPage(pdfPageFromImage(
      pngBytes,
      renderScale: renderScale,
      jpegQuality: jpegQuality,
    ));
  }

  return Uint8List.fromList(await doc.save());
}
