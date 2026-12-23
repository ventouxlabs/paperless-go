// Text contrast of the main screens in both themes. The app fonts are not
// loaded on purpose: the test font draws solid blocks, so the guideline measures
// the two real colours instead of anti-aliased edges of thin strokes.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/theme.dart';

import '../../helpers/main_screens.dart';

void main() {
  final screens = mainScreens();
  final themes = {'light': AppTheme.light, 'dark': AppTheme.dark};

  for (final MapEntry(key: name, value: open) in screens.entries) {
    for (final MapEntry(key: mode, value: theme) in themes.entries) {
      testWidgets('$name: text contrast, $mode', (tester) async {
        final semantics = tester.ensureSemantics();
        await open(
          tester,
          size: Size(400, heightToCheck(name)),
          theme: theme(),
        );
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  }
}
