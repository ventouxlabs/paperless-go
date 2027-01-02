import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Input level that becomes black.
const _black = 20;

/// Output level of the paper, just short of white so faint marks stay visible.
const _paperOut = 245;

/// Converts to gray and applies one tone curve to the whole page: paper gets
/// lighter and contrast rises, without reducing the page to black and white.
///
/// The curve is global on purpose. Dividing by a local background estimate
/// would bleach large dark areas and lose the white text printed on them.
/// Modifies and returns the source image in-place (no clone).
img.Image applyGrayscale(img.Image source) {
  final nc = source.numChannels;
  final bytes = source.data!.toUint8List();
  final pixels = source.width * source.height;

  final histogram = Uint32List(256);
  for (var i = 0; i < pixels * nc; i += nc) {
    final lum = (0.299 * bytes[i] + 0.587 * bytes[i + 1] + 0.114 * bytes[i + 2])
        .round()
        .clamp(0, 255);
    histogram[lum]++;
    bytes[i] = bytes[i + 1] = bytes[i + 2] = lum;
  }

  // The paper is the light majority of a page, so take the 75th percentile.
  // The limits keep a mostly dark page dark and a clean page unclipped.
  var paper = 0;
  var seen = histogram[0];
  while (paper < 255 && seen < pixels * 0.75) {
    seen += histogram[++paper];
  }
  final range = paper.clamp(190, _paperOut) - _black;

  final curve = Uint8List.fromList([
    for (var v = 0; v < 256; v++)
      ((v - _black) * _paperOut / range).round().clamp(0, 255),
  ]);
  for (var i = 0; i < pixels * nc; i += nc) {
    bytes[i] = bytes[i + 1] = bytes[i + 2] = curve[bytes[i]];
  }

  return source;
}
