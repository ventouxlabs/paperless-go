import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/services/pdf_encryption/pdf_password.dart';

Matcher _throwsProblem(PdfPasswordProblem problem) => throwsA(
  isA<PdfPasswordException>().having((e) => e.problem, 'problem', problem),
);

void main() {
  test('encodes as UTF-8', () {
    expect(preparePdfPassword('Pass word~1'), 'Pass word~1'.codeUnits);
    expect(preparePdfPassword('é€'), [0xc3, 0xa9, 0xe2, 0x82, 0xac]);
  });

  test('cuts to 127 bytes, even inside a character', () {
    expect(preparePdfPassword('a' * 127), hasLength(127));
    expect(preparePdfPassword('a' * 128), ('a' * 127).codeUnits);
    expect(preparePdfPassword('${'a' * 126}é'), [
      ...('a' * 126).codeUnits,
      0xc3,
    ]);
  });

  test('rejects an empty password', () {
    expect(
      () => preparePdfPassword(''),
      _throwsProblem(PdfPasswordProblem.empty),
    );
  });

  test('rejects every character SASLprep would change or forbid', () {
    const rejected = {
      'control': '\n',
      'delete': '\x7f',
      'non-breaking space': '\u00a0',
      'soft hyphen': '\u00ad',
      'superscript two': '\u00b2',
      'micro sign': '\u00b5',
      'one half': '\u00bd',
      'ligature IJ': '\u0132',
      'L with middle dot': '\u013f',
      'n with apostrophe': '\u0149',
      'long s': '\u017f',
      'combining acute accent': 'e\u0301',
      'Greek': 'α',
      'Hebrew': 'א',
      'Chinese': '密',
      'emoji': '😀',
      'lone surrogate': '\ud800',
    };
    for (final MapEntry(:key, :value) in rejected.entries) {
      expect(
        () => preparePdfPassword('abc$value'),
        _throwsProblem(PdfPasswordProblem.unsupportedCharacter),
        reason: key,
      );
    }
  });

  test('accepts French, German and Polish letters', () {
    const password = 'àâçéèêëîïôœùûüÿ ÄÖÜß ąćęłńóśźż';
    expect(preparePdfPassword(password), utf8.encode(password));
  });

  test('the exception does not reveal the password', () {
    expect(
      () => preparePdfPassword('hunter2α'),
      throwsA(
        isA<PdfPasswordException>().having(
          (e) => '$e',
          'text',
          'PdfPasswordException: unsupportedCharacter',
        ),
      ),
    );
  });
}
