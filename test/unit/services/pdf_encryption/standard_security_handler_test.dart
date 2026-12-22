import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:paperless_go/core/services/pdf_encryption/pdf_key_derivation.dart';
import 'package:paperless_go/core/services/pdf_encryption/pdf_password.dart';
import 'package:paperless_go/core/services/pdf_encryption/standard_security_handler.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pointycastle/export.dart';

import 'qpdf.dart';

const _title = 'Confidential title (with brackets)';
const _body = 'Confidential body text';
const _url = 'https://example.com/confidential';

final _jpeg = Uint8List.fromList(
  img.encodeJpg(
    img.Image(width: 24, height: 24)..clear(img.ColorRgb8(200, 30, 90)),
  ),
);

/// The same strings and streams with or without encryption.
pw.Document _document({bool compress = true}) =>
    pw.Document(title: _title, compress: compress)..addPage(
      pw.Page(
        build: (_) => pw.Column(
          children: [
            pw.Text(_body),
            pw.UrlLink(destination: _url, child: pw.Text('link')),
            pw.Image(pw.MemoryImage(_jpeg)),
          ],
        ),
      ),
    );

StandardSecurityHandler _encrypt(
  pw.Document document,
  String password, {
  String? owner,
  int permissions = StandardSecurityHandler.allowEverything,
}) => StandardSecurityHandler(
  document.document,
  userPassword: preparePdfPassword(password),
  ownerPassword: owner == null ? null : preparePdfPassword(owner),
  permissions: permissions,
);

Future<Uint8List> _protected(
  String password, {
  String? owner,
  bool compress = true,
  int permissions = StandardSecurityHandler.allowEverything,
}) {
  final document = _document(compress: compress);
  _encrypt(document, password, owner: owner, permissions: permissions);
  return document.save();
}

/// The value of a hexadecimal string such as `/U<...>` in the written file.
Uint8List _hexEntry(Uint8List pdf, String name) =>
    fromHex(RegExp('/$name<([0-9a-f]*)>').firstMatch(latin1.decode(pdf))![1]!);

/// Every stream in the file as stored, except the cross-reference stream.
List<Uint8List> _storedStreams(Uint8List pdf) => [
  for (final match in RegExp(
    r'<<([^\n]*)/Length (\d+)>>stream\n',
  ).allMatches(latin1.decode(pdf)))
    if (!match[1]!.contains('/XRef'))
      pdf.sublist(match.end, match.end + int.parse(match[2]!)),
];

/// A literal string as stored, with the escapes of the pdf package undone.
Uint8List _storedString(Uint8List pdf, String name) {
  final escaped = RegExp(
    '/$name\\(((?:\\\\.|[^\\\\)])*)\\)',
    dotAll: true,
  ).firstMatch(latin1.decode(pdf))![1]!;
  const controls = {'n': '\n', 'r': '\r', 't': '\t', 'b': '\b', 'f': '\f'};
  return latin1.encode(
    escaped.replaceAllMapped(
      RegExp(r'\\(.)', dotAll: true),
      (m) => controls[m[1]!] ?? m[1]!,
    ),
  );
}

Uint8List _decryptBlocks(BlockCipher cipher, Uint8List input) {
  final output = Uint8List(input.length);
  for (var i = 0; i < input.length; i += 16) {
    cipher.processBlock(input, i, output, i);
  }
  return output;
}

Uint8List _cbcDecrypt(Uint8List key, Uint8List iv, Uint8List input) =>
    _decryptBlocks(
      CBCBlockCipher(AESEngine())
        ..init(false, ParametersWithIV(KeyParameter(key), iv)),
      input,
    );

/// Algorithm 2.A: how a reader gets the file key from the user password.
Uint8List _fileKey(Uint8List pdf, String password) {
  final bytes = preparePdfPassword(password);
  final u = _hexEntry(pdf, 'U');
  expect(
    computePdfHash(password: bytes, salt: u.sublist(32, 40)),
    u.sublist(0, 32),
  );
  return _cbcDecrypt(
    computePdfHash(password: bytes, salt: u.sublist(40)),
    Uint8List(16),
    _hexEntry(pdf, 'UE'),
  );
}

Uint8List _decryptStored(Uint8List key, Uint8List stored) {
  final plain = _cbcDecrypt(key, stored.sublist(0, 16), stored.sublist(16));
  return plain.sublist(0, plain.length - plain.last);
}

/// The unencrypted file, with the object number of `/Encrypt` left unused so
/// that all other objects have the same numbers and names in both files.
Future<Uint8List> _plain({bool compress = true}) {
  final document = _document(compress: compress);
  document.document.genSerial();
  return document.save();
}

