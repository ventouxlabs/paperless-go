import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Removes shadows using difference-of-background approach.
/// Estimates the background illumination with a fast 3-pass box blur
/// (approximating Gaussian), then normalizes the image to remove
/// uneven lighting / finger shadows. Blank paper comes out as [paper].
///
/// A plain blur takes a solid area wider than itself for its own background
/// and bleaches it. With [keepDarkAreas] the background is measured on paper
/// only: areas darker than [_paperShare] of the page's paper, in any channel,
/// are left out and lit like the paper around them. So a shadow that deep
/// stays, and a paler panel is still taken for shaded paper and bleached.
/// Modifies and returns the source image in-place (no clone).
img.Image applyShadowRemoval(
  img.Image source, {
  int blurRadius = 25,
  int paper = 255,
  bool keepDarkAreas = false,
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

  // 3 passes of box blur closely approximates a Gaussian blur, and each
  // takes the same time at any radius.
  void blur(Float32List buffer) {
    for (var pass = 0; pass < 3; pass++) {
      _boxBlurH(buffer, tmp, w, h, radius);
      _boxBlurV(tmp, buffer, w, h, radius);
    }
  }

  // With [keepDarkAreas]: the shrunk channels, which cells are paper, and the
  // share of paper around each cell.
  List<Float32List>? cells;
  List<int>? levels;
  Float32List? mask;
  Float32List? share;
  if (keepDarkAreas) {
    cells = List.generate(3, (c) {
      final channel = Float32List(w * h);
      _shrinkChannel(srcBytes, channel, width, height, nc, c, shrink);
      return channel;
    });
    levels = [for (final channel in cells) _paperLevel(channel)];
    mask = _paperMask(cells, levels, w, h);
    share = Float32List.fromList(mask);
    blur(share);
  }

  // One channel at a time, so that without [keepDarkAreas] only two buffers
  // are needed instead of six.
  for (var c = 0; c < 3; c++) {
    if (cells == null) {
      _shrinkChannel(srcBytes, background, width, height, nc, c, shrink);
      blur(background);
    } else {
      for (var i = 0; i < w * h; i++) {
        background[i] = cells[c][i] * mask![i];
      }
      blur(background);
      // The average over the paper alone. Where there is hardly any within
      // reach, as deep inside a large block, the page's paper level.
      for (var i = 0; i < w * h; i++) {
        background[i] = (background[i] + _fallbackShare * levels![c]) /
            (share![i] + _fallbackShare);
      }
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

/// How dark a cell may be, against the page's paper, and still count as paper.
/// Low enough for ordinary shadows, high enough to leave out solid ink.
const _paperShare = 0.45;

/// The weight of the page's paper level where no paper is near.
const _fallbackShare = 0.01;

/// The brightness of the page's paper: 95 in 100 cells are no brighter. This
/// holds while at least a twentieth of the page is paper.
int _paperLevel(Float32List channel) {
  final counts = Uint32List(256);
  for (final v in channel) {
    counts[v.round()]++;
  }
  var seen = 0;
  var level = 0;
  while (level < 255) {
    seen += counts[level];
    if (seen >= channel.length * 0.95) break;
    level++;
  }
  return level;
}

/// 1 for each cell that is paper in all of [cells], 0 for the others. A cell
/// next to a dark one is left out too: it is often part dark itself.
Float32List _paperMask(
  List<Float32List> cells,
  List<int> levels,
  int w,
  int h,
) {
  final light = Uint8List(w * h)..fillRange(0, w * h, 1);
  for (var c = 0; c < cells.length; c++) {
    final least = levels[c] * _paperShare;
    for (var i = 0; i < w * h; i++) {
      if (cells[c][i] < least) light[i] = 0;
    }
  }

  final mask = Float32List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var all = 1;
      for (var ny = math.max(0, y - 1); ny <= math.min(h - 1, y + 1); ny++) {
        for (var nx = math.max(0, x - 1); nx <= math.min(w - 1, x + 1); nx++) {
          all &= light[ny * w + nx];
        }
      }
      mask[y * w + x] = all.toDouble();
    }
  }
  return mask;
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
