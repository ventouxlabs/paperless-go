import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// Algorithm 2.B of ISO 32000-2: the hardened password hash of revision 6.
///
/// [userEntry] is the 48-byte `/U` value when hashing the owner password, and
/// empty when hashing the user password.
Uint8List computePdfHash({
  required Uint8List password,
  required Uint8List salt,
  Uint8List? userEntry,
}) {
  final user = userEntry ?? Uint8List(0);
  final firstInput = _concat([password, salt, user]);
  var k = SHA256Digest().process(firstInput);
  _zero(firstInput);

  var lastByte = 0;
  // At least 64 rounds, then until the last byte is small enough.
  for (var round = 0; round < 64 || lastByte > round - 32; round++) {
    final block = _concat([password, k, user]);
    final k1 = Uint8List(block.length * 64);
    for (var i = 0; i < 64; i++) {
      k1.setAll(i * block.length, block);
    }
    final e = aesCbcEncrypt(
      key: Uint8List.sublistView(k, 0, 16),
      iv: Uint8List.sublistView(k, 16, 32),
      input: k1,
    );
    // The first 16 bytes as a big-endian number, modulo 3. Since 256 is 1
    // modulo 3, that equals the sum of the bytes modulo 3.
    var sum = 0;
    for (var i = 0; i < 16; i++) {
      sum += e[i];
    }
    final digest = switch (sum % 3) {
      0 => SHA256Digest(),
      1 => SHA384Digest(),
      _ => SHA512Digest(),
    };
    final next = digest.process(e);
    lastByte = e.last;
    _zero(block);
    _zero(k1);
    _zero(k);
    k = next;
  }
  final hash = Uint8List.fromList(k.sublist(0, 32));
  _zero(k);
  return hash;
}

/// AES-CBC without padding. [input] must be a multiple of 16 bytes long. The
/// key length (16 or 32 bytes) selects AES-128 or AES-256.
Uint8List aesCbcEncrypt({
  required Uint8List key,
  required Uint8List iv,
  required Uint8List input,
}) {
  final cipher = CBCBlockCipher(AESEngine())
    ..init(true, ParametersWithIV(KeyParameter(key), iv));
  final output = Uint8List(input.length);
  for (var offset = 0; offset < input.length; offset += cipher.blockSize) {
    cipher.processBlock(input, offset, output, offset);
  }
  return output;
}

Uint8List _concat(List<Uint8List> parts) {
  final result = Uint8List(parts.fold(0, (sum, part) => sum + part.length));
  var offset = 0;
  for (final part in parts) {
    result.setAll(offset, part);
    offset += part.length;
  }
  return result;
}

void _zero(Uint8List bytes) => bytes.fillRange(0, bytes.length, 0);
