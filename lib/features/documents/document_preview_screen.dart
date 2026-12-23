import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/api/api_providers.dart';
import '../../l10n/l10n.dart';
import '../../core/api/api_error_mapper.dart';
import '../../core/api/download_file_type.dart';
import '../../core/design_tokens.dart';
import '../../core/services/export_temp_files.dart';
import 'pdf_preview_document.dart';
import 'pdf_server_query.dart';
import 'pdf_viewer.dart';

/// Opens the PDF viewer of this build. Tests replace it, because the real one
/// needs native code.
final pdfPreviewOpenerProvider = Provider<PdfPreviewOpener>(
  (ref) => openPdfPreview,
);

/// What the download turned out to be.
sealed class _Preview {
  const _Preview();
}

final class _PdfPreview extends _Preview {
  final PdfPreviewDocument document;
  const _PdfPreview(this.document);
}

/// An original Paperless never archived (text, an image, …): the PDF viewer
/// can't show it, so offer to hand it to another app instead (#43).
final class _OtherFile extends _Preview {
  final String path;
  const _OtherFile(this.path);
}

class DocumentPreviewScreen extends ConsumerStatefulWidget {
  final int documentId;

  /// Searched for as soon as the PDF is open, where the viewer can search.
  final String? initialQuery;

  const DocumentPreviewScreen({
    super.key,
    required this.documentId,
    this.initialQuery,
  });

  @override
  ConsumerState<DocumentPreviewScreen> createState() =>
      _DocumentPreviewScreenState();
}

class _DocumentPreviewScreenState extends ConsumerState<DocumentPreviewScreen> {
  late final Future<_Preview> _preview;
  PdfPreviewDocument? _document;
  bool _disposed = false;

  /// Holds the downloaded file, once it is shown.
  Directory? _directory;

  /// Share calls that may still have to read the file.
  int _shares = 0;
  bool _searchOpen = false;
  final _query = TextEditingController();
  final _queryFocus = FocusNode();
  Timer? _pendingSearch;

  /// The query the search was opened with, until the field is emptied. Without
  /// it, the field looks for what is typed as a phrase.
  PdfServerQuery? _openedWith;

  @override
  void initState() {
    super.initState();
    _preview = _load();
  }

  Future<_Preview> _load() async {
    final directory = await createExportDirectory();
    try {
      final preview = await _open(directory);
      _directory = directory;
      return preview;
    } finally {
      if (_directory == null) deleteExportDirectory(directory);
    }
  }

  Future<_Preview> _open(Directory directory) async {
    final api = ref.read(paperlessApiProvider);
    final openPdf = ref.read(pdfPreviewOpenerProvider);
    final file = await api.downloadDocumentTyped(
      widget.documentId,
      (extension) => '${directory.path}/preview_${widget.documentId}.$extension',
    );
    if (_disposed) throw Exception('Widget disposed during download');
    if (!isPdfFile(file.path)) return _OtherFile(file.path);
    final document = await openPdf(file.path);
    if (_disposed) {
      document.dispose();
      throw Exception('Widget disposed while opening the PDF');
    }
    _document = document;
    final search = document.search;
    final query = PdfServerQuery.parse(widget.initialQuery ?? '');
    if (search != null && query != null) {
      _openedWith = query;
      _query.text = query.text;
      _searchOpen = true;
      unawaited(search.search(query.text, patterns: query.patterns));
    }
    return _PdfPreview(document);
  }

  @override
  void dispose() {
    _disposed = true;
    _pendingSearch?.cancel();
    _query.dispose();
    _queryFocus.dispose();
    _document?.dispose();
    // The viewer may still be closing the file, but it has it open: deleting
    // only takes the name away.
    if (_shares == 0) _deleteFile();
    super.dispose();
  }

  void _deleteFile() {
    if (_directory case final directory?) deleteExportDirectory(directory);
  }

  Future<void> _share(String path) async {
    _shares++;
    try {
      await Share.shareXFiles([
        XFile(path, mimeType: mimeTypeForFileName(path)),
      ]);
    } finally {
      _shares--;
      if (_disposed && _shares == 0) _deleteFile();
    }
  }

