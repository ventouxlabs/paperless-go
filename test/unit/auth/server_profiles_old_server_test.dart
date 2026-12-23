import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/auth/auth_service.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/auth/server_profiles.dart';

class _FailingLogin extends AuthService {
  _FailingLogin(this.error)
      : super(
          storage: SecureStorageService(storage: const FlutterSecureStorage()),
        );

  final AuthException error;

  @override
  Future<void> loginWithToken(String serverUrl, String token) async =>
      throw error;
}

void main() {
  Future<ServerProfilesNotifier> load(AuthException error) async {
    FlutterSecureStorage.setMockInitialValues({
      'server_url': 'https://a.test',
      'api_token': 'a',
      'server_profiles': jsonEncode([
        const ServerProfile(name: 'A', serverUrl: 'https://a.test', token: 'a'),
        const ServerProfile(name: 'B', serverUrl: 'https://b.test', token: 'b'),
      ]),
    });
    final container = ProviderContainer(
      overrides: [authServiceProvider.overrideWithValue(_FailingLogin(error))],
    );
    addTearDown(container.dispose);
    container.listen(serverProfilesNotifierProvider, (_, _) {});
    await container.read(authStateProvider.future);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(serverProfilesNotifierProvider).loaded, isTrue);
    return container.read(serverProfilesNotifierProvider.notifier);
  }

  test('switching to a server that is too old says why', () async {
    final profiles = await load(ServerTooOldException());

    expect(await profiles.switchToProfile(1), contains('2.16 or newer'));
  });

  test('removing the active profile for a too-old one says why', () async {
    final profiles = await load(ServerTooOldException());

    expect(await profiles.removeProfile(0), contains('2.16 or newer'));
  });

  test('other failed switches return no message', () async {
    final profiles = await load(AuthException('Invalid or expired token'));

    expect(await profiles.switchToProfile(1), isNull);
  });
}
