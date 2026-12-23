// What a screen reader is told and can do where the guidelines cannot see:
// gestures, small targets inside chips and colours the server chooses.

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/app.dart';
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/models/tag.dart';
import 'package:paperless_go/core/theme.dart';
import 'package:paperless_go/features/documents/documents_notifier.dart';
import 'package:paperless_go/features/documents/documents_screen.dart';
import 'package:paperless_go/features/documents/filter_bottom_sheet.dart';
import 'package:paperless_go/features/inbox/inbox_screen.dart';
import 'package:paperless_go/features/scanner/enhance_screen.dart';
import 'package:paperless_go/features/scanner/scan_review_screen.dart';
import 'package:paperless_go/features/scanner/widgets/crop_overlay.dart';
import 'package:paperless_go/features/trash/trash_screen.dart';
import 'package:paperless_go/shared/widgets/stamp_chip.dart';
import 'package:paperless_go/shared/widgets/tag_chip.dart';

import '../../helpers/fake_thumbnail_cache.dart';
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

  group('a screen reader can refresh', () {
    for (final (name, screen, heading, status) in [
      ('the Library', const DocumentsScreen(), 'Library', 200),
      ('the Inbox from its menu heading', const InboxScreen(), 'Inbox', 200),
      // No list, so no menu: the heading is built another way.
      ('an Inbox that failed to load', const InboxScreen(), 'Inbox', 500),
    ]) {
      testWidgets(name, (tester) async {
        final semantics = tester.ensureSemantics();
        useFakeThumbnailCache();
        final database = memoryDatabase();
        addTearDown(database.close);
        final server = FakeServer()
          ..on(
            'GET api/documents/',
            page([
              {'id': 1, 'title': 'Bill', 'created': '2026-03-01T00:00:00Z'},
            ]),
            status: status,
          );
        await pumpScreen(
          tester,
          screen,
          overrides: serverOverrides(server, database),
        );
        await tester.pumpAndSettle();
        final before = server.sent('GET', 'api/documents/').length;

        _perform(
          tester,
          find.bySemanticsLabel(RegExp('^$heading\n')),
          'Refresh',
        );
        await tester.pumpAndSettle();

        expect(
          server.sent('GET', 'api/documents/').length,
          greaterThan(before),
        );
        semantics.dispose();
      });
    }
  });

  testWidgets('a selected document says so', (tester) async {
    final semantics = tester.ensureSemantics();
    useFakeThumbnailCache();
    final database = memoryDatabase();
    addTearDown(database.close);
    final server = FakeServer()
      ..on(
        'GET api/documents/',
        page([
          for (final (id, title) in [(1, 'Gas'), (2, 'Water')])
            {'id': id, 'title': title, 'created': '2026-03-01T00:00:00Z'},
        ]),
      );
    await pumpScreen(
      tester,
      const DocumentsScreen(),
      overrides: serverOverrides(server, database),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Gas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.check_box_outline_blank));
    await tester.pumpAndSettle();

    SemanticsNode card(String title) =>
        tester.getSemantics(find.bySemanticsLabel(RegExp('^$title')));
    expect(card('Gas'), isSemantics(hasSelectedState: true, isSelected: true));
    expect(
      card('Water'),
      isSemantics(hasSelectedState: true, isSelected: false),
    );
    semantics.dispose();
  });

  testWidgets('Scan in the bottom bar says when it is selected', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      localizedApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          bottomNavigationBar: ShellNavBar(location: '/scan', hasChat: true),
        ),
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Scan')),
      isSemantics(isButton: true, isSelected: true),
    );
    semantics.dispose();
  });

  for (final (name, screen) in [
    ('Scan review', (List<String> p) => ScanReviewScreen(imagePaths: p)),
    ('Enhance', (List<String> p) => EnhanceScreen(imagePaths: p)),
  ]) {
    testWidgets('the $name thumbnails say which page is selected', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final dir = tempDir();
      mockTempDirectory(tester, dir);
      await pumpScreen(
        tester,
        screen([writeJpeg(dir, 'a.jpg'), writeJpeg(dir, 'b.jpg')]),
      );
      await tester.pump(const Duration(milliseconds: 500));
      for (final (page, selected) in [(1, true), (2, false)]) {
        expect(
          tester.getSemantics(find.bySemanticsLabel('Page $page')),
          isSemantics(isButton: true, isSelected: selected),
        );
      }
      semantics.dispose();
    });
  }

  testWidgets('the button that deletes for good is readable in dark mode', (
    tester,
  ) async {
    final database = memoryDatabase();
    addTearDown(database.close);
    final server = FakeServer()
      ..on(
        'GET api/trash/',
        page([
          {'id': 1, 'title': 'Old bill', 'created': '2026-03-01T00:00:00Z'},
        ]),
      );
    await pumpScreen(
      tester,
      const TrashScreen(),
      overrides: serverOverrides(server, database),
      theme: AppTheme.dark(),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Old bill'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.delete_forever));
    await tester.pumpAndSettle();

    final button = find.byType(FilledButton);
    final back = tester
        .widget<Material>(
          find.descendant(of: button, matching: find.byType(Material)),
        )
        .color!;
    final text = tester
        .renderObject<RenderParagraph>(
          find.descendant(of: button, matching: find.byType(RichText)),
        )
        .text
        .style!
        .color!;
    expect(_contrast(text, back), greaterThanOrEqualTo(4.5));
  });

  testWidgets('a chip can be tapped above and below its drawn pill', (
    tester,
  ) async {
    var taps = 0;
    var holds = 0;
    await tester.pumpWidget(
      localizedApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            // Unbounded width, as in the saved view strip.
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                StampChip(
                  label: 'Unpaid',
                  rotated: false,
                  onTap: () => taps++,
                  onLongPress: () => holds++,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final centre = tester.getCenter(find.text('Unpaid'));
    for (final off in const [Offset(0, -21), Offset.zero, Offset(0, 21)]) {
      await tester.tapAt(centre + off);
      await tester.longPressAt(centre + off);
      await tester.pumpAndSettle();
    }
    expect((taps, holds), (3, 3));
  });

  testWidgets('a corner of a small crop is not covered by the edges', (
    tester,
  ) async {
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
                // 48 wide and high.
                initialCrop: const Rect.fromLTWH(0.25, 0.25, 0.24, 0.16),
                onCropChanged: (rect) => crop = rect,
              ),
            ),
          ),
        ),
      ),
    );
    final corner =
        tester.getTopLeft(find.byType(CropOverlay)) + const Offset(50, 75);
    await tester.dragFrom(corner + const Offset(6, 6), const Offset(-30, -30));
    await tester.pump();
    expect(crop!.left, lessThan(0.25));
    expect(crop!.top, lessThan(0.25));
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

  group('selected tags in the filter sheet stay readable', () {
    for (final (mode, theme) in [
      ('light', AppTheme.light),
      ('dark', AppTheme.dark),
    ]) {
      testWidgets(mode, (tester) async {
        // Without the app fonts the test font paints solid blocks, so the two
        // commonest colours of a label are its fill and its text.
        const colours = [..._serverColours, '#ff0000', '#ff4500'];
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(600, 4000);
        addTearDown(tester.view.reset);
        final screen = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: screen,
            child: ProviderScope(
            overrides: [
              tagsProvider.overrideWith(
                (ref) async => {
                  for (var i = 0; i < colours.length; i++)
                    i: Tag(
                      id: i,
                      name: 'Tag $i',
                      slug: 't$i',
                      colour: colours[i],
                    ),
                },
              ),
              correspondentsProvider.overrideWith((ref) async => const {}),
              documentTypesProvider.overrideWith((ref) async => const {}),
            ],
            child: localizedApp(
              theme: theme(),
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => FilterBottomSheet(
                        currentFilter: DocumentsFilter(
                          tagIds: [for (var i = 0; i < colours.length; i++) i],
                        ),
                        onApply: (_) {},
                      ),
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(screen),
        );
        late final ui.Image image;
        late final ByteData bytes;
        await tester.runAsync(() async {
          image = await boundary.toImage();
          bytes = (await image.toByteData())!;
        });
        for (var i = 0; i < colours.length; i++) {
          final label = tester.getRect(find.text('Tag $i'));
          final counts = <int, int>{};
          for (var y = label.top.ceil(); y < label.bottom.floor(); y++) {
            for (var x = label.left.ceil(); x < label.right.floor(); x++) {
              final rgba = bytes.getUint32((y * image.width + x) * 4);
              counts[rgba] = (counts[rgba] ?? 0) + 1;
            }
          }
          final common = counts.keys.toList()
            ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
          Color colour(int rgba) => Color(0xFF000000 | (rgba >> 8));
          expect(
            _contrast(colour(common[0]), colour(common[1])),
            greaterThanOrEqualTo(4.5),
            reason: 'tag ${colours[i]}',
          );
        }
        image.dispose();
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
