// Screen reader and touch accessibility of the main screens: labelled and large
// enough tap targets in both themes, no label read twice, and French at large
// text on a small phone. Contrast is checked in contrast_test.dart.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/theme.dart';

import '../../helpers/main_screens.dart';
import '../../test_utils/load_app_fonts.dart';

/// A label must not be read twice by one node ("Library, Library").
void _expectNoDoubleAnnouncements(WidgetTester tester) {
  final doubled = <String>[];
  void visit(SemanticsNode node) {
    final data = node.getSemanticsData();
    // Flutter's own back button carries the same word as label and tooltip.
    final frameworkBack = data.label == 'Back' && data.tooltip == 'Back';
    final said = [
      for (final part in [data.label, if (!frameworkBack) data.tooltip])
        ...part.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty),
    ];
    final seen = <String>{};
    for (final line in said) {
      // "Tag 1 tag" followed by "Tag 1" is the same words twice as well.
      final repeats = seen.any((s) => s.startsWith(line) || line.startsWith(s));
      if (repeats) doubled.add(said.join(' | '));
      seen.add(line);
    }
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(tester.binding.rootPipelineOwner.semanticsOwner?.rootSemanticsNode ??
      tester.getSemantics(find.byType(MaterialApp)));
  expect(doubled, isEmpty, reason: 'read twice');
}

void main() {
  setUpAll(loadAppFontsOnce);

  final screens = mainScreens();
  final themes = {'light': AppTheme.light, 'dark': AppTheme.dark};

  for (final MapEntry(key: name, value: open) in screens.entries) {
    for (final MapEntry(key: mode, value: theme) in themes.entries) {
      testWidgets('$name: labels and tap targets, $mode', (tester) async {
        final semantics = tester.ensureSemantics();
        await open(
          tester,
          size: Size(400, heightToCheck(name)),
          theme: theme(),
        );
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        _expectNoDoubleAnnouncements(tester);
        semantics.dispose();
      });
    }

    testWidgets('$name: fits 360x640 in French at 1.5 times the text size', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(
        tester,
        size: const Size(360, 640),
        theme: AppTheme.light(),
        locale: const Locale('fr'),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
