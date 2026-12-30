import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:paperless_go/features/scanner/processing/presets.dart';

/// A flat page of one gray level.
img.Image _page(int level) => img.fill(
  img.Image(width: 400, height: 400),
  color: img.ColorRgb8(level, level, level),
);

void _block(img.Image page, int x, int y, int w, int h, img.Color color) {
  for (var py = y; py < y + h; py++) {
    for (var px = x; px < x + w; px++) {
      page.setPixel(px, py, color);
    }
  }
}

img.Image _grayscale(img.Image page) =>
    applyPreset(page, ProcessingPreset.grayscale, skipDeskew: true);

/// The level in the middle of a block, away from the sharpened edges.
int _level(img.Image page, int x, int y) => page.getPixel(x, y).r.toInt();

void main() {
  test('removes colour without reducing the page to black and white', () {
    final page = _page(210);
    _block(page, 20, 20, 60, 60, img.ColorRgb8(200, 40, 40)); // red stamp
    _block(page, 120, 20, 60, 60, img.ColorRgb8(150, 150, 150)); // pencil

    final result = _grayscale(page);

    for (final pixel in result) {
      expect(pixel.g, pixel.r);
      expect(pixel.b, pixel.r);
    }
    expect(_level(result, 50, 50), inExclusiveRange(40, 130));
    expect(_level(result, 150, 50), inExclusiveRange(130, 210));
  });

  test('lightens grey paper and increases contrast', () {
    final page = _page(205);
    _block(page, 20, 20, 60, 60, img.ColorRgb8(90, 90, 90));

    final result = _grayscale(page);

    final paper = _level(result, 300, 300);
    final print = _level(result, 50, 50);
    expect(paper, inInclusiveRange(235, 250));
    expect(paper - print, greaterThan(205 - 90));
  });

  // A dark header or a whole dark panel with white text must not be bleached.
  for (final share in [0.4, 0.85]) {
    test(
      'white text stays readable on a dark block over $share of the page',
      () {
        final page = _page(215);
        final height = (400 * share).round();
        _block(page, 0, 0, 400, height, img.ColorRgb8(35, 35, 35));
        _block(page, 50, 40, 300, 12, img.ColorRgb8(235, 235, 235)); // text

        final result = _grayscale(page);

        final background = _level(result, 200, height - 20);
        expect(background, lessThan(40));
        // Also far from the block's edge, where a local estimate would differ.
        expect(_level(result, 200, height ~/ 2), lessThan(40));
        expect(_level(result, 200, 46) - background, greaterThan(180));
      },
    );
  }
}
