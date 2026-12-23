import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/design_tokens.dart';
import 'package:paperless_go/core/theme.dart';
import 'package:paperless_go/features/documents/document_content_section.dart';
import 'package:paperless_go/features/documents/document_text_search.dart';

import '../../helpers/localized_app.dart';

List<TextRange> _find(String content, String query) =>
    findInContent(SearchableText(content), query);

/// Longer than the pause after which the find bar searches.
const _afterPause = Duration(milliseconds: 200);

Future<void> _pump(
  WidgetTester tester,
  String content, {
  Locale locale = const Locale('en'),
  ThemeData? theme,
  double above = 0,
  Widget? header,
}) async {
  await tester.pumpWidget(
    localizedApp(
      locale: locale,
      theme: theme,
      home: Scaffold(
        appBar: AppBar(),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (above > 0) SizedBox(height: above),
            ?header,
            DocumentContentSection(content: content),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Find in content'));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField), query);
  await tester.pump(_afterPause);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String tooltip) async {
  await tester.tap(find.byTooltip(tooltip));
  await tester.pumpAndSettle();
}

Finder _textFinder(String content) => find.descendant(
  of: find.byType(SelectionArea),
  matching: find.byWidgetPredicate(
    (w) => w is RichText && w.text.toPlainText() == content,
  ),
);

RenderParagraph _paragraph(WidgetTester tester, String content) =>
    tester.renderObject<RenderParagraph>(_textFinder(content));

Rect _box(RenderParagraph paragraph, int start, int length) => paragraph
    .getBoxesForSelection(
      TextSelection(baseOffset: start, extentOffset: start + length),
    )
    .single
    .toRect();

Finder get _highlights => find.byWidgetPredicate(
  (w) => w is CustomPaint && '${w.painter.runtimeType}' == '_MatchPainter',
);

/// The text's box of [length] at [start] on the screen.
Rect _onScreen(WidgetTester tester, String content, int start, int length) {
  final paragraph = _paragraph(tester, content);
  return _box(
    paragraph,
    start,
    length,
  ).shift(paragraph.localToGlobal(Offset.zero));
}

/// Expects a match to be inside the page and clear of the pinned bar.
void _expectVisible(WidgetTester tester, Rect match) {
  final page = tester.getRect(find.byType(ListView));
  final bar = tester.getRect(find.byTooltip('Next match'));
  expect(bar.top, greaterThanOrEqualTo(page.top));
  expect(match.top, greaterThanOrEqualTo(bar.bottom));
  expect(match.bottom, lessThanOrEqualTo(page.bottom));
}

/// Resizes the page as the platform does while the keyboard moves.
Future<void> _moveKeyboard(WidgetTester tester, List<double> insets) async {
  for (final inset in insets) {
    tester.view.viewInsets = FakeViewPadding(
      bottom: inset * tester.view.devicePixelRatio,
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}

/// The pixels of the layers as they are, without painting anything again.
Future<Uint8List> _screen(WidgetTester tester) async {
  final layer = tester.binding.renderViews.single.debugLayer! as OffsetLayer;
  final bytes = await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & tester.view.physicalSize);
    final data = await image.toByteData();
    image.dispose();
    return data!.buffer.asUint8List();
  });
  return bytes!;
}

/// Expects the screen to look the same once everything is painted again.
///
/// The `paints` matcher calls the painter itself, so it cannot tell that a
/// layer on the screen is out of date.
Future<void> _expectUpToDate(WidgetTester tester) async {
  final shown = await _screen(tester);
  void repaint(RenderObject object) {
    object.markNeedsPaint();
    object.visitChildren(repaint);
  }

  repaint(tester.binding.renderViews.single);
  await tester.pump();
  final expected = await _screen(tester);
  var wrong = 0;
  for (var i = 0; i < expected.length; i += 4) {
    if (shown[i] != expected[i] ||
        shown[i + 1] != expected[i + 1] ||
        shown[i + 2] != expected[i + 2]) {
      wrong++;
    }
  }
  expect(wrong, 0, reason: 'pixels out of date');
}

double _contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05;
  final y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

void main() {
  group('findInContent', () {
    List<String> found(String content, String query) => [
      for (final range in _find(content, query))
        range.textInside(content),
    ];

    test('ignores case, also beyond ASCII', () {
      expect(found('Total TOTAL total', 'toTAL'), ['Total', 'TOTAL', 'total']);
      expect(found('Réception RÉCEPTION', 'réception'), [
        'Réception',
        'RÉCEPTION',
      ]);
      expect(found('ОПЛАТА оплата', 'Оплата'), ['ОПЛАТА', 'оплата']);
    });

    test('offsets hold after characters whose case changes the length', () {
      // Lowercasing the first or uppercasing the others adds code units.
      const content = 'İİİ ßßß ŉ ﬁ 😀 Invoice';
      expect(_find(content, 'INVOICE'), [
        TextRange(start: content.indexOf('Invoice'), end: content.length),
      ]);
      expect(found(content, '😀 i'), ['😀 I']);
    });

    test('takes every ASCII symbol literally', () {
      final symbols = [
        for (var c = 0x20; c < 0x7f; c++)
          if (!RegExp(r'\w').hasMatch(String.fromCharCode(c)))
            String.fromCharCode(c),
      ];
      final all = symbols.join();
      for (final symbol in symbols) {
        expect(_find('ab${all}cd', symbol), [
          TextRange(
            start: 2 + all.indexOf(symbol),
            end: 3 + all.indexOf(symbol),
          ),
        ], reason: symbol);
      }
      expect(found('a.b axb (a.b)', 'a.b'), ['a.b', 'a.b']);
      expect(found('digits 123', r'\d'), isEmpty);
      expect(found(all, all), [all]);
    });

    test('ignores accents and hyphens at the end of a line', () {
      const content = 'Résumé, resume and re\u0301sume\u0301: infor-\nmation';
      expect(found(content, 'resume'), [
        'Résumé',
        'resume',
        're\u0301sume\u0301',
      ]);
      expect(found(content, 'RÉSUMÉ'), hasLength(3));
      expect(found(content, 'information'), ['infor-\nmation']);
    });

    test('finds nothing for an empty or absent query', () {
      expect(_find('Invoice', ''), isEmpty);
      expect(_find('Invoice', 'receipt'), isEmpty);
      expect(_find('', 'receipt'), isEmpty);
    });
  });

  testWidgets('searches the new text when the content changes', (tester) async {
    await _pump(tester, 'café');
    await _open(tester);
    await _type(tester, 'cafe');
    expect(find.text('1 of 1'), findsOneWidget);

    await _pump(tester, 'un café, deux cafés');
    expect(find.text('1 of 2'), findsOneWidget);
    await _type(tester, 'cafes');
    expect(find.text('1 of 1'), findsOneWidget);
  });

  testWidgets('highlights each line of a word hyphenated at a line end', (
    tester,
  ) async {
    const content = 'Voici l’étés: infor-\nmation';
    await _pump(tester, content);
    await _open(tester);
    await _type(tester, 'information');

    final paragraph = _paragraph(tester, content);
    final first = _box(paragraph, content.indexOf('infor'), 6);
    final second = _box(paragraph, content.indexOf('mation'), 6);
    expect(second.top, greaterThanOrEqualTo(first.bottom - 1));
    expect(
      _highlights,
      paints
        ..rect(rect: first)
        ..rect(rect: first.inflate(1))
        ..rect(rect: second)
        ..rect(rect: second.inflate(1)),
    );
  });

  for (final (name, theme, tokens) in [
    ('light', AppTheme.light(), AppTokens.light),
    ('dark', AppTheme.dark(), AppTokens.dark),
  ]) {
    testWidgets('$name: highlights all matches, the current one distinctly', (
      tester,
    ) async {
      const content = 'İ été 😀 ÉTÉ\n(été) fin';
      await _pump(tester, content, theme: theme);
      expect(_highlights, findsNothing);
      await _open(tester);
      await _type(tester, 'Été');

      final paragraph = _paragraph(tester, content);
      final boxes = [
        for (final range in _find(content, 'été'))
          _box(paragraph, range.start, 3),
      ];
      expect(boxes, hasLength(3));
      expect(
        paragraph.localToGlobal(Offset.zero),
        tester.getTopLeft(_highlights),
      );
      Rect underline(Rect r) =>
          Rect.fromLTRB(r.left, r.bottom - 1, r.right, r.bottom);
      expect(
        _highlights,
        paints
          ..rect(rect: boxes[0], color: tokens.accentSoft)
          ..rect(
            rect: boxes[0].inflate(1),
            color: tokens.accentEmphasis,
            style: PaintingStyle.stroke,
          )
          ..rect(rect: boxes[1], color: tokens.accentSoft)
          ..rect(rect: underline(boxes[1]), color: tokens.accentEmphasis)
          ..rect(rect: boxes[2], color: tokens.accentSoft)
          ..rect(rect: underline(boxes[2]), color: tokens.accentEmphasis),
      );

      final color = paragraph.text.style!.color!;
      expect(_contrast(color, tokens.accentSoft), greaterThan(4.5));
      expect(_contrast(tokens.accentEmphasis, tokens.card), greaterThan(3));

      await _tap(tester, 'Next match');
      expect(
        _highlights,
        paints
          ..rect(rect: boxes[0], color: tokens.accentSoft)
          ..rect(rect: underline(boxes[0]))
          ..rect(rect: boxes[1], color: tokens.accentSoft)
          ..rect(rect: boxes[1].inflate(1), style: PaintingStyle.stroke),
      );
    });
  }

  testWidgets('counts the matches and wraps around at both ends', (
    tester,
  ) async {
    await _pump(tester, 'a.b axb A.B a.b');
    await _open(tester);
    await _type(tester, 'a.b');
    expect(find.text('1 of 3'), findsOneWidget);
    await _tap(tester, 'Next match');
    expect(find.text('2 of 3'), findsOneWidget);
    await _tap(tester, 'Next match');
    expect(find.text('3 of 3'), findsOneWidget);
    await _tap(tester, 'Next match');
    expect(find.text('1 of 3'), findsOneWidget);
    await _tap(tester, 'Previous match');
    expect(find.text('3 of 3'), findsOneWidget);
    await _tap(tester, 'Previous match');
    expect(find.text('2 of 3'), findsOneWidget);
  });

  testWidgets('the keyboard action goes on and keeps the field focused', (
    tester,
  ) async {
    await _pump(tester, 'one two one');
    await _open(tester);
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.enterText(find.byType(TextField), 'one');
    // Before the pause is over: searches at once.
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(find.text('1 of 2'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(find.text('2 of 2'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.pumpAndSettle();
    expect(find.text('2 of 2'), findsOneWidget);
  });

  testWidgets('no matches, a cleared field and a closed bar', (tester) async {
    const content = 'Invoice 401';
    await _pump(tester, content);
    await _open(tester);
    bool enabled(String tooltip) =>
        tester
            .widget<IconButton>(
              find.ancestor(
                of: find.byTooltip(tooltip),
                matching: find.byType(IconButton),
              ),
            )
            .onPressed !=
        null;
    expect(find.text('No matches'), findsNothing);
    expect(enabled('Next match'), isFalse);

    await _type(tester, 'receipt');
    expect(find.text('No matches'), findsOneWidget);
    expect(enabled('Next match'), isFalse);
    expect(enabled('Previous match'), isFalse);
    expect(_highlights, paintsNothing);

    await _type(tester, 'invoice');
    expect(find.text('1 of 1'), findsOneWidget);
    expect(enabled('Next match'), isTrue);
    expect(_highlights, isNot(paintsNothing));

    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.text('1 of 1'), findsNothing);
    expect(find.text('No matches'), findsNothing);
    expect(enabled('Next match'), isFalse);
    expect(_highlights, paintsNothing);

    await _type(tester, 'invoice');
    await _tap(tester, 'Close search');
    expect(find.byType(TextField), findsNothing);
    expect(_highlights, findsNothing);
    expect(_textFinder(content), findsOneWidget);

    await _open(tester);
    expect(find.text('invoice'), findsNothing);
    expect(find.text('1 of 1'), findsNothing);
  });

  testWidgets('scrolls to each match and keeps the bar in reach', (
    tester,
  ) async {
    final lines = List.generate(600, (i) => 'OCR line $i');
    for (final i in [150, 151, 400, 599]) {
      lines[i] = 'needle $i';
    }
    final content = lines.join('\n');
    await _pump(tester, content, above: 300);
    await _open(tester);
    await _type(tester, 'NEEDLE');

    void expectAt(int line) => _expectVisible(
      tester,
      _onScreen(tester, content, content.indexOf('needle $line'), 6),
    );
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    expectAt(150);
    final offset = position.pixels;
    expect(offset, greaterThan(0));

    // The next line is already on the page, which stays where it is.
    await _tap(tester, 'Next match');
    expectAt(151);
    expect(position.pixels, offset);
    await _tap(tester, 'Next match');
    expectAt(400);
    await _tap(tester, 'Next match');
    expectAt(599);
    await _tap(tester, 'Next match');
    expectAt(150);
    await _tap(tester, 'Previous match');
    expectAt(599);

    // Scrolling by hand, from the first lines to others not looked up yet.
    position.jumpTo(0);
    await tester.pump();
    final paragraph = _paragraph(tester, content);
    for (final line in [150, 400]) {
      final box = _box(paragraph, content.indexOf('needle $line'), 6);
      expect(_highlights, isNot(paints..rect(rect: box)));
      while (_onScreen(
            tester,
            content,
            content.indexOf('needle $line'),
            6,
          ).bottom >
          tester.getRect(find.byType(ListView)).bottom) {
        position.jumpTo(position.pixels + 50);
        await tester.pump();
      }
      expect(_highlights, paints..rect(rect: box));
    }

    // A match on the page but under the bar is not in view.
    final covered = _onScreen(
      tester,
      content,
      content.indexOf('needle 400'),
      6,
    );
    position.jumpTo(
      position.pixels +
          covered.top -
          tester.getRect(find.byType(ListView)).top -
          Spacing.sm,
    );
    await tester.pump();
    await _tap(tester, 'Previous match');
    expectAt(400);
    await _tap(tester, 'Next match');
    expectAt(599);

    // Typing with the bar pinned does not move a page that shows the match.
    final pinned = position.pixels;
    await _type(tester, 'needle 599');
    expect(position.pixels, pinned);
    expect(find.text('1 of 1'), findsOneWidget);
  });

  testWidgets('keeps the match clear of the keyboard', (tester) async {
    addTearDown(tester.view.reset);
    final lines = List.generate(200, (i) => 'OCR line $i');
    lines[30] = 'needle';
    final content = lines.join('\n');
    await _pump(tester, content);
    await _open(tester);
    await _type(tester, 'needle');
    final match = content.indexOf('needle');
    final page = tester.getRect(find.byType(ListView));
    expect(
      _onScreen(tester, content, match, 6).bottom,
      greaterThan(page.bottom - 300),
      reason: 'the keyboard would cover it',
    );

    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(ListView)).bottom, page.bottom - 300);
    _expectVisible(tester, _onScreen(tester, content, match, 6));
  });

  testWidgets('hiding the keyboard leaves the page where it was scrolled to', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    final lines = List.generate(400, (i) => 'OCR line $i');
    lines[30] = 'needle';
    final content = lines.join('\n');
    await _pump(tester, content);
    await _open(tester);
    await _type(tester, 'needle');
    await _moveKeyboard(tester, [80, 160, 240, 300]);
    final match = content.indexOf('needle');
    _expectVisible(tester, _onScreen(tester, content, match, 6));

    for (var i = 0; i < 2; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -250));
      await tester.pumpAndSettle();
    }
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    final page = tester.getRect(find.byType(ListView));
    final scrolledTo = position.pixels;
    expect(
      _onScreen(tester, content, match, 6).bottom,
      lessThan(page.top),
      reason: 'the reader has left the match',
    );

    // The back gesture hides the keyboard but does not take the focus.
    await _moveKeyboard(tester, [240, 160, 80, 0]);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );
    expect(position.pixels, scrolledTo);

    // It can cover the match again when it comes back.
    await _moveKeyboard(tester, [80, 160, 240, 300]);
    _expectVisible(tester, _onScreen(tester, content, match, 6));
  });

  testWidgets('highlights the text that hiding the keyboard uncovers', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    final content = List.generate(400, (i) => 'needle $i').join('\n');
    await _pump(tester, content, theme: AppTheme.light());
    await _open(tester);
    await _moveKeyboard(tester, [80, 160, 300]);
    await _type(tester, 'needle');
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(1000);
    await tester.pumpAndSettle();
    // Less than the margin that is looked up around the page.
    for (var i = 0; i < 19; i++) {
      position.jumpTo(position.pixels + 20);
      await tester.pump();
    }
    await _moveKeyboard(tester, [160, 80, 0]);
    expect(position.pixels, 1380);
    await _expectUpToDate(tester);
  });

  testWidgets('highlights the text that moves up when content above shrinks', (
    tester,
  ) async {
    final content = List.generate(400, (i) => 'needle $i').join('\n');
    final height = ValueNotifier(550.0);
    addTearDown(height.dispose);
    await _pump(
      tester,
      content,
      theme: AppTheme.light(),
      header: ValueListenableBuilder(
        valueListenable: height,
        builder: (_, value, _) => SizedBox(height: value),
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -100));
    await tester.pumpAndSettle();
    await _open(tester);
    await _type(tester, 'needle');
    height.value = 50;
    await tester.pumpAndSettle();
    await _expectUpToDate(tester);
  });

  testWidgets('the bar stays on top when the keyboard hides at the end', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    final content = List.generate(400, (i) => 'needle $i').join('\n');
    await _pump(tester, content, theme: AppTheme.light());
    await _open(tester);
    await _moveKeyboard(tester, [80, 160, 300]);
    await _type(tester, 'needle');
    await _tap(tester, 'Previous match');
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    await _moveKeyboard(tester, [160, 80, 0]);
    await _expectUpToDate(tester);
  });

  testWidgets('an open search survives scrolling the section away', (
    tester,
  ) async {
    await _pump(tester, 'Invoice 401\n' * 100, above: 3000);
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    position.jumpTo(2900);
    await tester.pumpAndSettle();
    await _open(tester);
    await _type(tester, 'invoice');
    FocusManager.instance.primaryFocus?.unfocus();
    position.jumpTo(0);
    await tester.pumpAndSettle();
    position.jumpTo(2900);
    await tester.pumpAndSettle();
    expect(find.text('1 of 100'), findsOneWidget);
  });

  testWidgets('searches again when the text changes', (tester) async {
    await _pump(tester, 'one one one');
    await _open(tester);
    await _type(tester, 'one');
    expect(find.text('1 of 3'), findsOneWidget);
    await _pump(tester, 'one');
    expect(find.text('1 of 1'), findsOneWidget);
  });

  testWidgets('the text can still be selected and copied during a search', (
    tester,
  ) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    const content = 'Invoice 401 total';
    await _pump(tester, content);
    await _open(tester);
    await _type(tester, 'invoice');

    final paragraph = _paragraph(tester, content);
    final gesture = await tester.startGesture(
      _onScreen(tester, content, 1, 1).center,
    );
    await tester.pump(kLongPressTimeout + kPressTimeout);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(paragraph.selections, [
      const TextSelection(baseOffset: 0, extentOffset: 7),
    ]);
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(copied, ['Invoice']);

    // Opening the find bar takes the focus from a selection.
    await _tap(tester, 'Close search');
    await tester.longPressAt(_onScreen(tester, content, 1, 1).center);
    await tester.pumpAndSettle();
    await _open(tester);
    expect(
      tester
          .state<EditableTextState>(find.byType(EditableText))
          .widget
          .focusNode
          .hasFocus,
      isTrue,
    );
  });

  testWidgets('typing in a very long text leaves its widget alone', (
    tester,
  ) async {
    final content = List.generate(
      10000,
      (i) => 'Line $i of a very long OCR transcript of an invoice',
    ).join('\n');
    expect(content.length, greaterThan(500000));
    await _pump(tester, content);
    await _open(tester);

    final paragraph = _paragraph(tester, content);
    final rebuilt = <Widget>[];
    debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget);
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    final text = tester.widget(_textFinder(content));

    // Faster than the pause: nothing is searched until the last key.
    for (final query in ['i', 'in', 'inv', 'invo']) {
      await tester.enterText(find.byType(TextField), query);
      await tester.pump(const Duration(milliseconds: 50));
      expect(_highlights, paintsNothing);
      expect(paragraph.debugNeedsLayout, isFalse);
    }
    await tester.pump(_afterPause);
    expect(find.text('1 of 10000'), findsOneWidget);
    await _tap(tester, 'Previous match');
    expect(find.text('10000 of 10000'), findsOneWidget);
    debugOnRebuildDirtyWidget = null;

    expect(rebuilt, isNotEmpty);
    expect(rebuilt.whereType<DocumentContentSection>(), isEmpty);
    expect(rebuilt.whereType<SelectionArea>(), isEmpty);
    expect(tester.widget(_textFinder(content)), same(text));
    expect(_paragraph(tester, content), same(paragraph));

    // Of tens of thousands of matches, only those near the page are painted.
    await _type(tester, 'i');
    final canvas = TestRecordingCanvas();
    final box = tester.renderObject<RenderCustomPaint>(_highlights);
    box.painter!.paint(canvas, box.size);
    expect(_find(content, 'i').length, greaterThan(30000));
    expect(canvas.invocations.length, inInclusiveRange(100, 2000));
  });

  testWidgets('screen reader labels', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, 'Invoice 401, invoice 402');
    expect(
      find.semantics.byPredicate((node) => node.tooltip == 'Find in content'),
      findsOne,
    );
    await _open(tester);
    await _type(tester, 'invoice');
    expect(
      tester.getSemantics(find.text('Content')),
      isSemantics(label: 'Content', isHeader: true),
    );
    expect(
      tester.getSemantics(find.byType(EditableText)),
      isSemantics(value: 'invoice', isTextField: true, isLiveRegion: false),
    );
    expect(
      tester.getSemantics(find.text('1 of 2')),
      isSemantics(label: 'Match 1 of 2', isLiveRegion: true),
    );
    for (final tooltip in ['Previous match', 'Next match', 'Close search']) {
      expect(
        tester.getSemantics(find.byTooltip(tooltip)),
        isSemantics(tooltip: tooltip, isButton: true, isEnabled: true),
      );
    }
    await _type(tester, 'receipt');
    expect(
      tester.getSemantics(find.text('No matches')),
      isSemantics(label: 'No matches', isLiveRegion: true),
    );
    semantics.dispose();
  });

  testWidgets('French strings fit a small phone with large text', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await _pump(
      tester,
      'Réception, RÉCEPTION',
      locale: const Locale('fr'),
      theme: AppTheme.light(),
    );
    await _tap(tester, 'Rechercher dans le contenu');
    expect(find.text('Rechercher dans le contenu'), findsOneWidget);
    await _type(tester, 'réception');
    expect(find.text('1 sur 2'), findsOneWidget);
    expect(find.bySemanticsLabel('Occurrence 1 sur 2'), findsOneWidget);
    await _tap(tester, 'Occurrence suivante');
    expect(find.text('2 sur 2'), findsOneWidget);
    await _tap(tester, 'Occurrence précédente');
    expect(find.text('1 sur 2'), findsOneWidget);
    await _type(tester, 'facture');
    expect(find.text('Aucun résultat'), findsOneWidget);
    await _tap(tester, 'Fermer la recherche');
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('leaving with a search pending does nothing', (tester) async {
    await _pump(tester, 'Invoice 401');
    await _open(tester);
    await tester.enterText(find.byType(TextField), 'invoice');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(_afterPause);
    expect(tester.takeException(), isNull);
  });
}
