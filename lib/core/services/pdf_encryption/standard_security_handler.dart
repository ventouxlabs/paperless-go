import 'dart:math';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
// The pdf package exports PdfEncryption but not the types needed to fill its
// dictionary, so there is no public way to write one.
// ignore: implementation_imports
import 'package:pdf/src/pdf/format/dict.dart';
// ignore: implementation_imports
import 'package:pdf/src/pdf/format/num.dart';
// ignore: implementation_imports
import 'package:pdf/src/pdf/format/object_base.dart';
// ignore: implementation_imports
import 'package:pdf/src/pdf/format/string.dart';
import 'package:pointycastle/export.dart' show AESEngine, KeyParameter;

import 'pdf_key_derivation.dart';
import 'pdf_password.dart';

/// Password encryption for PDFs written by the pdf package: the standard
/// security handler of ISO 32000-2, revision 6 (AES-256).
///
/// Creating one attaches it to the document. Every string and stream the
/// package writes afterwards passes through [encrypt], except the `/ID`, the
/// cross-reference stream and this handler's own dictionary, which readers
/// need before they have the key.
class StandardSecurityHandler extends PdfEncryption {
  /// Passwords come from [preparePdfPassword]; the caller keeps ownership of
  /// the buffers and should overwrite them. The owner password defaults to the
  /// user password. [permissions] is the signed `/P` value.
  ///
  /// Call [dispose] once the document has been saved.
  StandardSecurityHandler(
    super.pdfDocument, {
    required Uint8List userPassword,
    Uint8List? ownerPassword,
    int permissions = allowEverything,
  }) {
    // First, so that a failure below cannot leave a document that saves
    // unencrypted: prepare() refuses until the handler is ready.
    pdfDocument.encryption = this;

    final owner = ownerPassword ?? userPassword;
    for (final password in [userPassword, owner]) {
      if (password.isEmpty || password.length > maxPdfPasswordBytes) {
        throw ArgumentError('Password must be 1 to $maxPdfPasswordBytes bytes');
      }
    }
    // Bits 1 and 2 must be clear; bits 7, 8 and 13 to 32 must be set.
    if (permissions != permissions.toSigned(32) ||
        permissions & 0xfffff0c3 != 0xfffff0c0) {
      throw ArgumentError.value(permissions, 'permissions', 'Reserved bits');
    }

    final user = _passwordEntry(userPassword);
    final ownerEntry = _passwordEntry(owner, userEntry: user.hash);
    params
      ..['/Filter'] = const PdfName('/Standard')
      ..['/V'] = const PdfNum(5)
      ..['/R'] = const PdfNum(6)
      ..['/Length'] = const PdfNum(256)
      ..['/CF'] = PdfDict.values({
        '/StdCF': PdfDict.values({
          '/CFM': const PdfName('/AESV3'),
          '/AuthEvent': const PdfName('/DocOpen'),
          '/Length': const PdfNum(32),
        }),
      })
      ..['/StmF'] = const PdfName('/StdCF')
      ..['/StrF'] = const PdfName('/StdCF')
      ..['/U'] = _plainString(user.hash)
      ..['/UE'] = _plainString(user.encryptedKey)
      ..['/O'] = _plainString(ownerEntry.hash)
      ..['/OE'] = _plainString(ownerEntry.encryptedKey)
      ..['/P'] = PdfNum(permissions)
      ..['/Perms'] = _plainString(_encryptedPermissions(permissions));
    // /EncryptMetadata is left out: it defaults to true, and /Perms says so.

    _ready = true;
  }

  /// `/P` with every permission granted. The feature is about who can open the
  /// file, not about restricting what they do with it.
  static const allowEverything = -4;

  final Uint8List _fileKey = _randomBytes(32);
  bool _ready = false;

  @override
  void prepare() {
    super.prepare();
    if (!_ready) {
      throw StateError('The encryption handler is incomplete or disposed');
    }
    final catalog = pdfDocument.catalog;
    // The pdf package writes these without calling encrypt(), so they would end
    // up readable in a file that claims to be encrypted.
    if (pdfDocument.prev != null ||
        pdfDocument.sign != null ||
        catalog.metadata != null ||
        catalog.attached != null ||
        catalog.colorProfile != null) {
      throw UnsupportedError(
        'Cannot encrypt a PDF with loaded content, a signature, metadata, '
        'attachments or a colour profile',
      );
    }
    // Revision 6 is newer than the PDF 1.7 this package declares.
    catalog.params['/Extensions'] = PdfDict.values({
      '/ADBE': PdfDict.values({
        '/BaseVersion': const PdfName('/1.7'),
        '/ExtensionLevel': const PdfNum(8),
      }),
    });
  }

  /// AES-256-CBC with PKCS#7 padding, preceded by a fresh random IV. Unlike
  /// older revisions, the key does not depend on [object].
  @override
  Uint8List encrypt(Uint8List input, PdfObjectBase object) {
    final padding = 16 - input.length % 16;
    final padded = Uint8List(input.length + padding)
      ..setAll(0, input)
      ..fillRange(input.length, input.length + padding, padding);
    final iv = _randomBytes(16);
    final encrypted = aesCbcEncrypt(key: _fileKey, iv: iv, input: padded);
    return Uint8List(16 + encrypted.length)
      ..setAll(0, iv)
      ..setAll(16, encrypted);
  }

  /// Overwrites the file key. Saving the document after this throws.
  void dispose() {
    _ready = false;
    _fileKey.fillRange(0, _fileKey.length, 0);
  }

  /// Algorithm 8 (`/U` and `/UE`) or, with [userEntry], 9 (`/O` and `/OE`).
  ({Uint8List hash, Uint8List encryptedKey}) _passwordEntry(
    Uint8List password, {
    Uint8List? userEntry,
  }) {
    final validationSalt = _randomBytes(8);
    final keySalt = _randomBytes(8);
    final hash = Uint8List(48)
      ..setAll(
        0,
        computePdfHash(
          password: password,
          salt: validationSalt,
          userEntry: userEntry,
        ),
      )
      ..setAll(32, validationSalt)
      ..setAll(40, keySalt);
    final intermediateKey = computePdfHash(
      password: password,
      salt: keySalt,
      userEntry: userEntry,
    );
    final encryptedKey = aesCbcEncrypt(
      key: intermediateKey,
      iv: Uint8List(16),
      input: _fileKey,
    );
    intermediateKey.fillRange(0, intermediateKey.length, 0);
    return (hash: hash, encryptedKey: encryptedKey);
  }

  /// Algorithm 10: `/Perms`, which lets readers detect a changed `/P`.
  Uint8List _encryptedPermissions(int permissions) {
    final block = Uint8List(16)
      ..setAll(4, const [0xff, 0xff, 0xff, 0xff])
      ..setAll(8, 'Tadb'.codeUnits) // T: metadata is encrypted
      ..setAll(12, _randomBytes(4));
    ByteData.sublistView(block).setInt32(0, permissions, Endian.little);
    final cipher = AESEngine()..init(true, KeyParameter(_fileKey));
    return cipher.process(block);
  }

  static PdfString _plainString(Uint8List value) =>
      PdfString(value, format: PdfStringFormat.binary, encrypted: false);

  static Uint8List _randomBytes(int length) {
    final random = Random.secure();
    return Uint8List.fromList(
      List.generate(length, (_) => random.nextInt(256)),
    );
  }
}
