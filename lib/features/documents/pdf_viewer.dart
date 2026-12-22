import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import 'pdf_preview_document.dart';

// F-Droid builds replace this file with pdf_viewer_stub.dart, which has no
// search. No other file in lib may import pdfrx: its PDFium library is a
// prebuilt binary, which F-Droid does not accept.

/// Marks a match. Translucent, because it is painted over the page.
@visibleForTesting
const pdfMatchColor = Color(0x66FFEB3B);

/// Marks the current match.
@visibleForTesting
const pdfCurrentMatchColor = Color(0x80FF6D00);

Future<PdfPreviewDocument> openPdfPreview(String path) async {
  await pdfrxFlutterInitialize();
  // Progressive loading leaves later pages without text until they are shown,
  // so a search would skip them without saying so.
  final document = await PdfDocument.openFile(
    path,
    useProgressiveLoading: false,
  );
  // PDFium opens some damaged files as a document without pages.
  if (document.pages.isEmpty) {
    await document.dispose();
    throw const FormatException('The PDF has no pages');
  }
  return _PdfrxPreview(path, document);
}

/// Where the characters from [start] to [end] are on the page: one rectangle
/// per line, as a single box around a wrapped phrase would cover other words.
@visibleForTesting
List<PdfRect> pdfLineRects(PdfPageText text, int start, int end) => [
  for (final line in RegExp(
    r'[^\r\n]+',
  ).allMatches(text.fullText.substring(start, end)))
    text.charRects.boundingRect(
      start: start + line.start,
      end: start + line.end,
    ),
];

class _PdfrxPreview implements PdfPreviewDocument {
  _PdfrxPreview(String path, this._document)
    // A key of its own: the next preview of this path is another download.
    : _ref = PdfDocumentRefDirect(
        _document,
        autoDispose: false,
        key: PdfDocumentRefKey(path, [_document]),
      ) {
    search.addListener(_repaint);
  }

  final PdfDocument _document;
  final PdfDocumentRef _ref;
  final _controller = PdfViewerController();
  final _texts = <int, PdfPageText>{};
  final _rects = Expando<List<PdfRect>>();

  /// A match closer than this to the edge of the view, in page points, is
  /// scrolled to as if it were out of view.
  static const _margin = 16.0;

  bool _ready = false;
  bool _disposed = false;

  @override
  final ValueNotifier<PdfPagePosition?> position = ValueNotifier(null);

  @override
  late final PdfTextSearch search = PdfTextSearch(
    pageCount: _document.pages.length,
    loadText: _loadText,
    reveal: _reveal,
  );

  Future<String> _loadText(int page) async {
    final text = await _document.pages[page - 1].loadStructuredText();
    _texts[page] = text;
    return text.fullText;
  }

  List<PdfRect> _rectsOf(PdfTextMatch match) =>
      _rects[match] ??= pdfLineRects(
        _texts[match.page]!,
        match.start,
        match.end,
      );

  void _reveal(PdfTextMatch match) {
    // _onReady catches up when the search was faster than the first layout.
    if (!_ready || _disposed) return;
    final rects = [
      for (final rect in _rectsOf(match))
        _controller.calcRectForRectInsidePage(
          pageNumber: match.page,
          rect: rect,
        ),
    ];
    if (rects.isEmpty) return;
    final area = rects.reduce((a, b) => a.expandToInclude(b));
    final view = _controller.visibleRect.deflate(_margin);
    if (view.contains(area.topLeft) && view.contains(area.bottomRight)) return;
    // Centred, so that most of the view, and with it the page number in the
    // title, belongs to the page of the match.
    unawaited(_controller.goTo(_controller.calcMatrixFor(area.center)));
  }

  void _repaint() {
    if (_ready && !_disposed) _controller.invalidate();
  }

  void _onReady() {
    if (_disposed) return;
    _ready = true;
    _onPageChanged(_controller.pageNumber);
    if (search.current case final match?) _reveal(match);
  }

  void _onPageChanged(int? page) {
    if (_disposed) return;
    position.value = (page: page ?? 1, count: _document.pages.length);
  }

  void _paintMatches(Canvas canvas, Rect pageRect, PdfPage page) {
    final current = search.current;
    for (final match in search.matchesOn(page.pageNumber)) {
      final paint = Paint()
        ..blendMode = BlendMode.multiply // Keeps black text black.
        ..color = identical(match, current)
            ? pdfCurrentMatchColor
            : pdfMatchColor;
      for (final rect in _rectsOf(match)) {
        canvas.drawRect(
          rect.toRectInDocument(page: page, pageRect: pageRect),
          paint,
        );
      }
    }
  }

  @override
  Widget buildView({required Widget Function(Object error) errorBuilder}) =>
      PdfViewer(
    _ref,
    controller: _controller,
    params: PdfViewerParams(
      backgroundColor: Colors.black, // Forced-dark media viewing
      textSelectionParams: const PdfTextSelectionParams(enabled: false),
      loadingBannerBuilder: (_, _, _) => const Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
      errorBannerBuilder: (_, error, _, _) => errorBuilder(error),
      onViewerReady: (_, _) => _onReady(),
      onPageChanged: _onPageChanged,
      pagePaintCallbacks: [_paintMatches],
    ),
  );

  @override
  void dispose() {
    _disposed = true;
    search.dispose();
    position.dispose();
    unawaited(_document.dispose());
  }
}
