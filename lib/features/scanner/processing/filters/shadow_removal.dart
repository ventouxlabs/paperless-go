import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Removes shadows using difference-of-background approach.
/// Estimates the background illumination with a fast 3-pass box blur
/// (approximating Gaussian), then normalizes the image to remove
/// uneven lighting / finger shadows. Blank paper comes out as [paper].
/// Modifies and returns the source image in-place (no clone).
img.Image applyShadowRemoval(
  img.Image source, {
  int blurRadius = 25,
  int paper = 255,
}) {
  if (source.width < 3 || source.height < 3) return source;

  final width = source.width;
  final height = source.height;
  final nc = source.numChannels;
  final srcBytes = source.data!.toUint8List();

  // A wide blur leaves no fine detail, so it is made on a smaller copy and
  // stretched back while normalizing. Small radii keep the full size.
  final shrink = math.max(1, blurRadius ~/ 15);
  final radius = (blurRadius / shrink).round();
  final w = (width + shrink - 1) ~/ shrink;
  final h = (height + shrink - 1) ~/ shrink;
  final background = Float32List(w * h);
  final tmp = Float32List(w * h);

  // The two nearest background columns and the weight between them, for each x.
  final left = Int32List(width);
  final right = Int32List(width);
  final weight = Float64List(width);
  for (var x = 0; x < width; x++) {
    final at = ((x + 0.5) / shrink - 0.5).clamp(0.0, w - 1.0);
    left[x] = at.toInt();
    right[x] = math.min(left[x] + 1, w - 1);
    weight[x] = at - left[x];
  }
  final light = Float32List(w);

  // One channel at a time, so only two buffers are needed instead of six.
  for (var c = 0; c < 3; c++) {
    _shrinkChannel(srcBytes, background, width, height, nc, c, shrink);

    // 3 passes of box blur closely approximates a Gaussian blur, and each
    // takes the same time at any radius.
    for (var pass = 0; pass < 3; pass++) {
      _boxBlurH(background, tmp, w, h, radius);
      _boxBlurV(tmp, background, w, h, radius);
    }

    // Normalize: result = original / background * paper
    for (var y = 0; y < height; y++) {
      final at = ((y + 0.5) / shrink - 0.5).clamp(0.0, h - 1.0);
      final above = at.toInt() * w;
      final below = math.min(at.toInt() + 1, h - 1) * w;
      final fy = at - at.toInt();
      for (var x = 0; x < w; x++) {
        final top = background[above + x];
        light[x] = top + (background[below + x] - top) * fy;
      }

      for (var x = 0, idx = y * width * nc + c; x < width; x++, idx += nc) {
        final l = light[left[x]];
        final here = l + (light[right[x]] - l) * weight[x];
        if (here > 1) {
          final even = (srcBytes[idx] / here * paper).round();
          srcBytes[idx] = even > 255 ? 255 : even;
        }
      }
    }
  }

  return source;
}

/// Fills [dst] with channel [c] of [src], averaged over squares of [shrink]
/// pixels. Squares at the right and bottom edge may be cut short.
void _shrinkChannel(
  Uint8List src,
  Float32List dst,
  int width,
  int height,
  int nc,
  int c,
  int shrink,
) {
  var out = 0;
  for (var top = 0; top < height; top += shrink) {
    final bottom = math.min(top + shrink, height);
    for (var left = 0; left < width; left += shrink) {
      final right = math.min(left + shrink, width);
      var sum = 0;
      for (var y = top; y < bottom; y++) {
        final row = y * width;
        for (var i = (row + left) * nc + c; i < (row + right) * nc; i += nc) {
          sum += src[i];
        }
      }
      dst[out++] = sum / ((bottom - top) * (right - left));
    }
  }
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
    for (var i = 1; i < r; i++) {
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
    for (var i = 1; i < r; i++) {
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