  void _search() {
    _pendingSearch?.cancel();
    final text = _query.text;
    if (text.trim().isEmpty) _openedWith = null;
    unawaited(
      _document?.search?.search(
        text,
        patterns: _openedWith?.patternsFor(text),
      ),
    );
  }

  void _onQueryChanged(String query) {
    _pendingSearch?.cancel();
    if (query.trim().isEmpty) {
      _search();
    } else {
      _pendingSearch = Timer(const Duration(milliseconds: 300), _search);
    }
  }

  /// Moves [delta] matches on, or searches first if the text has changed.
  void _step(int delta) {
    final search = _document?.search;
    if (search == null) return;
    if (_query.text.trim() != search.query) {
      _search();
    } else if (delta > 0) {
      search.next();
    } else {
      search.previous();
    }
  }

  void _toggleSearch() {
    _pendingSearch?.cancel();
    setState(() => _searchOpen = !_searchOpen);
    if (_searchOpen) {
      _queryFocus.requestFocus();
    } else {
      _query.clear();
      _openedWith = null;
      _document?.search?.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_Preview>(
      future: _preview,
      builder: (context, snapshot) {
        final preview = snapshot.data;
        final search = switch (preview) {
          _PdfPreview(:final document) => document.search,
          _ => null,
        };
        return Scaffold(
          appBar: AppBar(
            title: switch (preview) {
              _PdfPreview(:final document) => ValueListenableBuilder(
                valueListenable: document.position,
                builder: (context, position, _) => Text(
                  position != null
                      ? context.l10n.previewPages(position.page, position.count)
                      : context.l10n.previewLoading,
                ),
              ),
              _OtherFile() => Text(context.l10n.previewTitle),
              null => Text(context.l10n.previewLoading),
            },
            backgroundColor:
                Colors.black, // Intentional: dark background for media viewing
            foregroundColor: Colors.white, // On forced-dark background
            // The theme's title style carries the ink colour and beats foregroundColor.
            titleTextStyle: Theme.of(
              context,
            ).appBarTheme.titleTextStyle?.copyWith(color: Colors.white),
            actions: [
              if (search != null)
                IconButton(
                  icon: Icon(_searchOpen ? Icons.close : Icons.search),
                  tooltip: _searchOpen
                      ? context.l10n.previewSearchClose
                      : context.l10n.previewSearch,
                  onPressed: _toggleSearch,
                ),
            ],
            bottom: search != null && _searchOpen
                ? _SearchBar(
                    height: _SearchBar.heightOf(context),
                    search: search,
                    controller: _query,
                    focusNode: _queryFocus,
                    onChanged: _onQueryChanged,
                    onStep: _step,
                  )
                : null,
          ),
          backgroundColor:
              Colors.black, // Intentional: dark background for media viewing
          body: SafeArea(
            top: false,
            child: switch (preview) {
              _PdfPreview(:final document) => Column(
                children: [
                  if (document.missingPageCount > 0)
                    _MissingPages(count: document.missingPageCount),
                  Expanded(child: document.buildView(errorBuilder: _loadError)),
                ],
              ),
              _OtherFile(:final path) => _NoPreview(
                path: path,
                onShare: () => _share(path),
              ),
              null =>
                snapshot.hasError
                    ? _loadError(snapshot.error)
                    : const Center(
                        child: CircularProgressIndicator(
                          color: Colors.white,
                        ), // On forced-dark background
                      ),
            },
          ),
        );
      },
    );
  }

  Widget _loadError(Object? error) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.error_outline,
          size: 48,
          color: Colors.white.withValues(alpha: 0.54),
        ), // On forced-dark background
        const SizedBox(height: 16),
        Text(
          context.l10n.detailLoadError,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.70)),
        ), // On forced-dark background
        const SizedBox(height: 8),
        Text(
          friendlyApiMessage(error),
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.38),
            fontSize: 12,
          ),
        ), // On forced-dark background
      ],
    ),
  );
}

/// The search field, the match count, and the previous and next buttons.
class _SearchBar extends StatelessWidget implements PreferredSizeWidget {
  const _SearchBar({
    required this.height,
    required this.search,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onStep,
  });

