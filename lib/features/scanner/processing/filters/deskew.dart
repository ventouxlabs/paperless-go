import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Detect and correct skew angle in document images.
/// Primary: uses ML Kit text recognition to detect text line angles
///   (see mlkit_deskew.dart, called from image_enhancer.dart on main isolate).
/// Fallback: edge-weighted projection profiles (below, runs in isolate).
///
/// Apply a known deskew angle (from ML Kit) to an image.
/// Can be called from any isolate — no platform channel dependency.
img.Image applyDeskewWithAngle(img.Image source, double angleDeg) =>
    _rotateKeepingSize(source, -angleDeg);

/// Turns [source] about its centre with linear interpolation, keeping its
/// size. Corners that nothing turns into repeat the nearest edge of the page:
/// white ones would make the contrast filter darken the paper beside them.
/// Works on the raw bytes: img.copyRotate is many times slower and needs
/// cropping and filling after.
img.Image _rotateKeepingSize(img.Image source, double angleDeg) {
  final width = source.width;
  final height = source.height;
  final nc = source.numChannels;
  final from = source.data!.toUint8List();
  final turned = img.Image(width: width, height: height, numChannels: nc);
  final to = turned.data!.toUint8List();

  final rad = angleDeg * math.pi / 180.0;
  final sinA = math.sin(rad);
  final cosA = math.cos(rad);
  final cx = width / 2.0;
  final cy = height / 2.0;
  final rowLength = width * nc;

  for (var y = 0; y < height; y++) {
    final startX = cx - cx * cosA + (y - cy) * sinA;
    final startY = cy + cx * sinA + (y - cy) * cosA;
    var out = y * rowLength;
    for (var x = 0; x < width; x++, out += nc) {
      final sx = (startX + x * cosA).clamp(0.0, width - 1.0);
      final sy = (startY - x * sinA).clamp(0.0, height - 1.0);
      final x0 = sx.toInt();
      final y0 = sy.toInt();
      final fx = sx - x0;
      final fy = sy - y0;
      final a = y0 * rowLength + x0 * nc;
      final right = x0 < width - 1 ? nc : 0;
      final down = y0 < height - 1 ? rowLength : 0;
      for (var c = 0; c < nc; c++) {
        final p = a + c;
        final top = from[p] + (from[p + right] - from[p]) * fx;
        final bottom =
            from[p + down] + (from[p + down + right] - from[p + down]) * fx;
        to[out + c] = (top + (bottom - top) * fy).round();
      }
    }
  }
  return turned;
}

/// Pure Dart fallback: edge-weighted projection profiles.
img.Image applyDeskew(img.Image source, {double maxAngle = 15.0}) {
  if (source.width < 3 || source.height < 3) return source;
  final maxDim = math.max(source.width, source.height);
  final scale = math.min(1.0, 1200.0 / maxDim);
  final small = scale < 1.0
      ? img.copyResize(
          source,
          width: (source.width * scale).round(),
          interpolation: img.Interpolation.average,
        )
      : source;

  final w = small.width;
  final h = small.height;

  final lum = Float32List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      lum[y * w + x] = small.getPixel(x, y).luminanceNormalized * 255;
    }
  }

  // Vertical Sobel gradient (Gy) — detects horizontal text edges
  final gyMag = Float32List(w * h);
  var maxGy = 0.0;
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final gy =
          -lum[(y - 1) * w + (x - 1)] +
          -2 * lum[(y - 1) * w + x] +
          -lum[(y - 1) * w + (x + 1)] +
          lum[(y + 1) * w + (x - 1)] +
          2 * lum[(y + 1) * w + x] +
          lum[(y + 1) * w + (x + 1)];
      final absGy = gy.abs();
      gyMag[y * w + x] = absGy;
      if (absGy > maxGy) maxGy = absGy;
    }
  }

  if (maxGy < 30) return source;

  final edgeThreshold = maxGy * 0.10;
  final mx = (w * 0.10).round();
  final my = (h * 0.10).round();
  final cw = w - mx * 2;
  final ch = h - my * 2;

  // Edge pixels only: most of a page is blank, and each angle tried below
  // has to visit every one of these.
  final edgeX = Float32List(cw * ch);
  final edgeY = Float32List(cw * ch);
  final edgeMag = Float32List(cw * ch);
  var edgeCount = 0;
  for (var y = 0; y < ch; y++) {
    for (var x = 0; x < cw; x++) {
      final mag = gyMag[(y + my) * w + (x + mx)];
      if (mag >= edgeThreshold) {
        edgeX[edgeCount] = x - cw / 2.0;
        edgeY[edgeCount] = y - ch / 2.0;
        edgeMag[edgeCount] = mag;
        edgeCount++;
      }
    }
  }

  if (edgeCount < cw * ch * 0.005) return source;

  final edges = (
    x: Float32List.sublistView(edgeX, 0, edgeCount),
    y: Float32List.sublistView(edgeY, 0, edgeCount),
    mag: Float32List.sublistView(edgeMag, 0, edgeCount),
  );
  final coarseAngle = _findBestAngle(edges, ch, -maxAngle, maxAngle, 0.5);
  final fineAngle = _findBestAngle(
    edges,
    ch,
    coarseAngle - 0.75,
    coarseAngle + 0.75,
    0.05,
  );

  if (fineAngle.abs() < 0.3) return source;

  return _rotateKeepingSize(source, fineAngle);
}

typedef _Edges = ({Float32List x, Float32List y, Float32List mag});

double _findBestAngle(
  _Edges edges,
  int h,
  double minAngle,
  double maxAngle,
  double step,
) {
  double bestAngle = 0;
  double bestVariance = -1;
  for (var angle = minAngle; angle <= maxAngle; angle += step) {
    final variance = _edgeProjectionVariance(edges, h, angle);
    if (variance > bestVariance) {
      bestVariance = variance;
      bestAngle = angle;
    }
  }
  return bestAngle;
}

/// How sharply the edges line up in rows once turned by [angleDeg].
double _edgeProjectionVariance(_Edges edges, int h, double angleDeg) {
  final rad = angleDeg * math.pi / 180.0;
  final sinA = math.sin(rad);
  final cosA = math.cos(rad);
  final cy = h / 2.0;
  final (:x, :y, :mag) = edges;
  final sums = Float64List(h);
  for (var i = 0; i < mag.length; i++) {
    final row = (sinA * x[i] + cosA * y[i] + cy).round();
    if (row >= 0 && row < h) sums[row] += mag[i];
  }
  var total = 0.0;
  for (final sum in sums) {
    total += sum;
  }
  final mean = total / h;
  var variance = 0.0;
  for (final sum in sums) {
    variance += (sum - mean) * (sum - mean);
  }
  return variance / h;
}
