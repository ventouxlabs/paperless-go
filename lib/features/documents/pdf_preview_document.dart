import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'document_text_search.dart';

/// The page in view, counted from 1, and the number of pages.
typedef PdfPagePosition = ({int page, int count});

/// An open PDF in the document preview.
///
/// `pdf_viewer.dart` implements it, and F-Droid builds swap that file for
/// `pdf_viewer_stub.dart`. This file must not import either PDF package.
abstract interface class PdfPreviewDocument {
  /// Null until the viewer has laid out the pages.
  ValueListenable<PdfPagePosition?> get position;

  /// How many pages of the file could not be loaded, and so are neither shown
  /// nor searched.
  int get missingPageCount;

  /// Null when this build's viewer cannot search.
  PdfTextSearch? get search;

  /// [errorBuilder] shows an error found only after opening.
  Widget buildView({required Widget Function(Object error) errorBuilder});

  void dispose();
}

/// Opens the PDF at a path. Throws when it is damaged or needs a password.
typedef PdfPreviewOpener = Future<PdfPreviewDocument> Function(String path);

/// Finds [query] in the [SearchableText] of a page, or null for a blank query.
///
/// Ignores case. Any whitespace in [query] matches any run of whitespace, line
/// breaks included, because a phrase often wraps on the page.
RegExp? pdfSearchPattern(String query) {
  final words = query
      .split(RegExp(r'\s+'))
      .map(searchSource)
      .where((word) => word.isNotEmpty);
  if (words.isEmpty) return null;
  return RegExp(
    phraseSource(words),
    caseSensitive: false,
    unicode: true,
  );
}

/// One match, as offsets into the text of [page], which is counted from 1.
///
/// Compared by identity: the current match is one of the found objects.
class PdfTextMatch {
  const PdfTextMatch(this.page, this.start, this.end);

  final int page;
  final int start;
  final int end;
}

enum PdfSearchStatus { idle, searching, found, noMatches, noText, failed }

/// Searches the text of a PDF page by page and tracks the current match.
///
/// The viewer supplies [loadText] and [reveal], and highlights [matchesOn].
class PdfTextSearch extends ChangeNotifier {
  PdfTextSearch({
    required this.pageCount,
    required this.loadText,
    required this.reveal,
  });

  final int pageCount;

  /// Reads the text of a page, counted from 1.
  final Future<String> Function(int page) loadText;

  /// Scrolls a match into view.
  final void Function(PdfTextMatch match) reveal;

  final _texts = <int, SearchableText>{};
  final _matches = <PdfTextMatch>[];
  final _matchesByPage = <int, List<PdfTextMatch>>{};
  String _query = '';
  PdfSearchStatus _status = PdfSearchStatus.idle;
  int _index = 0;
  int _run = 0;

  /// The query of the last [search], trimmed.
  String get query => _query;

  PdfSearchStatus get status => _status;

  int get total => _matches.length;

  /// Position of [current] among all matches, counted from 1.
  int get currentNumber => _index + 1;

  PdfTextMatch? get current => _matches.isEmpty ? null : _matches[_index];

  List<PdfTextMatch> matchesOn(int page) => _matchesByPage[page] ?? const [];

  /// Finds every match and reveals the first. A blank query clears the search.
  ///
  /// Searches for [query] as a phrase. If [patterns] are given, uses the first
  /// of them that matches anything instead.
  Future<void> search(String query, {List<RegExp>? patterns}) async {
    final run = ++_run;
    _query = query.trim();
    _matches.clear();
    _matchesByPage.clear();
    _index = 0;
    final phrase = pdfSearchPattern(_query);
    _status = phrase == null ? PdfSearchStatus.idle : PdfSearchStatus.searching;
    notifyListeners();
    if (phrase == null) return;

    var hasText = false;
    for (final pattern in patterns ?? [phrase]) {
      for (var page = 1; page <= pageCount; page++) {
        final SearchableText text;
        try {
          text = _texts[page] ??= SearchableText(await loadText(page));
        } on Exception catch (e) {
          if (run != _run) return;
          debugPrint('PDF search failed on page $page: $e');
          // Not the matches so far: the count would look complete.
          _matches.clear();
          _matchesByPage.clear();
          _index = 0;
          _status = PdfSearchStatus.failed;
          notifyListeners();
          return;
        }
        // A newer search, or dispose, took over during the wait.
        if (run != _run) return;
        hasText = hasText || text.original.trim().isNotEmpty;
        final found = [
          for (final match in text.find(pattern))
            PdfTextMatch(page, match.start, match.end),
        ];
        if (found.isEmpty) continue;
        final isFirst = _matches.isEmpty;
        _matches.addAll(found);
        _matchesByPage[page] = found;
        _status = PdfSearchStatus.found;
        notifyListeners();
        if (isFirst) reveal(_matches.first);
      }
      if (_matches.isNotEmpty) return;
    }
    _status = hasText ? PdfSearchStatus.noMatches : PdfSearchStatus.noText;
    notifyListeners();
  }

  void clear() => search('');

  void next() => _step(1);

  void previous() => _step(-1);

  /// Moves on, wrapping around at both ends.
  void _step(int delta) {
    if (_matches.isEmpty) return;
    _index = (_index + delta) % _matches.length;
    notifyListeners();
    reveal(_matches[_index]);
  }

  @override
  void dispose() {
    _run++;
    super.dispose();
  }
}
