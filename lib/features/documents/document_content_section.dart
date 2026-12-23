import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/design_tokens.dart';
import '../../l10n/l10n.dart';
import 'document_text_search.dart';

/// Every place [query] occurs in [content], ignoring case, accents and hyphens
/// at the end of a line, as offsets into the original text.
@visibleForTesting
List<TextRange> findInContent(SearchableText content, String query) => [
  for (final match in content.find(
    RegExp(searchSource(query), caseSensitive: false, unicode: true),
  ))
    TextRange(start: match.start, end: match.end),
];

class _FindResult {
  const _FindResult({
    this.query = '',
    this.matches = const [],
    this.current = 0,
  });

  final String query;
  final List<TextRange> matches;
  final int current;
}

/// The OCR text of a document, with a find bar.
///
/// Find results only reach the bar and the highlight layer. The text widget is
/// not rebuilt or laid out again while the user types, as a transcript can be
/// hundreds of kilobytes long.
class DocumentContentSection extends StatefulWidget {
  const DocumentContentSection({super.key, required this.content});

  final String content;

  @override
  State<DocumentContentSection> createState() => _DocumentContentSectionState();
}

class _DocumentContentSectionState extends State<DocumentContentSection>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  static const _searchDelay = Duration(milliseconds: 150);

  final _query = TextEditingController();
  final _focus = FocusNode();
  final _result = ValueNotifier(const _FindResult());
  final _barKey = GlobalKey();
  final _textKey = GlobalKey();

  /// Changes when the page is resized or its content grows or shrinks, which
  /// a [ScrollPosition] does not report to its listeners.
  final _metrics = ValueNotifier<ScrollMetrics?>(null);
  ScrollNotificationObserverState? _observer;

  /// Reports everything that can move the text within the page.
  late Listenable _viewport;
  Timer? _pending;

  /// Made from the content for the first search.
  SearchableText? _searchable;
  bool _open = false;
  double _keyboardInset = 0;

  /// The details list drops children that scroll away; keep an open search.
  @override
  bool get wantKeepAlive => _open;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _keyboardInset = View.of(context).viewInsets.bottom;
    _observer?.removeListener(_onScrollNotification);
    // Provided by the Scaffold.
    _observer = ScrollNotificationObserver.maybeOf(context)
      ?..addListener(_onScrollNotification);
    _viewport = Listenable.merge([
      Scrollable.maybeOf(context)?.position,
      _metrics,
    ]);
  }

  void _onScrollNotification(ScrollNotification notification) =>
      _metrics.value = notification.metrics;

  @override
  void didUpdateWidget(DocumentContentSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.content == widget.content) return;
    _searchable = null;
    if (_open) {
      // Not during build: the find bar listens to the result.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _open) _search();
      });
    }
  }

  /// A growing keyboard may cover the match. One that slides away does not, and
  /// must leave the reader where they have scrolled to.
  @override
  void didChangeMetrics() {
    final previous = _keyboardInset;
    _keyboardInset = View.of(context).viewInsets.bottom;
    if (_focus.hasFocus && _keyboardInset > previous) _revealCurrent();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _observer?.removeListener(_onScrollNotification);
    _pending?.cancel();
    _query.dispose();
    _focus.dispose();
    _result.dispose();
    _metrics.dispose();
    super.dispose();
  }

  void _openFind() {
    setState(() => _open = true);
    updateKeepAlive();
    // Not autofocus, which does nothing while the selected text has the focus.
    _focus.requestFocus();
  }

  void _closeFind() {
    _pending?.cancel();
    _query.clear();
    _searchable = null;
    _result.value = const _FindResult();
    setState(() => _open = false);
    updateKeepAlive();
  }

  void _onQueryChanged(String query) {
    _pending?.cancel();
    if (query.isEmpty) {
      _search();
    } else {
      _pending = Timer(_searchDelay, _search);
    }
  }

  void _search() {
    _pending?.cancel();
    final query = _query.text;
    _result.value = _FindResult(
      query: query,
      matches: query.isEmpty
          ? const []
          : findInContent(
              _searchable ??= SearchableText(widget.content),
              query,
            ),
    );
    _revealCurrent();
  }

  /// Moves [delta] matches on, wrapping around at both ends.
  void _step(int delta) {
    if (_query.text != _result.value.query) {
      _search();
      return;
    }
    final result = _result.value;
    if (result.matches.isEmpty) return;
    _result.value = _FindResult(
      query: result.query,
      matches: result.matches,
      current: (result.current + delta) % result.matches.length,
    );
    _revealCurrent();
  }

  RenderParagraph? _paragraph() {
    RenderParagraph? found;
    void visit(RenderObject object) {
      if (object is RenderParagraph) {
        found = object;
      } else if (found == null) {
        object.visitChildren(visit);
      }
    }

    final root = _textKey.currentContext?.findRenderObject();
    if (root != null) visit(root);
    return found;
  }

  void _revealCurrent() {
    // After the frame, when the bar and a resized page have been laid out.
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _scrollToCurrent() {
    if (!mounted || !_open || _result.value.matches.isEmpty) return;
    final position = Scrollable.maybeOf(context)?.position;
    final paragraph = _paragraph();
    final viewport = RenderAbstractViewport.maybeOf(paragraph);
    if (position == null || paragraph == null || viewport == null) return;

    final match = _result.value.matches[_result.value.current];
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: match.start, extentOffset: match.end),
    );
    if (boxes.isEmpty) return;
    final rect = boxes
        .map((box) => box.toRect())
        .reduce((a, b) => a.expandToInclude(b));
    // The pinned bar hides the top of the viewport.
    final barHeight = _barKey.currentContext?.size?.height ?? 0;
    final target = Rect.fromLTRB(
      rect.left,
      rect.top - barHeight - Spacing.sm,
      rect.right,
      rect.bottom + Spacing.sm,
    );
    double reveal(double alignment) =>
        viewport.getOffsetToReveal(paragraph, alignment, rect: target).offset;
    final atTop = reveal(0);
    final atBottom = reveal(1);
    if (atBottom <= position.pixels && position.pixels <= atTop) return;

    // When the bar and the match do not both fit, prefer the match.
    final offset = (atBottom > atTop ? atBottom : reveal(0.5)).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      position.jumpTo(offset);
    } else {
      position.animateTo(
        offset,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final tokens = AppTokens.of(context);
    return Semantics(
      container: true,
      // Without this the heading, the text and the find field are one node.
      explicitChildNodes: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    context.l10n.detailContent,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ),
              if (!_open)
                IconButton(
                  icon: const Icon(Icons.search),
                  tooltip: context.l10n.detailContentFind,
                  onPressed: _openFind,
                ),
            ],
          ),
          const SizedBox(height: 8),
          // Bottom to top, so that the bar is painted over the text.
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            verticalDirection: VerticalDirection.up,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Stack(
                  fit: StackFit.passthrough,
                  children: [
                    if (_open)
                      Positioned.fill(
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: _MatchPainter(
                              result: _result,
                              viewport: _viewport,
                              paragraph: _paragraph,
                              fill: tokens.accentSoft,
                              mark: tokens.accentEmphasis,
                            ),
                          ),
                        ),
                      ),
                    // Let the details ListView scroll the entire OCR transcript.
                    RepaintBoundary(
                      key: const ValueKey('content'),
                      child: SelectionArea(
                        child: Text(
                          widget.content,
                          key: _textKey,
                          // Secondary text is too faint on a highlight.
                          style: _open
                              ? theme.textTheme.bodySmall?.copyWith(
                                  color: tokens.ink,
                                )
                              : theme.textTheme.bodySmall,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_open)
                _StickyTop(
                  key: _barKey,
                  viewport: _viewport,
                  child: _FindBar(
                    controller: _query,
                    focusNode: _focus,
                    result: _result,
                    onChanged: _onQueryChanged,
                    onStep: _step,
                    onClose: _closeFind,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FindBar extends StatelessWidget {
  const _FindBar({
    required this.controller,
    required this.focusNode,
    required this.result,
    required this.onChanged,
    required this.onStep,
    required this.onClose,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueNotifier<_FindResult> result;
  final ValueChanged<String> onChanged;
  final ValueChanged<int> onStep;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = AppTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
      decoration: BoxDecoration(
        color: tokens.paper,
        border: Border(bottom: BorderSide(color: tokens.line)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ValueListenableBuilder(
          valueListenable: result,
          builder: (context, found, field) {
            final total = found.matches.length;
            final current = found.current + 1;
            final (count, spoken) = switch (found) {
              // A blank keeps the height, so the text below does not move.
              _FindResult(query: '') => (' ', ''),
              _FindResult(matches: []) => (
                l10n.detailContentNoMatches,
                l10n.detailContentNoMatches,
              ),
              _ => (
                l10n.detailContentMatchCount(current, total),
                l10n.detailContentMatchCountLabel(current, total),
              ),
            };
            return Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      field!,
                      const SizedBox(height: Spacing.xs),
                      Semantics(
                        liveRegion: true,
                        label: spoken,
                        excludeSemantics: true,
                        child: Text(
                          count,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_up),
                  tooltip: l10n.detailContentPreviousMatch,
                  onPressed: total == 0 ? null : () => onStep(-1),
                ),
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_down),
                  tooltip: l10n.detailContentNextMatch,
                  onPressed: total == 0 ? null : () => onStep(1),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: l10n.detailContentCloseFind,
                  onPressed: onClose,
                ),
              ],
            );
          },
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            onChanged: onChanged,
            // Replaces the default, which would close the keyboard.
            onEditingComplete: () => onStep(1),
            textInputAction: TextInputAction.search,
            autocorrect: false,
            // The bar is pinned; padding would scroll the page on each key.
            scrollPadding: EdgeInsets.zero,
            decoration: InputDecoration(
              isDense: true,
              hintText: l10n.detailContentFind,
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints the matches behind the text.
///
/// Must fill the same box as the paragraph, whose coordinates it uses.
class _MatchPainter extends CustomPainter {
  _MatchPainter({
    required this.result,
    required this.viewport,
    required this.paragraph,
    required this.fill,
    required this.mark,
  }) : super(repaint: Listenable.merge([result, viewport]));

  /// Extra height looked up around the viewport.
  static const _margin = 400.0;

  final ValueNotifier<_FindResult> result;
  final Listenable viewport;
  final RenderParagraph? Function() paragraph;
  final Color fill;
  final Color mark;

  /// The boxes near the viewport by match index, and what they were read for.
  /// Reading them walks all lines, too slow to repeat on each scrolled frame.
  Map<int, List<Rect>> _boxes = const {};
  List<TextRange>? _boxesMatches;
  Size? _boxesSize;
  double _boxesTop = 0;
  double _boxesBottom = 0;

  @override
  void paint(Canvas canvas, Size size) {
    final matches = result.value.matches;
    final text = paragraph();
    if (matches.isEmpty || text == null) return;

    var top = 0.0;
    var bottom = size.height;
    final page = RenderAbstractViewport.maybeOf(text);
    if (page != null) {
      final origin = text.localToGlobal(Offset.zero, ancestor: page).dy;
      top = math.max(top, -origin);
      bottom = math.min(bottom, page.paintBounds.height - origin);
      if (top >= bottom) return;
    }
    if (!identical(matches, _boxesMatches) ||
        size != _boxesSize ||
        top < _boxesTop ||
        bottom > _boxesBottom) {
      _boxesMatches = matches;
      _boxesSize = size;
      _boxesTop = math.max(0, top - _margin);
      _boxesBottom = math.min(size.height, bottom + _margin);
      _boxes = _readBoxes(text, matches);
    }

    final fillPaint = Paint()..color = fill;
    final underline = Paint()..color = mark;
    final outline = Paint()
      ..color = mark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final MapEntry(key: index, value: rects) in _boxes.entries) {
      for (final rect in rects) {
        canvas.drawRect(rect, fillPaint);
        // The shape, not only the colour, sets the current match apart.
        if (index == result.value.current) {
          canvas.drawRect(rect.inflate(1), outline);
        } else {
          canvas.drawRect(
            Rect.fromLTRB(rect.left, rect.bottom - 1, rect.right, rect.bottom),
            underline,
          );
        }
      }
    }
  }

  /// The boxes between [_boxesTop] and [_boxesBottom] only, as a short query
  /// can match tens of thousands of times.
  Map<int, List<Rect>> _readBoxes(
    RenderParagraph text,
    List<TextRange> matches,
  ) {
    // Both edges, as a right-to-left line starts at the right.
    int offsetAt(double x, double y) =>
        text.getPositionForOffset(Offset(x, y)).offset;
    final right = text.size.width;
    final first = math.min(offsetAt(0, _boxesTop), offsetAt(right, _boxesTop));
    final last = math.max(
      offsetAt(0, _boxesBottom),
      offsetAt(right, _boxesBottom),
    );
    return {
      for (
        var i = _firstEndingAfter(matches, first);
        i < matches.length && matches[i].start <= last;
        i++
      )
        i: [
          for (final box in text.getBoxesForSelection(
            TextSelection(
              baseOffset: matches[i].start,
              extentOffset: matches[i].end,
            ),
          ))
            box.toRect(),
        ],
    };
  }

  static int _firstEndingAfter(List<TextRange> matches, int offset) {
    var low = 0;
    var high = matches.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (matches[middle].end <= offset) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    return low;
  }

  @override
  bool shouldRepaint(_MatchPainter oldDelegate) =>
      oldDelegate.viewport != viewport ||
      oldDelegate.fill != fill ||
      oldDelegate.mark != mark;
}

/// Keeps [child] at the top of the viewport while its parent is scrolled
/// through, so that the find buttons stay within reach.
///
/// Must be at the top of its parent. It works from inside a list item, where a
/// pinned sliver cannot be used.
class _StickyTop extends SingleChildRenderObjectWidget {
  const _StickyTop({super.key, required this.viewport, super.child});

  final Listenable viewport;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStickyTop(viewport);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderStickyTop renderObject,
  ) => renderObject.viewport = viewport;
}

class _RenderStickyTop extends RenderProxyBox {
  _RenderStickyTop(this._viewport);

  Listenable _viewport;
  set viewport(Listenable value) {
    if (value == _viewport) return;
    if (attached) _viewport.removeListener(_onMoved);
    _viewport = value;
    if (attached) _viewport.addListener(_onMoved);
    _onMoved();
  }

  void _onMoved() {
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _viewport.addListener(_onMoved);
  }

  @override
  void detach() {
    _viewport.removeListener(_onMoved);
    super.detach();
  }

  /// How far down to move, read from the current layout.
  Offset get _shift {
    final viewport = RenderAbstractViewport.maybeOf(this);
    final container = parent;
    if (viewport == null || container is! RenderBox) return Offset.zero;
    final top = MatrixUtils.transformPoint(
      getTransformTo(viewport),
      Offset.zero,
    ).dy;
    // A kept-alive item outside the viewport has no position.
    if (!top.isFinite) return Offset.zero;
    final room = math.max(0.0, container.size.height - size.height);
    return Offset(0, (-top).clamp(0.0, room));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      super.paint(context, offset + _shift);

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final shift = _shift;
    transform.translateByDouble(shift.dx, shift.dy, 0, 1);
  }

  // The child is painted outside this box, so there is no bounds check.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      hitTestChildren(result, position: position);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: _shift,
        position: position,
        hitTest: (result, transformed) =>
            super.hitTestChildren(result, position: transformed),
      );
}
