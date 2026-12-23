@Timeout(Duration(minutes: 5))
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/auth/auth_service.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';

import 'live_server.dart';

const _tooOld =
    'This server is too old. Paperless Go needs Paperless-ngx 2.16 or newer.';

/// scripts/server-tests.sh runs this file, and only this one, when the server
/// is older than 2.16.
void main() {
  group('a server older than 2.16 is called too old', () {
    late String password;
    late AuthService service;

    setUpAll(() async => password = await createUser('signer'));
    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      service = AuthService(
        storage: SecureStorageService(storage: const FlutterSecureStorage()),
      );
    });

    final refused = throwsA(
      isA<AuthException>().having((e) => e.message, 'message', _tooOld),
    );

    test('by the connection test', () async {
      expect(await service.testConnection(liveUrl), (
        ok: false,
        reason: _tooOld,
      ));
    });

    test('when signing in with the right password', () async {
      await expectLater(
        service.loginWithCredentials(liveUrl, 'signer', password),
        refused,
      );
    });

    test('when signing in with a valid token', () async {
      await expectLater(
        service.loginWithToken(liveUrl, await createToken('signer')),
        refused,
      );
    });
  }, skip: liveSkip);
}
