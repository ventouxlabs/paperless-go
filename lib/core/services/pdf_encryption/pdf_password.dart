import 'dart:convert';
import 'dart:typed_data';

/// Longest password, in UTF-8 bytes, that revision 6 uses. The specification
/// ignores anything after it.
const maxPdfPasswordBytes = 127;

enum PdfPasswordProblem { empty, unsupportedCharacter }

/// A password that cannot be used to protect a PDF.
///
/// Deliberately carries only the reason, never the password or any part of it.
class PdfPasswordException implements Exception {
  const PdfPasswordException(this.problem);

  final PdfPasswordProblem problem;

  @override
  String toString() => 'PdfPasswordException: ${problem.name}';
}

/// Converts [password] to the bytes that revision 6 hashes: UTF-8, cut to
/// [maxPdfPasswordBytes]. The caller should overwrite the result after use.
///
/// The specification first normalises the password with SASLprep (RFC 4013).
/// We do not implement SASLprep. Instead, we accept only characters it leaves
/// unchanged, and reject the rest, because PDF viewers disagree about
/// them and the reader could be locked out of the file. Accepted are printable
/// ASCII, precomposed Latin letters and symbols up to U+017E, and the euro
/// sign. Not accepted are, for example, Greek, Cyrillic and Chinese letters,
/// emoji, non-breaking spaces and combining accents.
Uint8List preparePdfPassword(String password) {
  if (password.isEmpty) {
    throw const PdfPasswordException(PdfPasswordProblem.empty);
  }
  if (!password.runes.every(_isUnchangedBySaslPrep)) {
    throw const PdfPasswordException(PdfPasswordProblem.unsupportedCharacter);
  }
  final encoded = utf8.encode(password);
  if (encoded.length <= maxPdfPasswordBytes) return encoded;
  final truncated = Uint8List.fromList(encoded.sublist(0, maxPdfPasswordBytes));
  encoded.fillRange(0, encoded.length, 0);
  return truncated;
}

bool _isUnchangedBySaslPrep(int c) {
  if (c >= 0x20 && c <= 0x7e) return true;
  if (c == 0x20ac) return true;
  if (c < 0xa1 || c > 0x17e) return false;
  // Within this range NFKC rewrites these (for example U+00B2 to "2"), and
  // SASLprep drops the soft hyphen U+00AD.
  return !const {
    0xa8, 0xaa, 0xad, 0xaf, 0xb2, 0xb3, 0xb4, 0xb5, 0xb8, 0xb9, 0xba, //
    0xbc, 0xbd, 0xbe, 0x132, 0x133, 0x13f, 0x140, 0x149,
  }.contains(c);
}
