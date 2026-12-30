import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Applies unsharp mask sharpening to crisp text edges for OCR.
/// The blur step also provides mild denoising, so a separate denoise
/// filter is unnecessary when sharpen is already in the pipeline.
///
/// For radius=1 (all presets), uses a hand-rolled 3×3 mean blur that avoids
/// cloning the entire image. Falls back to img.gaussianBlur for radius > 1.
/// Modifies and returns the source image in-place (no clone for radius=1).
img.Image applySharpen(
  img.Image source, {
  double amount = 1.5,
  int radius = 1,
}) {
  if (source.width < 3 || source.height < 3) return source;

  // For radius > 1, fall back to the generic path (rare — all presets use radius=1)
  if (radius > 1) {
    return _sharpenGeneric(source, amount, radius);
  }

  final width = source.width;
  final height = source.height;
  final nc = source.numChannels;
  final bytes = source.data!.toUint8List();

  // Originals of the row above, this row and the row below, so sharpened
  // values can be written in-place without a copy of the whole image.
  final rowLength = width * nc;
  var above = Uint8List(rowLength);
  var current = Uint8List(rowLength)..setRange(0, rowLength, bytes);
  var below = Uint8List(rowLength);
  above.setAll(0, current);

  // Unsharp mask: result = original + amount * (original - blur3x3)
  const inv9 = 1.0 / 9.0;

  for (var y = 0; y < height; y++) {
    final rowOff = y * rowLength;
    if (y < height - 1) {
      below.setRange(0, rowLength, bytes, rowOff + rowLength);
    } else {
      below.setAll(0, current);
    }

    for (var c = 0; c < 3; c++) {
      // Sums of the three pixels in the columns before, at and after x.
      var here = above[c] + current[c] + below[c];
      var before = here;
      for (var x = 0; x < width; x++) {
        final i = x * nc + c;
        final n = x < width - 1 ? i + nc : i;
        final after = above[n] + current[n] + below[n];
        final original = current[i];
        final blur = (before + here + after) * inv9;
        final sharp = (original + amount * (original - blur)).round();
        bytes[rowOff + i] = sharp < 0 ? 0 : (sharp > 255 ? 255 : sharp);
        before = here;
        here = after;
      }
    }

    final spare = above;
    above = current;
    current = below;
    below = spare;
  }

  return source;
}

/// Fallback for radius > 1: uses img.gaussianBlur (slower but handles arbitrary radii).
img.Image _sharpenGeneric(img.Image source, double amount, int radius) {
  final blurred = img.gaussianBlur(source.clone(), radius: radius);

  final width = source.width;
  final height = source.height;
  final nc = source.numChannels;
  final srcBytes = source.data!.toUint8List();
  final blurBytes = blurred.data!.toUint8List();

  for (var y = 0; y < height; y++) {
    final rowOffset = y * width * nc;
    for (var x = 0; x < width; x++) {
      final idx = rowOffset + x * nc;
      final sr = srcBytes[idx];
      final sg = srcBytes[idx + 1];
      final sb = srcBytes[idx + 2];

      srcBytes[idx] = (sr + amount * (sr - blurBytes[idx])).round().clamp(
        0,
        255,
      );
      srcBytes[idx + 1] = (sg + amount * (sg - blurBytes[idx + 1]))
          .round()
          .clamp(0, 255);
      srcBytes[idx + 2] = (sb + amount * (sb - blurBytes[idx + 2]))
          .round()
          .clamp(0, 255);
    }
  }

  return source;
}
