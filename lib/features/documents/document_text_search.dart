// What the search in the PDF preview and in the document content have in
// common. F-Droid builds use it as well, so it must not import a PDF package.

/// Stands for a hyphen at the end of a line and the line break after it.
///
/// PDFium puts it in the text of a page by itself, and [SearchableText] does so
/// for any other text.
const lineEndHyphen = '\u0002';

/// A text prepared for a search that ignores accents and line-end hyphens,
/// which still knows where each of its characters came from.
///
/// To be searched with patterns made of [searchSource].
class SearchableText {
  const SearchableText._(this.original, this.folded, this._at, this._from);

  factory SearchableText(String text) {
    final folded = StringBuffer();
    final at = <int>[0];
    final from = <int>[0];
    // Everything before this has been written.
    var done = 0;

    void replace(int start, int end, String replacement) {
      folded.write(text.substring(done, start));
      for (var i = 1; i < replacement.length; i++) {
        at.add(folded.length + i);
        from.add(start);
      }
      folded.write(replacement);
      if (end - start != replacement.length) {
        at.add(folded.length);
        from.add(end);
      }
      done = end;
    }

    for (var i = 0; i < text.length; i++) {
      final unit = text.codeUnitAt(i);
      switch (unit) {
        case 0x02 || 0x2D || 0xAD || 0x2010:
          // PDFium has already taken out the line break.
          final end = unit == 0x02
              ? i + 1
              : _lineBreak.matchAsPrefix(text, i + 1)?.end;
          if (end != null &&
              _letter.matchAsPrefix(text, end) != null &&
              _endsInLetter(text, i)) {
            replace(i, end, lineEndHyphen);
            i = end - 1;
          } else if (unit != 0x2D) {
            // A soft hyphen is invisible within a line.
            replace(i, i + 1, unit == 0xAD ? '' : '-');
          }
        case < 0xC0:
          break;
        case _ when _isMark(unit):
          replace(i, i + 1, '');
        case _:
          if (_folds[unit] case final letters?) replace(i, i + 1, letters);
      }
    }
    if (done == 0) return SearchableText._(text, text, at, from);
    folded.write(text.substring(done));
    return SearchableText._(text, folded.toString(), at, from);
  }

  final String original;

  /// [original] without accents. One character can become none or several.
  final String folded;

  /// From the offset `_at[i]` in [folded], the characters come one by one from
  /// the offset `_from[i]` in [original], up to the next entry.
  final List<int> _at;
  final List<int> _from;

  /// The places in [original] where [pattern] matches [folded].
  List<({int start, int end})> find(RegExp pattern) {
    final found = <({int start, int end})>[];
    var entry = 0;
    int originalOffset(int offset) {
      while (entry + 1 < _at.length && _at[entry + 1] <= offset) {
        entry++;
      }
      return _from[entry] + offset - _at[entry];
    }

    for (final match in pattern.allMatches(folded)) {
      if (match.start == match.end) continue;
      final start = originalOffset(match.start);
      var end = originalOffset(match.end - 1) + 1;
      while (end < original.length && _isMark(original.codeUnitAt(end))) {
        end++;
      }
      // Both halves of a letter such as ß can match, but it is one place.
      if (found.isNotEmpty && start < found.last.end) continue;
      found.add((start: start, end: end));
    }
    return found;
  }
}

/// The source of a regular expression that finds [query] in a [SearchableText].
/// Must be used without regard to case, and with `unicode`.
///
/// Whitespace is taken literally. A word that is hyphenated at the end of a
/// line is found with and without the hyphen, as nothing tells whether the
/// hyphen belongs to it. Within a line, a hyphen is always part of the word.
String searchSource(String query) {
  final characters = [
    for (final rune in SearchableText(query).folded.runes)
      String.fromCharCode(rune),
  ];
  final source = StringBuffer();
  for (final (i, character) in characters.indexed) {
    final next = i + 1 < characters.length ? characters[i + 1] : ' ';
    if (character == '-' || character == lineEndHyphen) {
      final inside =
          i > 0 && characters[i - 1].trim().isNotEmpty && next.trim().isNotEmpty;
      // Next to a digit, the line break is still there.
      source.write(
        inside
            ? '(?:-(?:$_lineBreakSource)?|$lineEndHyphen)'
            : '[-$lineEndHyphen]',
      );
    } else {
      source.write(RegExp.escape(character));
      if (_letter.hasMatch(character) && _letter.hasMatch(next)) {
        source.write('$lineEndHyphen?');
      }
    }
  }
  return source.toString();
}

