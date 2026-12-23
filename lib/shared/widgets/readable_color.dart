import 'package:flutter/material.dart';

/// WCAG AA contrast for normal-sized text.
const minTextContrast = 4.5;

/// The WCAG contrast ratio between two opaque colours, from 1 to 21.
double contrastRatio(Color a, Color b) {
  final first = a.computeLuminance() + 0.05;
  final second = b.computeLuminance() + 0.05;
  return first > second ? first / second : second / first;
}

/// [preferred], moved towards black or white only as far as it takes to be
/// readable on the opaque [background]. For colours the server chooses.
Color readableOn(Color background, Color preferred) {
  final end = contrastRatio(Colors.black, background) >
          contrastRatio(Colors.white, background)
      ? Colors.black
      : Colors.white;
  for (var step = 0; step < 10; step++) {
    final color = Color.lerp(preferred, end, step / 10)!;
    if (contrastRatio(color, background) >= minTextContrast) return color;
  }
  return end;
}
