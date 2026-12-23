import 'dart:async';
import 'dart:convert';
import 'dart:ffi';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
// Only for _openLoadablePages: pdfrx has no public way to open such a file. The
// exact pdfrx version is pinned in pubspec.yaml.
// ignore: implementation_imports, depend_on_referenced_packages
import 'package:pdfrx_engine/src/native/pdfium.dart';
// ignore: implementation_imports, depend_on_referenced_packages
import 'package:pdfrx_engine/src/native/worker.dart';

import 'document_text_search.dart';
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
  final PdfDocument document;
  try {
    // Progressive loading leaves later pages without text until they are shown,
    // so a search would skip them without saying so.
    document = await PdfDocument.openFile(path, useProgressiveLoading: false);
  } on RangeError {
    // How pdfrx reports a page that PDFium cannot load: it looks up the page's
    // rotation, which is -1 then, in a list.
    return _openLoadablePages(path);
  }
  // PDFium opens some damaged files as a document without pages.
  if (document.pages.isEmpty) {
    await document.dispose();
    throw const FormatException('The PDF has no pages');
  }
  return _PdfrxPreview(path, document);
}

/// Opens a copy of the PDF at [path] with only the pages that can be loaded.
Future<PdfPreviewDocument> _openLoadablePages(String path) async {
  final copy = await PdfDocument.createNew(sourceName: 'loadable%$path');
  try {
    final target = await copy.useNativeDocumentHandle((handle) => handle);
    final (:count, :loadable) = await BackgroundWorker.computeWithArena(
      _copyLoadablePages,
      (path: path, target: target),
    );
    if (loadable.isEmpty) {
      throw const FormatException('No page of the PDF can be loaded');
    }
    await copy.reloadPages();
    return _PdfrxPreview(
      path,
      copy,
      pageNumbers: [for (final index in loadable) index + 1],
      pageCount: count,
    );
  } catch (_) {
    await copy.dispose();
    rethrow;
  }
}

/// Copies the pages that exist into the document at the address `target`, and
/// returns their indices, or none on failure. Runs in pdfrx's worker, where all
/// PDFium calls belong. Must not throw: the worker would never answer.
({int count, List<int> loadable}) _copyLoadablePages(
  Allocator arena,
  ({String path, int target}) file,
) {
  final name = utf8.encode(file.path);
  final nativeName = arena<Uint8>(name.length + 1);
  nativeName.asTypedList(name.length + 1)
    ..setAll(0, name)
    ..last = 0;
  final source = pdfium.FPDF_LoadDocument(nativeName.cast(), nullptr);
  if (source == nullptr) return (count: 0, loadable: const []);
  try {
    final count = pdfium.FPDF_GetPageCount(source);
    final width = arena<Double>();
    final height = arena<Double>();
    final loadable = [
      for (var i = 0; i < count; i++)
        // Fails for the pages that cannot be loaded, without reading the rest.
        if (pdfium.FPDF_GetPageSizeByIndex(source, i, width, height) != 0) i,
    ];
    if (loadable.isEmpty) return (count: count, loadable: loadable);
    final indices = arena<Int>(loadable.length);
    for (final (i, index) in loadable.indexed) {
      indices[i] = index;
    }
    final copied = pdfium.FPDF_ImportPagesByIndex(
      Pointer.fromAddress(file.target),
      source,
      indices,
      loadable.length,
      0,
    );
    return (count: count, loadable: copied == 0 ? const [] : loadable);
  } finally {
    pdfium.FPDF_CloseDocument(source);
  }
}

/// Where the characters from [start] to [end] are on the page: one rectangle
/// per line, as a single box around a wrapped phrase would cover other words.
@visibleForTesting
List<PdfRect> pdfLineRects(PdfPageText text, int start, int end) => [
  // PDFium leaves out the line break after a hyphen that it has replaced.
  for (final line in RegExp(
    '[^\r\n$lineEndHyphen]+$lineEndHyphen?|$lineEndHyphen',
  ).allMatches(text.fullText.substring(start, end)))
    text.charRects.boundingRect(
      start: start + line.start,
      end: start + line.end,
    ),
];

class _PdfrxPreview implements PdfPreviewDocument {
  _PdfrxPreview(
    String path,
    this._document, {
    this.pageNumbers,
    int? pageCount,
  }) : _pageCount = pageCount ?? _document.pages.length,
       // A key of its own: the next preview of this path is another download.
       _ref = PdfDocumentRefDirect(
        _document,
        autoDispose: false,
        key: PdfDocumentRefKey(path, [_document]),
      ) {
    search.addListener(_repaint);
  }

  final PdfDocument _document;

  /// The number in the file of each page of [_document], or null when they are
  /// the same because every page could be loaded.
  final List<int>? pageNumbers;

  /// The number of pages in the file.
  final int _pageCount;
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
  int get missingPageCount => _pageCount - _document.pages.length;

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
    final number = page ?? 1;
    position.value = (
      page: pageNumbers?[number - 1] ?? number,
      count: _pageCount,
    );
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
