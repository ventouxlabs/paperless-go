@Timeout(Duration(minutes: 5))
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/auth/auth_service.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/auth/server_profiles.dart';

import 'live_server.dart';

Matcher _refusedWith(String message) => throwsA(
  isA<AuthException>().having((e) => e.message, 'message', message),
);

void main() {
  final storage = SecureStorageService(storage: const FlutterSecureStorage());

  group('signing in', () {
    late String password;
    late AuthService service;

    setUpAll(() async => password = await createUser('signer'));
    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      service = AuthService(storage: storage);
    });

    test('the connection test accepts the server', () async {
      expect(await service.testConnection(liveUrl), (ok: true, reason: null));
      expect(
        await service.testConnection('$liveUrl/'),
        (ok: true, reason: null),
      );
    });

    test('a port nobody listens on is unreachable', () async {
      final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final unused = 'http://127.0.0.1:${socket.port}';
      await socket.close();
      const reason = 'Could not reach the server. Check your connection.';
      expect(await service.testConnection(unused), (ok: false, reason: reason));
      await expectLater(
        service.loginWithCredentials(unused, 'signer', password),
        _refusedWith(reason),
      );
    });

    test('the password gives a token that works', () async {
      final token = await service.loginWithCredentials(
        liveUrl,
        'signer',
        password,
      );
      expect(await storage.getApiToken(), token);
      await service.verifyToken(liveUrl, token);
      final settings = await liveApi(token).getUiSettings();
      expect((settings['user'] as Map)['username'], 'signer');
    });

    test('a wrong password or token is refused and not saved', () async {
      await expectLater(
        service.loginWithCredentials(liveUrl, 'signer', 'wrong'),
        _refusedWith('Invalid username or password'),
      );
      await expectLater(
        service.loginWithToken(liveUrl, 'wrong'),
        _refusedWith('Invalid or expired token'),
      );
      expect(await storage.getApiToken(), isNull);
      expect(await storage.getServerUrl(), isNull);
    });
  }, skip: liveSkip);

  group('switching profile', () {
    late ProviderContainer container;
    late ServerProfilesNotifier profiles;

    setUpAll(() async {
      await createUser('first');
      await createUser('second');
    });

    /// Signed in as "first", with a second profile for "second".
    setUp(() async {
      final first = await createToken('first');
      final second = await createToken('second');
      FlutterSecureStorage.setMockInitialValues({
        'server_url': liveUrl,
        'api_token': first,
        'server_profiles': jsonEncode([
          ServerProfile(name: 'First', serverUrl: liveUrl, token: first),
          ServerProfile(name: 'Second', serverUrl: liveUrl, token: second),
        ]),
      });
      container = ProviderContainer(
        overrides: [secureStorageProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);
      container.listen(serverProfilesNotifierProvider, (_, _) {});
      await container.read(authStateProvider.future);
      await pumpEventQueue();
      expect(container.read(serverProfilesNotifierProvider).loaded, isTrue);
      profiles = container.read(serverProfilesNotifierProvider.notifier);
    });

    /// The user the server sees behind the app's current session.
    Future<Object?> signedInAs() async {
      final token = container.read(authStateProvider).valueOrNull!.token!;
      expect(await storage.getApiToken(), token);
      final settings = await liveApi(token).getUiSettings();
      return (settings['user'] as Map)['username'];
    }

    test('to an expired token keeps the current session', () async {
      await revokeToken('second');
      expect(
        await profiles.switchToProfile(1),
        'Could not switch to Second. You are still signed in to the current '
        'server. Invalid or expired token',
      );
      expect(await signedInAs(), 'first');
      final state = container.read(serverProfilesNotifierProvider);
      expect((state.loaded, state.activeProfile!.name), (true, 'First'));
    });

    test('works when the current token has expired', () async {
      await revokeToken('first');
      expect(await profiles.switchToProfile(1), isNull);
      expect(await signedInAs(), 'second');
      await pumpEventQueue();
      final state = container.read(serverProfilesNotifierProvider);
      expect((state.loaded, state.activeProfile!.name), (true, 'Second'));
    });
  }, skip: liveSkip);
}
