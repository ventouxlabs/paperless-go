import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/features/documents/pdf_server_query.dart';

void main() {
  /// What the first matching pattern finds, the way the preview uses them.
  List<String> found(String query, String text) {
    for (final pattern in PdfServerQuery.parse(query)!.patterns) {
      final matches = pattern.allMatches(text).toList();
      if (matches.isNotEmpty) return [for (final match in matches) match[0]!];
    }
    return const [];
  }

  String? shown(String query) => PdfServerQuery.parse(query)?.text;

  test('prefers the phrase, and falls back to its words', () {
    expect(found('tax rate', 'tax, the Tax\nrate'), ['Tax\nrate']);
    expect(found('tax rate', 'rate of the Tax'), ['rate', 'Tax']);
    expect(found('tax & rate', 'Tax & rate'), ['Tax & rate']);
    expect(found('tax & rate', 'rate & tax'), ['rate', 'tax']);
    expect(shown('tax & rate'), 'tax & rate');
  });

  test('a single word is found inside others, as when typed', () {
    expect(found('voice', 'invoice'), ['voice']);
  });

  test('separate words match from the start of a word', () {
    expect(found('art of', 'party of arts, office, artist'), [
      'of',
      'art',
      'art',
    ]);
    expect(found('été 24', 'répété, 2024, 24 étés'), ['24', 'été']);
    expect(found('請求書 東京', '東京都の請求書'), ['東京', '請求書']);
  });

  test('ignores punctuation around separate words', () {
    expect(found('invoice, -tax.', 'tax invoice'), ['tax', 'invoice']);
    expect(found('A-1312/B x', 'no A-1312/B'), ['A-1312/B']);
  });

  test('keeps quoted phrases together', () {
    expect(shown('"tax  rate"'), 'tax rate');
    expect(found('"tax rate"', 'tax, tax rate'), ['tax rate']);
    expect(found('"tax rate"', 'rate, tax'), isEmpty);
    expect(found('"tax rate"~2 2027', '2027 rate, tax rate'), [
      '2027',
      'tax rate',
    ]);
    expect(found("'tax rate' l'eau", "tax rate, l'eau"), ['tax rate', "l'eau"]);
    expect(found('tax "rate', 'rate tax'), ['rate', 'tax']);
  });

  test('leaves out operators and excluded words', () {
    expect(shown('shop AND (pen OR ink)'), 'shop pen ink');
    // Not only where the alternatives happen to be neighbours.
    expect(found('pen OR ink', 'pen ink, ink'), ['pen', 'ink', 'ink']);
    expect(shown('invoice NOT draft paid'), 'invoice paid');
    expect(shown('invoice NOT "first draft" paid'), 'invoice paid');
    expect(shown('invoice ANDNOT (a (b) c) paid'), 'invoice paid');
    expect(shown('invoice NOT tag:x paid'), 'invoice paid');
    expect(shown('salt and pepper'), 'salt and pepper');
    expect(shown('a) b ((c'), 'a b c');
  });

  test('leaves out other fields, but not the content', () {
    expect(shown('type:invoice tax rate'), 'tax rate');
    expect(found('tax type:invoice rate', 'tax rate'), ['tax rate']);
    expect(shown('correspondent:"acme corp" tax'), 'tax');
    expect(shown("added:['-1 week' to now] tax"), 'tax');
    expect(shown('created:[2005 to 2009] tax'), 'tax');
    expect(shown('title:(a OR b) tax'), 'tax');
    expect(shown('custom_fields.name:"Contract Number" tax'), 'tax');
    expect(shown('content:tax'), 'tax');
    expect(shown('content:"tax rate" x'), 'tax rate x');
    expect(shown('content:(tax rate)'), 'tax rate');
    expect(shown('content:[a to b] tax'), 'tax');
  });

  test('takes unknown fields and times as text', () {
    expect(found('Re:tax', 'Re:tax'), ['Re:tax']);
    expect(found('12:30', 'at 12:30'), ['12:30']);
    expect(found('https://example.com/a', 'https://example.com/a'), [
      'https://example.com/a',
    ]);
  });

  test('understands wildcards and boosts', () {
    expect(found('fact*', 'La Facture, faction'), ['Facture', 'faction']);
    expect(found('*voice paid', 'paid invoice'), ['paid', 'invoice']);
    expect(found('20[12]? x', 'in 2027'), ['2027']);
    expect(found('fact* 2027', 'facture 2027'), ['facture 2027']);
    expect(shown('tax^2 rate^1.5'), 'tax rate');
  });

  test('takes other special characters literally', () {
    expect(found(r'a+b $5', r'a+b, $5'), ['a+b', r'$5']);
    expect(found('[x] y', '[x] y'), ['[x] y']);
  });

  test('is null without words to look for', () {
    for (final query in [
      '',
      ' ',
      '"',
      '""',
      '*',
      '&',
      'AND',
      'tag:unpaid',
      'NOT draft',
      'created:[2005 to 2009]',
    ]) {
      expect(PdfServerQuery.parse(query), isNull, reason: query);
    }
  });
}
