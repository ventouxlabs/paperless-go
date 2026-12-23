// What a screen reader is told and can do where the guidelines cannot see:
// gestures, small targets inside chips and colours the server chooses.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/models/tag.dart';
import 'package:paperless_go/core/theme.dart';
import 'package:paperless_go/features/scanner/enhance_screen.dart';
import 'package:paperless_go/features/scanner/widgets/crop_overlay.dart';
import 'package:paperless_go/shared/widgets/stamp_chip.dart';
import 'package:paperless_go/shared/widgets/tag_chip.dart';

import '../../helpers/localized_app.dart';
import '../../helpers/main_screens.dart';
import '../../helpers/screen_harness.dart';

const _size = Size(400, 900);

/// Server colours across the whole range, pale to dark.
const _serverColours = [
  '#000000', '#ffffff', '#ffff99', '#a6cee3', '#1f78b4', '#b2df8a', //
  '#33a02c', '#fb9a99', '#e31a1c', '#fdbf6f', '#ff7f00', '#cab2d6',
  '#6a3d9a', '#b15928', '#777777', '#808080', '#8c8c8c',
];

double _contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05;
  final y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

/// Runs the screen reader action called [label] on the node found by [finder].
void _perform(WidgetTester tester, Finder finder, String label) {
  final node = tester.getSemantics(finder);
  final ids = node.getSemanticsData().customSemanticsActionIds ?? const [];
  final id = ids.firstWhere(
    (id) => CustomSemanticsAction.getAction(id)!.label == label,
    orElse: () => fail('No "$label" action on $node'),
  );
  node.owner!.performAction(node.id, SemanticsAction.customAction, id);
}

