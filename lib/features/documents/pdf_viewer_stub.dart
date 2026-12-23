import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import 'pdf_preview_document.dart';

// Replaces pdf_viewer.dart in F-Droid builds. Shows pages with Android's own
// PDF renderer, which cannot read their text, so there is no search.

Future<PdfPreviewDocument> openPdfPreview(String path) async =>
    _PdfxPreview(await PdfDocument.openFile(path));

class _PdfxPreview implements PdfPreviewDocument {
  _PdfxPreview(this._document)
    : _controller = PdfControllerPinch(document: Future.value(_document)) {
    _controller.pageListenable.addListener(_onPageChanged);
  }

  final PdfDocument _document;
  final PdfControllerPinch _controller;

  @override
  final ValueNotifier<PdfPagePosition?> position = ValueNotifier(null);

  // Not counted: pdfx loads each page only when it is shown.
  @override
  int get missingPageCount => 0;

  @override
  PdfTextSearch? get search => null;

  void _onPageChanged() => position.value = (
    page: _controller.pageListenable.value,
    count: _document.pagesCount,
  );

  @override
  Widget buildView({required Widget Function(Object error) errorBuilder}) =>
      PdfViewPinch(
    controller: _controller,
    padding: 8,
    scrollDirection: Axis.vertical,
    onDocumentLoaded: (_) => _onPageChanged(),
    builders: PdfViewPinchBuilders<DefaultBuilderOptions>(
      options: const DefaultBuilderOptions(),
      documentLoaderBuilder: (_) => _loader,
      pageLoaderBuilder: (_) => _loader,
      errorBuilder: (_, error) => errorBuilder(error),
    ),
  );

  static const _loader = Center(
    child: CircularProgressIndicator(
      color: Colors.white,
    ), // On forced-dark background
  );

  @override
  void dispose() {
    _controller.pageListenable.removeListener(_onPageChanged);
    _controller.dispose();
    position.dispose();
  }
}
