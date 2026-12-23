import 'document_text_search.dart';
import 'pdf_preview_document.dart';

/// What to look for in a PDF that was found with a full-text search.
///
/// Paperless-ngx has a query language: `tag:unpaid (tax OR "due date")`. The
/// pages contain the words, not the syntax. This is not a full parser: it only
/// has to find the words that can be expected in the text.
class PdfServerQuery {
  const PdfServerQuery._(this.text, this.patterns, {required this.isPhrase});

  /// The words of the query, for the search field.
  final String text;

  /// What to search for, in this order, until one of them matches.
  final List<RegExp> patterns;

  /// Whether the query is a single quoted phrase.
  final bool isPhrase;

  /// What to look for once [text] has been changed to [edited], or null to look
  /// for [edited] as a phrase.
  ///
  /// The same as for a server query with these words: a letter more or less
  /// must not turn a search for separate words into one for a phrase. A quoted
  /// phrase stays one.
  List<RegExp>? patternsFor(String edited) {
    if (edited.trim() == text) return patterns;
    return isPhrase ? null : parse(edited)?.patterns;
  }

  /// The searchable fields of Paperless-ngx 2.16 to 3. It takes any other word
  /// with a colon, such as `Re:tax`, as text.
  static const _fields = {
    'added',
    'asn',
    'barcodes',
    'checksum',
    'content',
    'correspondent',
    'correspondent_id',
    'created',
    'custom_field_count',
    'custom_fields',
    'custom_fields_id',
    'document_type',
    'has_correspondent',
    'has_custom_fields',
    'has_owner',
    'has_path',
    'has_tag',
    'has_type',
    'id',
    'is_shared',
    'modified',
    'notes',
    'num_notes',
    'original_filename',
    'owner',
    'owner_id',
    'page_count',
    'path',
    'path_id',
    'storage_path',
    'tag',
    'tag_id',
    'title',
    'type',
    'type_id',
    'viewer_id',
  };

  static const _operators = {'AND', 'OR', 'ANDMAYBE', 'REQUIRE'};
  static const _negations = {'NOT', 'ANDNOT'};

  static final _space = RegExp(r'\s+');
  static final _field = RegExp(r'(\w+)(?:\.\w+)*:(?=\S)');
  static final _fieldValue = RegExp(
    r'''(?:"[^"]*"|'[^']*'|[\[{][^\]}]*[\]}]|[^\s()])+''',
  );

  /// The dates that can have a space in them without quotes. The server also
  /// takes spaces around the colon here. It reads any other date only up to the
  /// first space, such as `created:december 2019`, or rejects it.
  static final _datePhrase = RegExp(
    r'''(?:added|created|modified)\s*:\s*(["']?)'''
    r'(?:today|yesterday|this\s+(?:month|year)|'
    r'previous\s+(?:week|month|quarter|year))'
    r'\1(?:\^[\d.]+)?(?![^\s()])',
    caseSensitive: false,
  );
  static final _range = RegExp(r'[\[{][^\]}]*[\]}]');
  static final _quoted = RegExp(
    r'''(?:"([^"]*)"|'([^']*)'(?=[\s()]|$))(?:~\d+)?(?:\^[\d.]+)?''',
  );
  static final _word = RegExp(r'[^\s()"]+');
  static final _boost = RegExp(r'\^\d+(?:\.\d+)?$');
  static final _punctuation = RegExp(r'''^[-+,;:.!'\[{]+|[,;:.!'\]}]+$''');
  static final _letterOrDigit = RegExp(r'[\p{L}\p{N}]', unicode: true);

  /// Letters and digits of scripts that put spaces between words.
  static const _spaced =
      r'\p{Script=Latin}\p{Script=Greek}\p{Script=Cyrillic}\p{N}';
  static final _startsSpaced = RegExp('^[$_spaced]', unicode: true);
  static final _endsSpaced = RegExp('[$_spaced]\$', unicode: true);

