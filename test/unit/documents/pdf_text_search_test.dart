// The search logic of the PDF preview, on page texts given as strings. The
// PDF engine itself is covered by test/widget/documents/pdf_viewer_test.dart.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/features/documents/document_text_search.dart';
import 'package:paperless_go/features/documents/pdf_preview_document.dart';

void main() {
  late List<PdfTextMatch> revealed;
  setUp(() => revealed = []);

  PdfTextSearch searchIn(List<String> pages) {
    final search = PdfTextSearch(
      pageCount: pages.length,
      loadText: (page) async => pages[page - 1],
      reveal: (match) => revealed.add(match),
    );
    addTearDown(search.dispose);
    return search;
  }

  group('pdfSearchPattern', () {
    List<String> found(String query, String text) => [
      for (final (:start, :end)
          in SearchableText(text).find(pdfSearchPattern(query)!))
        text.substring(start, end),
    ];

    test('ignores case, accented letters included', () {
      expect(found('invoice', 'Invoice INVOICE invoice'), hasLength(3));
      expect(found('été', 'ÉTÉ'), ['ÉTÉ']);
    });

    test('a phrase matches across spaces and line breaks', () {
      const text = 'invoice number\r\nforty  two, invoice\u00A0number forty two';
      expect(found('invoice number forty two', text), hasLength(2));
      expect(found('  number   forty ', text), hasLength(2));
      expect(found('invoicenumber', text), isEmpty);
    });

    test('takes punctuation literally', () {
      expect(found('a.b', 'axb a.b'), ['a.b']);
      expect(found(r'$5 (net) [x] a-b/c', r'$5 (net) [x] a-b/c'), hasLength(1));
      expect(found('.*', 'anything'), isEmpty);
    });

    test('is null for a blank query', () {
      expect(pdfSearchPattern(''), isNull);
      expect(pdfSearchPattern(' \n'), isNull);
      expect(pdfSearchPattern('\u0301'), isNull);
    });
  });

  test('finds every match on every page and reveals the first', () async {
    final search = searchIn(['nothing', 'Tax and tax', '', 'tax']);
    await search.search(' tax ');

    expect(search.status, PdfSearchStatus.found);
    expect(search.query, 'tax');
    expect(search.total, 3);
    expect(search.currentNumber, 1);
    expect(search.matchesOn(1), isEmpty);
    expect(search.matchesOn(2).map((m) => (m.start, m.end)), [(0, 3), (8, 11)]);
    expect(search.matchesOn(4), hasLength(1));
    expect(revealed, [search.matchesOn(2).first]);
  });

  test('matches keep the offsets of the page itself', () async {
    final search = searchIn(['ﬁn: un re\u0301sumé', 'infor\u0002mation']);
    await search.search('resume');
    expect(search.matchesOn(1).map((m) => (m.start, m.end)), [(7, 14)]);
    await search.search('information');
    expect(search.matchesOn(2).map((m) => (m.start, m.end)), [(0, 12)]);
  });

  test('uses the first pattern that matches on any page', () async {
    final search = searchIn(['tax', 'rate and tax']);
    await search.search(
      'tax rate',
      patterns: [RegExp('tax rate'), RegExp('rate|tax'), RegExp('and')],
    );
    expect((search.query, search.total), ('tax rate', 3));
    expect(revealed, [search.matchesOn(1).single]);

    await search.search('x', patterns: [RegExp('rate'), RegExp('tax')]);
    expect(search.total, 1);

    await search.search('x', patterns: [RegExp('y'), RegExp('z')]);
    expect(search.status, PdfSearchStatus.noMatches);
  });

  test('searches for a phrase only without patterns', () async {
    final search = searchIn(['tax and rate']);
    await search.search('tax rate');
    expect(search.status, PdfSearchStatus.noMatches);
  });

  test('next and previous cross pages and wrap around', () async {
    final search = searchIn(['tax', 'none', 'tax tax']);
    await search.search('tax');

    final visited = <(int, int)>[];
    for (final step in [
      search.next,
      search.next,
      search.next,
      search.previous,
    ]) {
      step();
      visited.add((search.currentNumber, revealed.last.page));
      expect(revealed.last, same(search.current));
    }
    expect(visited, [(2, 3), (3, 3), (1, 1), (3, 3)]);
  });

  test('tells no matches from no text', () async {
    final withText = searchIn(['some text', '']);
    await withText.search('tax');
    expect(withText.status, PdfSearchStatus.noMatches);

    final scan = searchIn(['', ' \r\n']);
    await scan.search('tax');
    expect(scan.status, PdfSearchStatus.noText);
    expect(revealed, isEmpty);
  });

  test('a new search starts over, and a blank one clears', () async {
    final search = searchIn(['tax rate', 'tax']);
    await search.search('tax');
    search.next();
    await search.search('rate');
    expect((search.currentNumber, search.total), (1, 1));
    expect(search.matchesOn(2), isEmpty);

    search.clear();
    expect(search.status, PdfSearchStatus.idle);
    expect(search.current, isNull);
    expect(search.matchesOn(1), isEmpty);
    search.next(); // Must not throw without matches.
  });

  test('a slow earlier search does not mix into a newer one', () async {
    final first = Completer<String>();
    var loads = 0;
    final search = PdfTextSearch(
      pageCount: 1,
      loadText: (_) => loads++ == 0 ? first.future : Future.value('tax rate'),
      reveal: revealed.add,
    );
    addTearDown(search.dispose);

    final slow = search.search('tax');
    await search.search('rate');
    first.complete('tax tax tax');
    await slow;
    expect((search.query, search.total), ('rate', 1));
    expect(revealed, hasLength(1));
  });

  test('disposing during a search is safe', () async {
    final text = Completer<String>();
    final search = PdfTextSearch(
      pageCount: 1,
      loadText: (_) => text.future,
      reveal: revealed.add,
    );
    final running = search.search('tax');
    search.dispose();
    text.complete('tax');
    await running;
    expect(revealed, isEmpty);
  });

  test('a page that cannot be read fails the search', () async {
    final search = PdfTextSearch(
      pageCount: 2,
      loadText: (page) async =>
          page == 1 ? 'tax' : throw Exception('unreadable'),
      reveal: revealed.add,
    );
    addTearDown(search.dispose);
    await search.search('tax');
    expect(search.status, PdfSearchStatus.failed);
    expect(search.total, 0);
  });
}