/// The source of a regular expression that finds words, each given as a source
/// of its own, with any whitespace in between, line breaks included.
String phraseSource(Iterable<String> words) =>
    // In `pre- and postwar`, the hyphen can be at the end of a line.
    words.join('(?:\\s+|(?<=$lineEndHyphen))');

const _lineBreakSource = r'[ \t]*\r?\n[ \t]*';
final _lineBreak = RegExp(_lineBreakSource);
final _letter = RegExp(r'\p{L}', unicode: true);

/// Whether [unit] is a combining accent of the Latin, Greek or Cyrillic script.
/// The marks of other scripts are more than accents.
bool _isMark(int unit) => unit >= 0x300 && unit <= 0x36F;

/// Whether the last character before [end] is a letter.
bool _endsInLetter(String text, int end) {
  var last = end - 1;
  while (last >= 0 && _isMark(text.codeUnitAt(last))) {
    last--;
  }
  return last >= 0 && _letter.matchAsPrefix(text, last) != null;
}

final _folds = {
  for (final MapEntry(key: letters, value: accented) in _accented.entries)
    for (final unit in accented.codeUnits) unit: letters,
};

/// The characters to be read as the letters before them. From the Unicode
/// decompositions of the Latin, Greek and Cyrillic letters, and the letters
/// that have none but are spelt with others, as Paperless-ngx 3 reads them.
///
/// In lower case only, because the search ignores case.
const _accented = {
  '-': '‐‑',
  'a':
      'ÀÁÂÃÄÅàáâãäåĀāĂăĄąǍǎǞǟǠǡǺǻȀȁȂȃȦȧȺḀḁẚẠạẢảẤấẦầẨẩẪẫẬậẮắẰằẲẳẴẵẶặ'
      'Åⱥ',
  'b': 'ƀḂḃḄḅḆḇ',
  'c': 'ÇçĆćĈĉĊċČčȻȼḈḉ',
  'd': 'ÐðĎďĐđḊḋḌḍḎḏḐḑḒḓ',
  'e': 'ÈÉÊËèéêëĒēĔĕĖėĘęĚěȄȅȆȇȨȩɆɇḔḕḖḗḘḙḚḛḜḝẸẹẺẻẼẽẾếỀềỂểỄễỆệ',
  'f': 'Ḟḟ',
  'g': 'ĜĝĞğĠġĢģǤǥǦǧǴǵḠḡ',
  'h': 'ĤĥĦħȞȟḢḣḤḥḦḧḨḩḪḫẖ',
  'i': 'ÌÍÎÏìíîïĨĩĪīĬĭĮįİıƗǏǐȈȉȊȋɨḬḭḮḯỈỉỊị',
  'j': 'Ĵĵǰ',
  'k': 'ĶķǨǩḰḱḲḳḴḵ',
  'l': 'ĹĺĻļĽľŁłḶḷḸḹḺḻḼḽ',
  'm': 'ḾḿṀṁṂṃ',
  'n': 'ÑñŃńŅņŇňǸǹṄṅṆṇṈṉṊṋ',
  'o':
      'ÒÓÔÕÖØòóôõöøŌōŎŏŐőƠơǑǒǪǫǬǭǾǿȌȍȎȏȪȫȬȭȮȯȰȱṌṍṎṏṐṑṒṓỌọỎỏỐốỒồỔổỖỗ'
      'ỘộỚớỜờỞởỠỡỢợ',
  'p': 'ṔṕṖṗ',
  'r': 'ŔŕŖŗŘřȐȑȒȓɌɍṘṙṚṛṜṝṞṟ',
  's': 'ŚśŜŝŞşŠšſȘșṠṡṢṣṤṥṦṧṨṩẛ',
  't': 'ŢţŤťŦŧȚțṪṫṬṭṮṯṰṱẗ',
  'u':
      'ÙÚÛÜùúûüŨũŪūŬŭŮůŰűŲųƯưǓǔǕǖǗǘǙǚǛǜȔȕȖȗɄʉṲṳṴṵṶṷṸṹṺṻỤụỦủỨứỪừỬửỮữ'
      'Ựự',
  'v': 'ṼṽṾṿ',
  'w': 'ŴŵẀẁẂẃẄẅẆẇẈẉẘ',
  'x': 'ẊẋẌẍ',
  'y': 'ÝýÿŶŷŸȲȳɎɏẎẏẙỲỳỴỵỶỷỸỹ',
  'z': 'ŹźŻżŽžƵƶẐẑẒẓẔẕ',
  'ʒ': 'Ǯǯ',
  'α': 'ΆάἀἁἂἃἄἅἆἇἈἉἊἋἌἍἎἏὰάᾀᾁᾂᾃᾄᾅᾆᾇᾈᾉᾊᾋᾌᾍᾎᾏᾰᾱᾲᾳᾴᾶᾷᾸᾹᾺΆᾼ',
  'ε': 'ΈέἐἑἒἓἔἕἘἙἚἛἜἝὲέῈΈ',
  'η': 'ΉήἠἡἢἣἤἥἦἧἨἩἪἫἬἭἮἯὴήᾐᾑᾒᾓᾔᾕᾖᾗᾘᾙᾚᾛᾜᾝᾞᾟῂῃῄῆῇῊΉῌ',
  'ι': 'ΊΐΪίϊἰἱἲἳἴἵἶἷἸἹἺἻἼἽἾἿὶίιῐῑῒΐῖῗῘῙῚΊ',
  'ο': 'ΌόὀὁὂὃὄὅὈὉὊὋὌὍὸόῸΌ',
  'ρ': 'ῤῥῬ',
  'υ': 'ΎΫΰϋύὐὑὒὓὔὕὖὗὙὛὝὟὺύῠῡῢΰῦῧῨῩῪΎ',
  'ω': 'ΏώὠὡὢὣὤὥὦὧὨὩὪὫὬὭὮὯὼώᾠᾡᾢᾣᾤᾥᾦᾧᾨᾩᾪᾫᾬᾭᾮᾯῲῳῴῶῷῺΏῼ',
  'ϒ': 'ϓϔ',
  'а': 'ӐӑӒӓ',
  'г': 'Ѓѓ',
  'е': 'ЀЁѐёӖӗ',
  'ж': 'ӁӂӜӝ',
  'з': 'Ӟӟ',
  'и': 'ЍЙйѝӢӣӤӥ',
  'к': 'Ќќ',
  'о': 'Ӧӧ',
  'у': 'ЎўӮӯӰӱӲӳ',
  'ч': 'Ӵӵ',
  'ы': 'Ӹӹ',
  'э': 'Ӭӭ',
  'і': 'Її',
  'ѵ': 'Ѷѷ',
  'ә': 'Ӛӛ',
  'ө': 'Ӫӫ',
  "'n": 'ŉ',
  'ae': 'ÆæǢǣǼǽ',
  'dz': 'ǄǅǆǱǲǳ',
  'ff': 'ﬀ',
  'ffi': 'ﬃ',
  'ffl': 'ﬄ',
  'fi': 'ﬁ',
  'fl': 'ﬂ',
  'ij': 'Ĳĳ',
  'lj': 'Ǉǈǉ',
  'nj': 'Ǌǋǌ',
  'oe': 'Œœ',
  'ss': 'ßẞ',
  'st': 'ﬅﬆ',
  'th': 'Þþ',
};