  /// Null when [query] has no words to look for, such as `tag:unpaid`.
  static PdfServerQuery? parse(String query) {
    final words = <String>[];
    final phrases = <String>[];
    final shown = <String>[];
    var hasSyntax = false;
    // Whether the current group can be in the text, and the same for the groups
    // around it.
    var wanted = true;
    final outer = <bool>[];
    var negated = false;

    var at = 0;
    Match? take(RegExp pattern) {
      final match = pattern.matchAsPrefix(query, at);
      if (match != null) at = match.end;
      return match;
    }

    while (at < query.length) {
      if (take(_space) != null) continue;
      if (query[at] == '(') {
        at++;
        hasSyntax = true;
        outer.add(wanted);
        wanted = wanted && !negated;
        negated = false;
      } else if (query[at] == ')') {
        at++;
        if (outer.isNotEmpty) wanted = outer.removeLast();
      } else if (take(_quoted) case final match?) {
        hasSyntax = true;
        final phrase = (match[1] ?? match[2]!).trim();
        if (wanted && !negated && _letterOrDigit.hasMatch(phrase)) {
          phrases.add(phrase);
          shown.add(phrase);
        }
        negated = false;
      } else if (take(_datePhrase) != null) {
        negated = false;
      } else if (_field.matchAsPrefix(query, at) case final match?
          when _fields.contains(match[1])) {
        at = match.end;
        // The words of the other fields need not be in the text.
        if (match[1] == 'content' && take(_range) == null) continue;
        if (query.startsWith('(', at)) {
          negated = true;
        } else {
          take(_fieldValue);
          negated = false;
        }
      } else if (take(_word) case final match?) {
        final word = match[0]!.replaceFirst(_boost, '');
        if (_operators.contains(word)) {
          hasSyntax = true;
        } else if (_negations.contains(word)) {
          hasSyntax = true;
          negated = true;
        } else {
          if (wanted && !negated) {
            words.add(word);
            shown.add(word);
          }
          negated = false;
        }
      } else {
        at++; // A quotation mark without a second one.
      }
    }

    final alternatives = {
      for (final phrase in phrases) pdfSearchPattern(phrase)!.pattern,
      for (final word in words)
        if (word.replaceAll(_punctuation, '') case final bare
            when _letterOrDigit.hasMatch(bare))
          _wordSource(bare),
    }.toList()..sort((a, b) => b.length.compareTo(a.length));
    if (alternatives.isEmpty) return null;
    return PdfServerQuery._(
      shown.join(' ').replaceAll(_space, ' '),
      [
        // Words typed one after the other may well be a phrase of the document.
        if (!hasSyntax) _regExp(phraseSource(words.map(_wildcards))),
        _regExp(alternatives.join('|')),
      ],
      isPhrase: words.isEmpty && phrases.length == 1,
    );
  }

  static RegExp _regExp(String source) =>
      RegExp(source, caseSensitive: false, unicode: true);

  /// The server matches whole words, so `art` must not mark a part of `part`.
  /// It may ignore endings, so a longer word that starts with [word] does
  /// count, unless [word] is so short that this would mark half the page.
  static String _wordSource(String word) {
    final start = _startsSpaced.hasMatch(word) ? '(?<![$_spaced])' : '';
    final end =
        SearchableText(word).folded.length < 3 && _endsSpaced.hasMatch(word)
        ? '(?![$_spaced])'
        : '';
    return '$start${_wildcards(word)}$end';
  }

  static final _wildcard = RegExp(r'\*+|\?');
  static final _wildcardOrSet = RegExp(r'\*+|\?|\[[^\]]+\]');

  /// [word] as the source of a regular expression, where `*` stands for any
  /// letters and `?` for one character. Next to one of these, so does a set
  /// such as `[12]`, whichever characters it lists.
  static String _wildcards(String word) => word.splitMapJoin(
    word.contains(_wildcard) ? _wildcardOrSet : _wildcard,
    onMatch: (match) => match[0]!.startsWith('*')
        ? '[\\p{L}\\p{N}$lineEndHyphen]*'
        : r'\S',
    onNonMatch: searchSource,
  );
}
