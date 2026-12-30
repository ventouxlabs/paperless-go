import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Applies adaptive binarization (Sauvola-inspired) for converting
/// documents to pure black & white. Works well with uneven lighting.
/// Writes binarized result in-place to avoid extra allocations.
img.Image applyBinarize(
  img.Image source, {
  int windowSize = 15,
  double k = 0.2,
}) {
  if (source.width < 3 || source.height < 3) return source;
  final width = source.width;
  final height = source.height;
  final nc = source.numChannels;
  final bytes = source.data!.toUint8List();
  final half = windowSize ~/ 2;

  // Luminance in thousandths (299 R + 587 G + 114 B), so the running sums
  // below stay exact. Only the rows inside the window are kept.
  final rows = List.generate(windowSize, (_) => Int32List(width));
  final columnSum = Int64List(width);
  final columnSumSq = Int64List(width);

  void addRow(int y) {
    final row = rows[y % windowSize];
    for (var x = 0, idx = y * width * nc; x < width; x++, idx += nc) {
      final val =
          299 * bytes[idx] + 587 * bytes[idx + 1] + 114 * bytes[idx + 2];
      row[x] = val;
      columnSum[x] += val;
      columnSumSq[x] += val * val;
    }
  }

  void dropRow(int y) {
    final row = rows[y % windowSize];
    for (var x = 0; x < width; x++) {
      final val = row[x];
      columnSum[x] -= val;
      columnSumSq[x] -= val * val;
    }
  }

  for (var y = 0; y < min(half, height); y++) {
    addRow(y);
  }

  for (var y = 0; y < height; y++) {
    if (y - half > 0) dropRow(y - half - 1);
    if (y + half < height) addRow(y + half);
    final windowRows = min(height, y + half + 1) - max(0, y - half);
    final lum = rows[y % windowSize];

    var sum = 0;
    var sumSq = 0;
    for (var x = 0; x < min(half, width); x++) {
      sum += columnSum[x];
      sumSq += columnSumSq[x];
    }

    for (var x = 0, idx = y * width * nc; x < width; x++, idx += nc) {
      if (x + half < width) {
        sum += columnSum[x + half];
        sumSq += columnSumSq[x + half];
      }
      if (x - half > 0) {
        sum -= columnSum[x - half - 1];
        sumSq -= columnSumSq[x - half - 1];
      }
      final area = windowRows * (min(width, x + half + 1) - max(0, x - half));

      final mean = sum / area / 1000;
      final variance = sumSq / area / 1000000 - mean * mean;
      final stdDev = sqrt(max(0.0, variance));

      // Sauvola threshold
      final threshold = mean * (1 + k * (stdDev / 128 - 1));

      final output = lum[x] / 1000 > threshold ? 255 : 0;
      bytes[idx] = output;
      if (nc > 1) bytes[idx + 1] = output;
      if (nc > 2) bytes[idx + 2] = output;
    }
  }

  return source;
}