void main() {
  group('written file', () {
    test('declares revision 6 with AES-256', () async {
      final text = latin1.decode(await _protected('secret'));
      final trailer = text.substring(text.lastIndexOf(' obj\n'));
      final reference = RegExp(r'/Encrypt (\d+) 0 R').firstMatch(text)!;
      expect(trailer, contains(reference[0]!));

      final start = text.indexOf('\n${reference[1]} 0 obj\n');
      final dictionary = text.substring(start, text.indexOf('endobj', start));
      for (final entry in [
        '/Filter/Standard',
        '/V 5',
        '/R 6',
        '/Length 256',
        '/CFM/AESV3',
        '/AuthEvent/DocOpen',
        '/StmF/StdCF',
        '/StrF/StdCF',
        '/P -4',
      ]) {
        expect(dictionary, contains(entry));
      }
      expect(dictionary, isNot(contains('/EncryptMetadata')));
    });

    test('keeps what readers need before they have the key readable', () async {
      final document = _document();
      _encrypt(document, 'secret');
      final pdf = await document.save();

      // An encrypted value would be longer and would not match.
      expect(_hexEntry(pdf, 'U'), hasLength(48));
      expect(_hexEntry(pdf, 'O'), hasLength(48));
      expect(_hexEntry(pdf, 'UE'), hasLength(32));
      expect(_hexEntry(pdf, 'OE'), hasLength(32));
      expect(_hexEntry(pdf, 'Perms'), hasLength(16));
      final id = toHex(document.document.documentID);
      expect(latin1.decode(pdf), contains('/ID[<$id><$id>]'));
    });

    test('has no plaintext left in it', () async {
      final plain = latin1.decode(await _plain(compress: false));
      final encrypted = latin1.decode(
        await _protected('secret', compress: false),
      );
      for (final secret in [
        'Confidential title',
        // The pdf package writes each word on its own.
        'Confidential)',
        _url,
        latin1.decode(_jpeg),
      ]) {
        expect(plain, contains(secret));
        expect(encrypted, isNot(contains(secret)));
      }
    });

    test('decrypts to the original strings and streams', () async {
      final pdf = await _protected('secret');
      final key = _fileKey(pdf, 'secret');
      expect(
        latin1.decode(_decryptStored(key, _storedString(pdf, 'Title'))),
        _title,
      );

      final original = _storedStreams(await _plain());
      final stored = _storedStreams(pdf);
      expect(original, hasLength(greaterThanOrEqualTo(2)));
      expect(stored, hasLength(original.length));
      for (var i = 0; i < stored.length; i++) {
        expect(stored[i], isNot(original[i]));
        expect(_decryptStored(key, stored[i]), original[i]);
      }
    });

    test('/P is signed, and /Perms repeats it and covers metadata', () async {
      for (final permissions in [-4, -3904]) {
        final pdf = await _protected('secret', permissions: permissions);
        expect(latin1.decode(pdf), matches('/P $permissions[ /]'));

        final perms = _decryptBlocks(
          AESEngine()..init(false, KeyParameter(_fileKey(pdf, 'secret'))),
          _hexEntry(pdf, 'Perms'),
        );
        final view = ByteData.sublistView(perms);
        expect(view.getInt32(0, Endian.little), permissions);
        expect(perms.sublist(4, 8), [255, 255, 255, 255]);
        // T is /EncryptMetadata true, which the dictionary leaves as default.
        expect(latin1.decode(perms.sublist(8, 12)), 'Tadb');
      }
    });
  });

  group('randomness', () {
    test('every string and stream in a file has its own IV', () async {
      final document = _document();
      for (var i = 0; i < 20; i++) {
        document.addPage(pw.Page(build: (_) => pw.Text('Page $i')));
      }
      _encrypt(document, 'secret');
      final pdf = await document.save();
      final ivs = [
        for (final value in [
          ..._storedStreams(pdf),
          for (final name in ['Title', 'Producer', 'CreationDate', 'URI'])
            _storedString(pdf, name),
        ])
          toHex(value.sublist(0, 16)),
      ];
      expect(ivs, hasLength(greaterThan(24)));
      expect(ivs.toSet(), hasLength(ivs.length));
    });

    test('IVs repeat neither for equal input nor in a pattern', () {
      final document = pw.Document();
      final handler = _encrypt(document, 'secret');
      final ivs = [
        for (var i = 0; i < 1000; i++)
          handler.encrypt(Uint8List(16), handler).sublist(0, 16),
      ];
      expect(ivs.map(toHex).toSet(), hasLength(1000));
      // A counter, a zero IV or a fixed prefix keeps some byte constant.
      for (var i = 0; i < 16; i++) {
        expect(ivs.map((iv) => iv[i]).toSet(), hasLength(greaterThan(200)));
      }
    });

    test('keys and salts differ between files', () async {
      final a = await _protected('secret');
      final b = await _protected('secret');
      expect(_fileKey(a, 'secret'), isNot(_fileKey(b, 'secret')));
      for (final name in ['U', 'O']) {
        expect(
          _hexEntry(a, name).sublist(32),
          isNot(_hexEntry(b, name).sublist(32)),
        );
      }
    });
  });

  group('refuses to write a file that is not fully protected', () {
    test('invalid passwords and permissions', () {
      for (final password in [Uint8List(0), Uint8List(128)]) {
        final document = pw.Document();
        expect(
          () => StandardSecurityHandler(
            document.document,
            userPassword: password,
          ),
          throwsArgumentError,
        );
        expect(document.save(), throwsStateError);
      }
      for (final permissions in [0, -1, 0xfffffffc]) {
        expect(
          () => _encrypt(pw.Document(), 'secret', permissions: permissions),
          throwsArgumentError,
        );
      }
    });

    test('content the pdf package does not encrypt', () {
      final attachment = _document();
      attachment.document.pdfNames; // the pdf package needs it to exist
      PdfaAttachedFiles(attachment.document, {'a.txt': 'secret'});
      _encrypt(attachment, 'secret');
      expect(attachment.save(), throwsUnsupportedError);

      final colours = _document();
      PdfaColorProfile(colours.document, Uint8List(8));
      _encrypt(colours, 'secret');
      expect(colours.save(), throwsUnsupportedError);
    });

    test('a document whose handler was disposed', () {
      final document = _document();
      _encrypt(document, 'secret').dispose();
      expect(document.save(), throwsStateError);
    });
  });

  group('qpdf', () {
    qpdfTest('opens the file with the right password only', () async {
      final pdf = await _protected('secret');
      final result = qpdfCheck(pdf, 'secret');
      expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');

      expectQpdfRejects(pdf, 'Secret');
      expectQpdfRejects(pdf, '');
      expectQpdfRejects(pdf, null);
    });

    qpdfTest('reports revision 6, AESv3 and our file key', () async {
      final pdf = await _protected('secret');
      final report = qpdfEncryptionReport(pdf, 'secret');
      expect(report, contains('R = 6\n'));
      expect(report, contains('P = -4\n'));
      for (final part in ['stream', 'string', 'file']) {
        expect(report, contains('$part encryption method: AESv3'));
      }
      expect(
        report,
        contains('Encryption key = ${toHex(_fileKey(pdf, 'secret'))}'),
      );
    });

    qpdfTest('decrypts to exactly the objects of the plain file', () async {
      final plain = qpdfObjects(await _plain());
      final encrypted = qpdfObjects(await _protected('secret'), 'secret');
      expect(jsonEncode(plain), contains(_title));
      expect(jsonEncode(plain), contains(base64Encode(_jpeg)));

      final encryptReference = encrypted['trailer']['value']['/Encrypt'];
      expect(encrypted.keys.toSet().difference(plain.keys.toSet()), {
        'obj:$encryptReference',
      });

      var streams = 0;
      for (final key in plain.keys) {
        final expected = plain[key] as Map<String, dynamic>;
        final actual = encrypted[key] as Map<String, dynamic>;
        final stream = expected['stream'] as Map<String, dynamic>?;
        final value = expected['value'];
        if (key == 'trailer' || stream?['dict']?['/Type'] == '/XRef') continue;
        if (value is Map && value['/Type'] == '/Catalog') {
          (actual['value'] as Map).remove('/Extensions');
        }
        if (value is Map && value.containsKey('/CreationDate')) {
          value.remove('/CreationDate');
          (actual['value'] as Map).remove('/CreationDate');
        }
        if (stream != null) streams++;
        expect(actual, expected, reason: key);
      }
      expect(streams, greaterThanOrEqualTo(2));
    });

    qpdfTest('accepts separate user and owner passwords', () async {
      final pdf = await _protected(
        'reader',
        owner: 'author',
        permissions: -3904,
      );
      final asUser = qpdfEncryptionReport(pdf, 'reader');
      expect(asUser, contains('Supplied password is user password'));
      expect(asUser, isNot(contains('Supplied password is owner password')));
      expect(asUser, contains('P = -3904\n'));
      expect(asUser, contains('print low resolution: not allowed'));

      final asOwner = qpdfEncryptionReport(pdf, 'author');
      expect(asOwner, contains('Supplied password is owner password'));
      expect(asOwner, isNot(contains('Supplied password is user password')));
      // Exit code 0 also means /Perms matched /P.
      expect(qpdfCheck(pdf, 'reader').exitCode, 0);
      expect(qpdfCheck(pdf, 'author').exitCode, 0);
      expectQpdfRejects(pdf, 'other');
    });

    qpdfTest(
      'agrees on many passwords, accents and the 127 byte limit',
      () async {
        for (final password in [
          ' ',
          'été à Noël, 5 €',
          r'()\<>/%"',
          for (var i = 0; i < 12; i++) 'password $i',
          'a' * 127,
        ]) {
          final result = qpdfCheck(await _protected(password), password);
          expect(result.exitCode, 0, reason: '$password ${result.stderr}');
        }
        final long = await _protected('a' * 130);
        expect(qpdfCheck(long, 'a' * 127).exitCode, 0);
        expectQpdfRejects(long, 'a' * 126);
      },
    );
  });
}
