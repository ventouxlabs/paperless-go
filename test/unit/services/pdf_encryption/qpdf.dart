import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Checks encrypted PDFs with qpdf, which shares no code with ours.
///
/// Locally these tests are skipped when qpdf is not installed. In CI a missing
/// qpdf is a failure, because a skipped check could hide a broken encryption.
void qpdfTest(String description, Future<void> Function() body) {
  final missing = !_isInstalled;
  final inCi = Platform.environment.containsKey('CI');
  test(description, () async {
    if (missing) fail('qpdf must be installed in CI');
    await body();
  }, skip: missing && !inCi ? 'qpdf is not installed' : false);
}

/// [qpdfTest] for widget tests.
void qpdfTestWidgets(
  String description,
  Future<void> Function(WidgetTester tester) body,
) {
  final missing = !_isInstalled;
  final inCi = Platform.environment.containsKey('CI');
  testWidgets(description, (tester) async {
    // `testWidgets` only takes a bool as `skip`, so the reason is given here.
    if (missing && !inCi) return markTestSkipped('qpdf is not installed');
    if (missing) fail('qpdf must be installed in CI');
    await body(tester);
  });
}

final bool _isInstalled = () {
  try {
    return Process.runSync('qpdf', ['--version']).exitCode == 0;
  } on ProcessException {
    return false;
  }
}();

ProcessResult _run(List<int> pdf, List<String> arguments) {
  final dir = Directory.systemTemp.createTempSync('qpdf_test_');
  try {
    final file = File('${dir.path}/in.pdf')..writeAsBytesSync(pdf);
    return Process.runSync('qpdf', [...arguments, file.path]);
  } finally {
    dir.deleteSync(recursive: true);
  }
}

/// Exit code 0 means no errors and no warnings.
ProcessResult qpdfCheck(List<int> pdf, String? password) =>
    _run(pdf, [if (password != null) '--password=$password', '--check']);

void expectQpdfRejects(List<int> pdf, String? password) {
  final result = qpdfCheck(pdf, password);
  expect(result.exitCode, 2);
  expect(result.stderr, contains('invalid password'));
}

String qpdfEncryptionReport(List<int> pdf, String password) {
  final result = _run(pdf, [
    '--password=$password',
    '--show-encryption',
    '--show-encryption-key',
  ]);
  expect(result.exitCode, 0, reason: '${result.stderr}');
  return result.stdout as String;
}

/// Every object as qpdf reads it, decrypted, with stream data in base64.
Map<String, dynamic> qpdfObjects(List<int> pdf, [String? password]) {
  final result = _run(pdf, [
    if (password != null) '--password=$password',
    '--json=2',
    '--json-key=qpdf',
    '--json-stream-data=inline',
  ]);
  expect(result.exitCode, 0, reason: '${result.stderr}');
  final json = jsonDecode(result.stdout as String) as Map<String, dynamic>;
  return (json['qpdf'] as List)[1] as Map<String, dynamic>;
}

String toHex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

Uint8List fromHex(String value) => Uint8List.fromList([
  for (var i = 0; i < value.length; i += 2)
    int.parse(value.substring(i, i + 2), radix: 16),
]);
