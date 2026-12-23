import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/features/documents/document_text_search.dart';
import 'package:paperless_go/features/documents/pdf_server_query.dart';

void main() {
  /// What the first matching pattern finds, the way the preview uses them.
  List<String> found(String query, String text) {
    for (final pattern in PdfServerQuery.parse(query)!.patterns) {
      final matches = SearchableText(text).find(pattern);
      if (matches.isNotEmpty) {
        return [for (final (:start, :end) in matches) text.substring(start, end)];
      }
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

  // Paperless-ngx 2.20 and 3 take these dates without quotes.
  test('leaves out dates of two words', () {
    for (final date in [
      'this month',
      'this year',
      'previous week',
      'previous month',
      'previous quarter',
      'Previous Year',
    ]) {
      for (final field in ['created', 'added', 'modified']) {
        expect(shown('$field:$date tax'), 'tax', reason: '$field:$date');
        expect(shown('tax $field:"$date"'), 'tax');
      }
    }
    expect(shown('tax created : previous month rate'), 'tax rate');
    expect(shown('tax created: today rate'), 'tax rate');
    expect(shown('created: "previous month" tax'), 'tax');
    expect(shown('(created:previous month^2) tax'), 'tax');
    expect(shown('NOT created:previous month tax'), 'tax');
    expect(PdfServerQuery.parse('created:previous month'), isNull);
  });

  test('leaves out no more than the server reads as a date', () {
    // Paperless-ngx 2 looks for 2019 in the text. Version 3 rejects this.
    expect(shown('created:december 2019'), '2019');
    expect(shown('created:previous monthly report'), 'monthly report');
    expect(shown('created:2024 month'), 'month');
    expect(shown('title:previous month'), 'month');
    expect(shown('previous month'), 'previous month');
  });

  test('ignores accents and hyphens at the end of a line', () {
    expect(found('resume cafe', 'Cafés, un résumé'), ['Café', 'résumé']);
    expect(found('résumé café', 'the resume, a cafe'), ['resume', 'cafe']);
    expect(found('invoice number', 'in-\nvoice num-\nber'), [
      'in-\nvoice num-\nber',
    ]);
    expect(found('fact* 2027', '2027: fac-\ntures'), ['2027', 'fac-\ntures']);
    expect(found('fact* 2027', '2027: factu-\nres'), ['2027', 'factu-\nres']);
    expect(found('art x', 'répart, ârt'), ['ârt']);
  });

  test('looks for edited text as it did for the query', () {
    List<String>? edited(String query, String text, String page) {
      final patterns = PdfServerQuery.parse(query)!.patternsFor(text);
      if (patterns == null) return null;
      for (final pattern in patterns) {
        final matches = SearchableText(page).find(pattern);
        if (matches.isNotEmpty) {
          return [for (final (:start, :end) in matches) page.substring(start, end)];
        }
      }
      return const [];
    }

    expect(edited('tax rat', 'tax rate', 'rate of tax'), ['rate', 'tax']);
    expect(edited('tax rat', 'tax rate', 'tax, tax rate'), ['tax rate']);
    expect(edited('type:x tax rate', ' tax rate ', 'rate, tax'), [
      'rate',
      'tax',
    ]);
    // Operators are not shown, and still hold when the text is as it was.
    expect(edited('tax OR rate', 'tax rate', 'tax rate'), ['tax', 'rate']);
    expect(edited('"tax rate"', 'tax rates', 'rates, tax'), isNull);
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
