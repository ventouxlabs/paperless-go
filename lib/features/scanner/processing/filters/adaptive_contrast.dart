import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Applies adaptive contrast enhancement with bilinear interpolation
/// between tile regions to avoid visible grid artifacts.
/// Modifies and returns the source image in-place (no clone).
img.Image applyAdaptiveContrast(img.Image source, {double strength = 1.0}) {
  if (source.width < 3 || source.height < 3) return source;
  final width = source.width;
  final height = source.height;
  final nc = source.numChannels;
  final bytes = source.data!.toUint8List();

  // Larger tiles reduce sensitivity to local noise (dust, texture)
  // and prevent grey splotches in near-uniform regions like white paper.
  const tileSize = 128;
  final tilesX = (width / tileSize).ceil();
  final tilesY = (height / tileSize).ceil();

  // Compute min/max luminance for each tile using percentiles
  // instead of absolute min/max to resist outliers (specs of dust, etc.)
  final tileMin = Float64List(tilesX * tilesY);
  final tileMax = Float64List(tilesX * tilesY);
  final tileRange = Float64List(tilesX * tilesY);

  for (var ty = 0; ty < tilesY; ty++) {
    for (var tx = 0; tx < tilesX; tx++) {
      final x0 = tx * tileSize;
      final y0 = ty * tileSize;
      final x1 = min(x0 + tileSize, width);
      final y1 = min(y0 + tileSize, height);

      // Build a histogram for robust percentile estimation
      final hist = Uint32List(256);
      var count = 0;
      for (var y = y0; y < y1; y++) {
        final rowOffset = y * width * nc;
        for (var x = x0; x < x1; x++) {
          final idx = rowOffset + x * nc;
          final lum = (0.299 * bytes[idx] + 0.587 * bytes[idx + 1] + 0.114 * bytes[idx + 2]).round().clamp(0, 255);
          hist[lum]++;
          count++;
        }
      }

      // Use 2nd and 98th percentile to ignore outlier dust/specks
      final p2 = (count * 0.02).round();
      final p98 = (count * 0.98).round();
      var cumulative = 0;
      var minL = 0.0;
      var maxL = 255.0;
      for (var i = 0; i < 256; i++) {
        cumulative += hist[i];
        if (cumulative >= p2 && minL == 0.0 && i > 0) minL = i.toDouble();
        if (cumulative >= p98) {
          maxL = i.toDouble();
          break;
        }
      }

      final idx = ty * tilesX + tx;
      tileMin[idx] = minL;
      tileMax[idx] = maxL;
      tileRange[idx] = maxL - minL;
    }
  }

  // Stretch every possible channel value through every tile once, so the
  // per-pixel work below is only lookups and blending.
  final stretched = Float64List(tilesX * tilesY * 256);
  for (var t = 0; t < tilesX * tilesY; t++) {
    final lo = tileMin[t];
    final range = tileRange[t];
    for (var v = 0; v < 256; v++) {
      // Skip tiles with narrow range — these are uniform regions
      // (white paper, solid backgrounds) where stretching creates artifacts.
      stretched[t * 256 + v] = range < 40
          ? v.toDouble()
          : ((v - lo) / range * 255).clamp(0.0, 255.0);
    }
  }

  // Apply contrast with bilinear interpolation between tile centers.
  final halfTile = tileSize / 2.0;

  // The two nearest tile columns and the weight between them, for each x.
  final left = Int32List(width);
  final right = Int32List(width);
  final weight = Float64List(width);
  for (var x = 0; x < width; x++) {
    final gx = (x - halfTile) / tileSize;
    final tx0 = gx.floor().clamp(0, tilesX - 1);
    left[x] = tx0 * 256;
    right[x] = (tx0 + 1).clamp(0, tilesX - 1) * 256;
    weight[x] = (gx - tx0).clamp(0.0, 1.0);
  }

  for (var y = 0; y < height; y++) {
    final rowOffset = y * width * nc;
    final gy = (y - halfTile) / tileSize;
    final ty0 = gy.floor().clamp(0, tilesY - 1);
    final ty1 = (ty0 + 1).clamp(0, tilesY - 1);
    final fy = (gy - ty0).clamp(0.0, 1.0);
    final above = ty0 * tilesX * 256;
    final below = ty1 * tilesX * 256;

    for (var x = 0; x < width; x++) {
      final idx = rowOffset + x * nc;
      final fx = weight[x];
      final a0 = above + left[x];
      final a1 = above + right[x];
      final b0 = below + left[x];
      final b1 = below + right[x];

      for (var c = 0; c < 3; c++) {
        final val = bytes[idx + c];
        final s00 = stretched[a0 + val];
        final s01 = stretched[b0 + val];
        final top = s00 + (stretched[a1 + val] - s00) * fx;
        final bot = s01 + (stretched[b1 + val] - s01) * fx;
        final target = top + (bot - top) * fy;

        // Blend with original based on strength
        final blended = (val + (target - val) * strength).round();
        bytes[idx + c] = blended < 0 ? 0 : (blended > 255 ? 255 : blended);
      }
    }
  }

  return source;
}
