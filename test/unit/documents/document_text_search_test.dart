import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/features/documents/document_text_search.dart';

void main() {
  List<String> found(String query, String text) => [
    for (final (:start, :end) in SearchableText(text).find(
      RegExp(searchSource(query), caseSensitive: false, unicode: true),
    ))
      text.substring(start, end),
  ];

  test('ignores accents in the text and in the query', () {
    for (final (plain, accented) in [
      ('resume', 'résumé'),
      ('garcon a noel', 'GARÇON À NOËL'),
      ('zolc', 'żółć'),
      ('viet', 'Việt'),
      ('αθηνα', 'Αθήνα'),
      ('елка', 'Ёлка'),
      ('oresund', 'Øresund'),
    ]) {
      expect(found(plain, 'x $accented y'), [accented], reason: accented);
      expect(found(accented, 'x $plain y'), [plain], reason: accented);
      expect(found(accented, 'x $accented y'), [accented]);
    }
    expect(found('resume', 'rosumé'), isEmpty);
  });

  test('takes combining accents as part of the letter before them', () {
    const decomposed = 're\u0301sume\u0301';
    expect(found('resume', 'un $decomposed!'), [decomposed]);
    expect(found('résumé', 'un $decomposed!'), [decomposed]);
    expect(found(decomposed, 'un résumé!'), ['résumé']);
    expect(found('sume', decomposed), ['sume\u0301']);
    expect(found('re', decomposed), ['re\u0301']);
    // Two marks on one letter, and one that belongs to no letter.
    expect(found('viet', 'Vie\u0323\u0302t'), ['Vie\u0323\u0302t']);
    expect(found('a', '\u0301a'), ['a']);
  });

  test('keeps the marks of scripts where they are more than accents', () {
    expect(found('か', 'か\u3099'), ['か']);
    expect(found('か\u3099', 'か'), isEmpty);
    expect(found('कि', 'का'), isEmpty);
  });

  test('finds letters that are written as several', () {
    expect(found('strasse', 'Hauptstraße 1'), ['straße']);
    expect(found('straße', 'STRASSE'), ['STRASSE']);
    expect(found('office fin', 'oﬃce ﬁn'), ['oﬃce ﬁn']);
    expect(found('coeur', 'cœur'), ['cœur']);
    expect(found('œuvre', 'Oeuvre'), ['Oeuvre']);
    // The highlight covers the whole character when only a part matches.
    expect(found('se', 'straße'), ['ße']);
    expect(found('tras', 'straße'), ['traß']);
    expect(found('s', 'ß s'), ['ß', 's']);
  });

  test('positions hold after characters that change the length', () {
    const text = 'ßﬃe\u0301\u0301 😀 a-\nb \u00ADœ é tax';
    final start = text.indexOf('tax');
    expect(SearchableText(text).find(RegExp('tax')), [
      (start: start, end: start + 3),
    ]);
    expect(found('😀 a', text), ['😀 a']);
    expect(found('e tax', text), ['é tax']);
  });

  test('finds words hyphenated at a line end with and without the hyphen', () {
    for (final (start, end) in [
      ('infor-\n', 'mation'),
      ('infor-\r\n', 'mation'),
      ('infor- \n  ', 'mation'),
      ('infor\u00AD\n', 'mation'),
      ('infor\u2010\n', 'mation'),
      ('infor\u0002', 'mation'), // As PDFium has it.
    ]) {
      final word = '$start$end';
      expect(found('information', 'an $word.'), [word]);
      expect(found('infor-mation', 'an $word.'), [word]);
      expect(found('mation', 'an $word.'), ['mation']);
      expect(found('infor', 'an $word.'), ['infor']);
      expect(found('inf0rmation', 'an $word.'), isEmpty);
    }
    expect(found('résumé', 're\u0301-\nsumé'), ['re\u0301-\nsumé']);
    expect(found('selfemployed', 'self-\nemployed'), ['self-\nemployed']);
    expect(found('self-employed', 'self-\nemployed'), ['self-\nemployed']);
    expect(found('self-employed information', 'self-\nemployed information'), [
      'self-\nemployed information',
    ]);
  });

  test('does not join words that belong apart', () {
    expect(found('selfemployed', 'self-employed'), isEmpty);
    expect(found('information', 'infor mation infor\nmation'), isEmpty);
    expect(found('information', 'infor -\nmation'), isEmpty);
    expect(found('information', 'infor-\n\nmation'), isEmpty);
    expect(found('20242025', '2024-\n2025'), isEmpty);
    expect(found('covid19', 'covid-\n19 covid\u000219'), isEmpty);
    expect(found('ab', 'a\u2010b a\u2011b'), isEmpty);
  });

  test('a line can break after the hyphen of a number', () {
    expect(found('2024-2025', '2024-\n2025'), ['2024-\n2025']);
    expect(found('covid-19', 'covid-\n19 covid\u000219'), [
      'covid-\n19',
      'covid\u000219',
    ]);
    // But a hyphen at the end of the query does not take the line with it.
    expect(found('2024-', '2024-\n2025'), ['2024-']);
  });

  test('ignores soft hyphens, and reads other hyphens as one', () {
    expect(found('information', 'infor\u00ADmation'), ['infor\u00ADmation']);
    expect(found('infor\u00ADmation', 'information'), ['information']);
    expect(found('a-b', 'a\u2010b a\u2011b a-b'), hasLength(3));
  });

  test('joins the words of a phrase', () {
    List<String> phrase(List<String> words, String text) => [
      for (final (:start, :end) in SearchableText(text).find(
        RegExp(phraseSource(words.map(searchSource)), unicode: true),
      ))
        text.substring(start, end),
    ];
    expect(phrase(['pre-', 'and'], 'pre- and pre-and pre\u0002and'), [
      'pre- and',
      'pre\u0002and',
    ]);
    expect(phrase(['a', 'b'], 'a\n b ab a\u0002b'), ['a\n b']);
  });

  test('a text without anything special is not copied', () {
    const text = 'Invoice 2027-03, total 12 €';
    expect(SearchableText(text).folded, same(text));
  });
}
