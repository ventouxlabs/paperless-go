import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/services/pdf_encryption/pdf_key_derivation.dart';

import 'qpdf.dart';

/// Expected values come from a file written by qpdf 11.9.0 with
/// `qpdf --encrypt user owner 256`, and its `--show-encryption-key` output.
void main() {
  final fileKey = fromHex(
    '45621863300dccf617425cb33c9a350613c5403fa25cc9a52dea971a1012a4ed',
  );
  final u = fromHex(
    '24217a0d0ed34257bcb71a9c8a8463a01db273d945bcf164a00b906673f3eda2'
    '9ff9cefaa2aba94cd72b7ca0969786fe',
  );
  final o = fromHex(
    'b74419d5cc018e469c72e7e549a27aa3ffffc29cf3177caa4391b45c68fb9c71'
    '79a9249c458f84c8f31cb3e19271b5dc',
  );
  const ue = 'be393551f8cc10adc157925b6c3c808d2d55f384135ccf1fa159f3fabb187ef4';
  const oe = 'fb9494da44fb9889595f2cdde75dc2e78a3b541dc2df61207f346dcf3498bfec';
  final user = Uint8List.fromList('user'.codeUnits);
  final owner = Uint8List.fromList('owner'.codeUnits);

  test('Algorithm 2.B gives the /U and /O hashes qpdf wrote', () {
    expect(
      computePdfHash(password: user, salt: u.sublist(32, 40)),
      u.sublist(0, 32),
    );
    expect(
      computePdfHash(password: owner, salt: o.sublist(32, 40), userEntry: u),
      o.sublist(0, 32),
    );
  });

  test('Algorithms 8 and 9 give the /UE and /OE keys qpdf wrote', () {
    String wrap(Uint8List key) =>
        toHex(aesCbcEncrypt(key: key, iv: Uint8List(16), input: fileKey));

    expect(wrap(computePdfHash(password: user, salt: u.sublist(40))), ue);
    expect(
      wrap(computePdfHash(password: owner, salt: o.sublist(40), userEntry: u)),
      oe,
    );
  });

  test('leaves the password buffer alone', () {
    computePdfHash(password: user, salt: Uint8List(8));
    expect(user, 'user'.codeUnits);
  });
}