void main() {
  group('the main screens', () {
    final screens = mainScreens();

    Future<void> open(WidgetTester tester, String name) =>
        screens[name]!(tester, size: _size, theme: AppTheme.light());

    testWidgets('Scan in the bottom bar is a button', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester, 'bottom bar');
      expect(
        tester.getSemantics(find.bySemanticsLabel('Scan')),
        isSemantics(label: 'Scan', isButton: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Library')),
        isSemantics(label: 'Library', isButton: true, isSelected: true),
      );
      semantics.dispose();
    });

    for (final screen in ['Library', 'Inbox']) {
      testWidgets('$screen can be refreshed without pulling down', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await open(tester, screen);
        final heading = find.bySemanticsLabel(RegExp('^$screen\n'));
        // Throws when the action is missing.
        _perform(tester, heading, 'Refresh');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        semantics.dispose();
      });
    }

    testWidgets('only the front inbox card is read out', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester, 'Inbox');
      expect(
        find.bySemanticsLabel(RegExp('Electricity bill')),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('a saved view says whether it is on and offers its actions', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await open(tester, 'Library');
      final view = find.bySemanticsLabel('Unpaid');
      expect(
        tester.getSemantics(view),
        isSemantics(
          label: 'Unpaid',
          isButton: true,
          isSelected: false,
          hasTapAction: true,
          hasLongPressAction: true,
          onLongPressHint: 'Show actions',
        ),
      );
      await tester.tap(view);
      await tester.pumpAndSettle();
      expect(tester.getSemantics(view), isSemantics(isSelected: true));
      semantics.dispose();
    });
  });

  testWidgets('a removable chip is a "Remove" button with a 48dp close area', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var removed = 0;
    await tester.pumpWidget(
      localizedApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: StampChip(label: 'Acme', onDeleted: () => removed++),
          ),
        ),
      ),
    );
    expect(
      tester.getSemantics(find.byType(StampChip)),
      isSemantics(label: 'Remove Acme', isButton: true, hasTapAction: true),
    );

    // Well outside the 16dp icon, and above and below the drawn pill.
    final icon = tester.getCenter(find.byIcon(Icons.close));
    for (final off in const [Offset(-18, 0), Offset(0, -21), Offset(0, 21)]) {
      await tester.tapAt(icon + off);
    }
    expect(removed, 3);

    // The rest of the chip still does nothing when touched.
    await tester.tapAt(tester.getTopLeft(find.text('Acme')) + const Offset(2, 8));
    expect(removed, 3);
    semantics.dispose();
  });

  testWidgets('the enhancement preview shows the original without holding', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final dir = tempDir();
    mockTempDirectory(tester, dir);
    await pumpScreen(
      tester,
      EnhanceScreen(imagePaths: [writeJpeg(dir, 'a.jpg')]),
    );
    await tester.pump(const Duration(milliseconds: 500));
    final preview = find.bySemanticsLabel('Show original page');
    expect(
      tester.getSemantics(preview),
      isSemantics(hasToggledState: true, isToggled: false, hasTapAction: true),
    );
    final node = tester.getSemantics(preview);
    node.owner!.performAction(node.id, SemanticsAction.tap);
    await tester.pump();
    expect(tester.getSemantics(preview), isSemantics(isToggled: true));
    semantics.dispose();
  });

  testWidgets('crop handles can be moved without dragging', (tester) async {
    final semantics = tester.ensureSemantics();
    Rect? crop;
    await tester.pumpWidget(
      localizedApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 200,
              height: 300,
              child: CropOverlay(
                imageSize: const Size(200, 300),
                displaySize: const Size(200, 300),
                // Away from the edges, where the touch areas are not clipped.
                initialCrop: const Rect.fromLTWH(0.25, 0.25, 0.5, 0.5),
                onCropChanged: (rect) => crop = rect,
              ),
            ),
          ),
        ),
      ),
    );

    _perform(tester, find.bySemanticsLabel('Top left crop corner'), 'Move right');
    await tester.pump();
    expect(crop!.left, moreOrLessEquals(0.30));
    _perform(tester, find.bySemanticsLabel('Bottom crop edge'), 'Move up');
    await tester.pump();
    expect(crop!.bottom, moreOrLessEquals(0.70));

    for (final handle in ['Top left crop corner', 'Right crop edge']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(handle)).rect.size,
        const Size(48, 48),
      );
    }
    semantics.dispose();
  });

  group('colours chosen by the server stay readable', () {
    for (final (mode, theme) in [
      ('light', AppTheme.light),
      ('dark', AppTheme.dark),
    ]) {
      testWidgets('tag chips and tinted stamp chips, $mode', (tester) async {
        for (final colour in _serverColours) {
          await tester.pumpWidget(
            localizedApp(
              theme: theme(),
              home: Scaffold(
                body: Column(
                  children: [
                    TagChip(
                      tag: Tag(id: 1, name: 'Tag', slug: 't', colour: colour),
                    ),
                    StampChip(
                      label: 'Stamp',
                      tint: TagChip.parseColor(colour),
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final tagBox = tester.widget<Container>(
            find.descendant(
              of: find.byType(TagChip),
              matching: find.byType(Container),
            ),
          );
          final tagBack = (tagBox.decoration! as BoxDecoration).color!;
          final tagText = tester.widget<Text>(find.text('Tag')).style!.color!;
          expect(
            _contrast(Color.alphaBlend(tagText, tagBack), tagBack),
            greaterThanOrEqualTo(4.5),
            reason: 'tag chip $colour',
          );

          final stampBack = tester
              .widget<Material>(
                find.descendant(
                  of: find.byType(StampChip),
                  matching: find.byType(Material),
                ),
              )
              .color!;
          final stampText = tester.widget<Text>(find.text('Stamp')).style!.color!;
          expect(
            _contrast(stampText, stampBack),
            greaterThanOrEqualTo(4.5),
            reason: 'stamp chip $colour',
          );
        }
      });
    }
  });

  test('the text colour pairs of both themes are readable', () {
    for (final (mode, theme) in [
      ('light', AppTheme.light()),
      ('dark', AppTheme.dark()),
    ]) {
      final c = theme.colorScheme;
      final pairs = {
        'secondary text on background': (c.onSurfaceVariant, c.surface),
        'secondary text on card': (c.onSurfaceVariant, c.surfaceContainerLow),
        'secondary text on fill': (
          c.onSurfaceVariant,
          c.surfaceContainerHighest,
        ),
        'error text on background': (c.error, c.surface),
        'error text on card': (c.error, c.surfaceContainerLow),
        'destructive button': (c.onError, c.error),
        'offline and upload banners': (c.onErrorContainer, c.errorContainer),
      };
      for (final MapEntry(key: name, value: (text, back)) in pairs.entries) {
        expect(
          _contrast(text, back),
          greaterThanOrEqualTo(4.5),
          reason: '$name, $mode',
        );
      }
    }
  });
}
