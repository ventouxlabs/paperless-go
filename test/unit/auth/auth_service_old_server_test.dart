// The app asks for API version 9, which Paperless-ngx accepts from 2.16. An
// older server refuses every REST request with a 406, before it looks at the
// credentials.
//
// A loopback server stands in for it, so the real Dio clients are exercised.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/auth/auth_service.dart';

const _tooOld =
    'This server is too old. Paperless Go needs Paperless-ngx 2.16 or newer.';

/// What Django REST framework answers for a version it does not allow.
const _drfBody = '{"detail":"Invalid version in \\"Accept\\" header."}';

Future<String> _serve(int status, String body, ContentType type) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  server.listen((request) async {
    await request.drain<void>();
    request.response
      ..statusCode = status
      ..headers.contentType = type
      ..write(body);
    await request.response.close();
  });
  return 'http://${server.address.host}:${server.port}';
}

Future<String> _oldServer() => _serve(406, _drfBody, ContentType.json);

Matcher _authError(String message) => throwsA(
      isA<AuthException>().having((e) => e.message, 'message', message),
    );

void main() {
  test('testConnection fails and names the version needed', () async {
    final probe = await AuthService().testConnection(await _oldServer());

    expect(probe, (ok: false, reason: _tooOld));
  });

  test('password sign-in names the version needed', () async {
    final url = await _oldServer();

    await expectLater(
      AuthService().loginWithCredentials(url, 'user', 'password'),
      _authError(_tooOld),
    );
  });

  test('token sign-in names the version needed', () async {
    final url = await _oldServer();

    await expectLater(
      AuthService().loginWithToken(url, 'token'),
      _authError(_tooOld),
    );
  });

  test('a 406 from a proxy or firewall is not blamed on the version', () async {
    final url = await _serve(406, '<h1>Not Acceptable</h1>', ContentType.html);

    expect((await AuthService().testConnection(url)).ok, isTrue);
    await expectLater(
      AuthService().loginWithToken(url, 'token'),
      _authError('Server returned HTTP 406'),
    );
  });
}
