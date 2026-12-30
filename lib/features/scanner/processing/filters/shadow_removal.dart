import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Removes shadows using difference-of-background approach.
/// Estimates the background illumination with a fast 3-pass box blur
/// (approximating Gaussian), then normalizes the image to remove
/// uneven lighting / finger shadows.
/// Modifies and returns the source image in-place (no clone).
img.Image applyShadowRemoval(img.Image source, {int blurRadius = 25}) {
  if (source.width < 3 || source.height < 3) return source;

  final width = source.width;
  final height = source.height;
  final nc = source.numChannels;
  final srcBytes = source.data!.toUint8List();

  // Build background estimate using 3-pass separable box blur.
  // 3 passes of box blur closely approximates a Gaussian blur but runs
  // in O(w*h*3) instead of O(w*h*r^2) — dramatically faster at large radii.
  // One channel at a time, so only two buffers are needed instead of six.
  final background = Float32List(width * height);
  final tmp = Float32List(width * height);

  for (var c = 0; c < 3; c++) {
    for (var i = 0, idx = c; i < background.length; i++, idx += nc) {
      background[i] = srcBytes[idx].toDouble();
    }

    for (var pass = 0; pass < 3; pass++) {
      _boxBlurH(background, tmp, width, height, blurRadius);
      _boxBlurV(tmp, background, width, height, blurRadius);
    }

    // Normalize: result = original / background * 255
    for (var i = 0, idx = c; i < background.length; i++, idx += nc) {
      final light = background[i];
      if (light > 1) {
        srcBytes[idx] = (srcBytes[idx] / light * 255).round().clamp(0, 255);
      }
    }
  }

  return source;
}

/// Horizontal box blur pass using a sliding window accumulator.
/// Reads from [src], writes to [dst]. O(width * height) regardless of radius.
void _boxBlurH(Float32List src, Float32List dst, int w, int h, int r) {
  final diameter = 2 * r + 1;
  final invDiam = 1.0 / diameter;

  for (var y = 0; y < h; y++) {
    final row = y * w;

    // Initialize accumulator: left edge pixel repeated for out-of-bounds
    var acc = src[row] * (r + 1);
    for (var i = 0; i < r; i++) {
      acc += src[row + (i < w ? i : w - 1)];
    }

    for (var x = 0; x < w; x++) {
      // Add the pixel entering the window on the right
      final right = x + r;
      acc += right < w ? src[row + right] : src[row + w - 1];

      dst[row + x] = acc * invDiam;

      // Remove the pixel leaving the window on the left
      final left = x - r;
      acc -= left >= 0 ? src[row + left] : src[row];
    }
  }
}

/// Vertical box blur pass using a sliding window accumulator.
/// Reads from [src], writes to [dst]. O(width * height) regardless of radius.
void _boxBlurV(Float32List src, Float32List dst, int w, int h, int r) {
  final diameter = 2 * r + 1;
  final invDiam = 1.0 / diameter;

  for (var x = 0; x < w; x++) {
    // Initialize accumulator: top edge pixel repeated for out-of-bounds
    var acc = src[x] * (r + 1);
    for (var i = 0; i < r; i++) {
      acc += src[(i < h ? i : h - 1) * w + x];
    }

    for (var y = 0; y < h; y++) {
      final bottom = y + r;
      acc += bottom < h ? src[bottom * w + x] : src[(h - 1) * w + x];

      dst[y * w + x] = acc * invDiam;

      final top = y - r;
      acc -= top >= 0 ? src[top * w + x] : src[x];
    }
  }
}
