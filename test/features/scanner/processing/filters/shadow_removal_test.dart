import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:paperless_go/features/scanner/processing/filters/shadow_removal.dart';

void main() {
  group('applyShadowRemoval', () {
    // 20 is what Receipt uses, 120 is what Auto uses.
    for (final radius in [20, 25, 120]) {
      test('turns evenly lit grey paper white at radius $radius', () {
        final page = img.Image(width: 403, height: 501);
        for (final p in page) {
          p.setRgb(180, 170, 160);
        }

        final result = applyShadowRemoval(page, blurRadius: radius);

        for (final (x, y) in [(0, 0), (402, 0), (200, 250), (0, 500), (402, 500)]) {
          final p = result.getPixel(x, y);
          expect((p.r, p.g, p.b), (255, 255, 255), reason: 'at $x, $y');
        }
      });

      test('keeps the darkness of print at radius $radius', () {
        // Thin lines, as text is: 1 in 40 rows at half the paper's brightness.
        final page = img.Image(width: 403, height: 501);
        for (final p in page) {
          final v = p.y % 40 == 20 ? 90 : 180;
          p.setRgb(v, v, v);
        }

        final result = applyShadowRemoval(page, blurRadius: radius);

        expect(result.getPixel(200, 260).g, inInclusiveRange(125, 133));
        expect(result.getPixel(200, 250).g, 255);
      });
    }

    test('leaves paper at the brightness asked for', () {
      final page = img.Image(width: 403, height: 501);
      for (final p in page) {
        p.setRgb(180, 180, 180);
      }

      final result = applyShadowRemoval(page, blurRadius: 20, paper: 221);

      expect(result.getPixel(200, 250).g, 221);
    });

    test('works on images smaller than the blur and with alpha', () {
      final page = img.Image(width: 5, height: 4, numChannels: 4);
      for (final p in page) {
        p.setRgba(100, 100, 100, 77);
      }

      final result = applyShadowRemoval(page, blurRadius: 120);

      final p = result.getPixel(4, 3);
      expect((p.r, p.g, p.b, p.a), (255, 255, 255, 77));
    });
  });
}