  static const _fieldStyle = TextStyle(
    color: Colors.white, // On forced-dark background
    fontSize: 16,
    height: 1.25,
  );
  static final _statusStyle = TextStyle(
    color: Colors.white.withValues(alpha: 0.70), // On forced-dark background
    fontSize: 12,
    height: 1.25,
  );

  /// An app bar needs the height up front, so it follows the text size here.
  static double heightOf(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final field = scaler.scale(16) * 1.25 + Spacing.md * 2;
    final status = scaler.scale(12) * 1.25;
    // Rounding up of each line, then the gap and the padding below.
    return field + status + 4 + Spacing.xs + Spacing.sm;
  }

  final double height;
  final PdfTextSearch search;
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<int> onStep;

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(
        left: Spacing.lg,
        right: Spacing.xs,
        bottom: Spacing.sm,
      ),
      child: ListenableBuilder(
        listenable: search,
        builder: (context, field) {
          final (status, spoken) = switch (search.status) {
            PdfSearchStatus.idle => ('', ''),
            PdfSearchStatus.searching => (
              l10n.previewSearching,
              l10n.previewSearching,
            ),
            PdfSearchStatus.found => (
              l10n.previewMatchCount(search.currentNumber, search.total),
              l10n.previewMatchCountLabel(search.currentNumber, search.total),
            ),
            PdfSearchStatus.noMatches => (
              l10n.previewNoMatches,
              l10n.previewNoMatches,
            ),
            PdfSearchStatus.noText => (l10n.previewNoText, l10n.previewNoText),
            PdfSearchStatus.failed => (
              l10n.previewSearchFailed,
              l10n.previewSearchFailed,
            ),
          };
          final canStep = search.total > 0;
          return Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    field!,
                    const SizedBox(height: Spacing.xs),
                    Semantics(
                      liveRegion: true,
                      label: spoken,
                      excludeSemantics: true,
                      child: Text(
                        status,
                        style: _statusStyle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_up),
                color: Colors.white, // On forced-dark background
                disabledColor: Colors.white.withValues(alpha: 0.38),
                tooltip: l10n.previewPreviousMatch,
                onPressed: canStep ? () => onStep(-1) : null,
              ),
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_down),
                color: Colors.white, // On forced-dark background
                disabledColor: Colors.white.withValues(alpha: 0.38),
                tooltip: l10n.previewNextMatch,
                onPressed: canStep ? () => onStep(1) : null,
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
          style: _fieldStyle,
          cursorColor: Colors.white, // On forced-dark background
          decoration: InputDecoration(
            isDense: true,
            filled: false,
            contentPadding: const EdgeInsets.symmetric(vertical: Spacing.md),
            hintText: l10n.previewSearch,
            hintStyle: _fieldStyle.copyWith(
              color: Colors.white.withValues(alpha: 0.54),
            ),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.38),
              ),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

/// Says that the preview, and so the search, leaves out some pages.
class _MissingPages extends StatelessWidget {
  const _MissingPages({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: Spacing.lg,
      vertical: Spacing.sm,
    ),
    child: Row(
      children: [
        Icon(
          Icons.warning_amber,
          size: 20,
          color: Colors.white.withValues(alpha: 0.70),
        ), // On forced-dark background
        const SizedBox(width: Spacing.sm),
        Expanded(
          child: Text(
            context.l10n.previewMissingPages(count),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.70),
              fontSize: 12,
            ),
          ),
        ), // On forced-dark background
      ],
    ),
  );
}

class _NoPreview extends StatelessWidget {
  const _NoPreview({required this.path, required this.onShare});

  final String path;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final extension = fileExtensionOf(path);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.insert_drive_file_outlined,
              size: 48,
              color: Colors.white.withValues(alpha: 0.54),
            ), // On forced-dark background
            const SizedBox(height: 16),
            Text(
              extension.isEmpty
                  ? context.l10n.previewUnavailable
                  : context.l10n.previewFileType(extension),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.70),
              ), // On forced-dark background
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.previewOtherApp,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.38),
                fontSize: 12,
              ), // On forced-dark background
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onShare,
              icon: const Icon(Icons.share_outlined),
              label: Text(context.l10n.commonShare),
            ),
          ],
        ),
      ),
    );
  }
}
