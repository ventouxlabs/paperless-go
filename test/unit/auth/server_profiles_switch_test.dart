import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/auth/auth_service.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/auth/server_profiles.dart';
import 'package:paperless_go/core/database/cache_provider.dart';
import 'package:paperless_go/core/services/export_destination_providers.dart';
import 'package:paperless_go/core/services/export_destination_service.dart';

import '../../helpers/fake_saf.dart';

final _storage = SecureStorageService(storage: const FlutterSecureStorage());

class _Service extends AuthService {
  _Service() : super(storage: _storage);

  /// What the other server answers; an [AuthException] refuses the token.
  Completer<void> answer = Completer();

  @override
  Future<void> verifyToken(String serverUrl, String token) => answer.future;

  bool canSave = true;

  @override
  Future<void> saveSession(String serverUrl, String token) async => canSave
      ? await super.saveSession(serverUrl, token)
      : throw PlatformException(code: 'keystore');
}

void main() {
  late _Service service;

  Future<ProviderContainer> load() async {
    FlutterSecureStorage.setMockInitialValues({
      'server_url': 'https://a.test',
      'api_token': 'a',
      'server_profiles': jsonEncode([
        const ServerProfile(name: 'A', serverUrl: 'https://a.test', token: 'a'),
        const ServerProfile(name: 'B', serverUrl: 'https://b.test', token: 'b'),
      ]),
    });
    service = _Service();
    final container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(service),
        secureStorageProvider.overrideWithValue(_storage),
        exportDestinationServiceProvider.overrideWithValue(
          ExportDestinationService(storage: _storage, saf: FakeSaf()),
        ),
        // No database in a unit test; logout tolerates a missing cache.
        cacheRepositoryProvider.overrideWith(
          (_) => throw StateError('no cache in this test'),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(serverProfilesNotifierProvider, (_, _) {});
    await container.read(authStateProvider.future);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(serverProfilesNotifierProvider).loaded, isTrue);
    return container;
  }

  /// Still signed in to A, with both profiles, in memory and after a restart.
  Future<void> expectUnchanged(ProviderContainer container) async {
    expect(
      container.read(authStateProvider).valueOrNull?.serverUrl,
      'https://a.test',
    );
    final profiles = container.read(serverProfilesNotifierProvider);
    expect(profiles.loaded, isTrue);
    expect(profiles.profiles, hasLength(2));
    expect(profiles.activeProfile!.name, 'A');
    expect(await _storage.getServerUrl(), 'https://a.test');
    expect(await _storage.getApiToken(), 'a');
    expect(await _storage.getActiveProfileIndex(), 0);
    expect(jsonDecode((await _storage.getServerProfiles())!), hasLength(2));
  }

  for (final remove in [false, true]) {
    final action = remove ? 'removing the active profile' : 'switching';
    for (final reason in [
      'Invalid or expired token',
      'Could not reach the server. Check your connection.',
      'This server is too old. Paperless Go needs Paperless-ngx 2.16 or newer.',
    ]) {
      test('$action keeps the session and says why: $reason', () async {
        final container = await load();
        final profiles = container.read(
          serverProfilesNotifierProvider.notifier,
        );
        service.answer.completeError(AuthException(reason));

        expect(
          await (remove
              ? profiles.removeProfile(0)
              : profiles.switchToProfile(1)),
          'Could not switch to B. You are still signed in to the current '
          'server. $reason',
        );
        await expectUnchanged(container);
      });
    }
  }

  test('nothing changes until the other server has answered', () async {
    final container = await load();
    final notifier = container.read(serverProfilesNotifierProvider.notifier);
    final change = notifier.switchToProfile(1);

    final waiting = container.read(serverProfilesNotifierProvider);
    expect(waiting.loaded, isFalse);
    expect(waiting.profiles, hasLength(2));
    expect(waiting.activeProfile!.name, 'A');
    expect(container.read(authStateProvider).valueOrNull?.token, 'a');
    expect(await _storage.getActiveProfileIndex(), 0);
    // A second tap must not start another switch or a removal.
    expect(await notifier.switchToProfile(1), isNull);
    expect(await notifier.removeProfile(1), isNull);

    // The upload queue drains for the new server on loading, then signed in.
    final loading = <bool>[];
    container.listen(
      authStateProvider,
      (_, next) => loading.add(next.isLoading),
    );
    service.answer.complete();
    expect(await change, isNull);
    expect(loading, [true, false]);
    await Future<void>.delayed(Duration.zero);

    final profiles = container.read(serverProfilesNotifierProvider);
    expect(profiles.loaded, isTrue);
    expect(profiles.activeProfile!.name, 'B');
    expect(container.read(authStateProvider).valueOrNull?.token, 'b');
    expect(await _storage.getServerUrl(), 'https://b.test');
    expect(await _storage.getApiToken(), 'b');
  });

  test('says so when the accepted session cannot be saved', () async {
    final container = await load();
    service
      ..canSave = false
      ..answer.complete();

    expect(
      await container
          .read(serverProfilesNotifierProvider.notifier)
          .switchToProfile(1),
      'An unexpected error occurred.',
    );
  });

  for (final accepted in [true, false]) {
    test('signing out during a switch wins (accepted: $accepted)', () async {
      final container = await load();
      final change = container
          .read(serverProfilesNotifierProvider.notifier)
          .switchToProfile(1);
      await container.read(authStateProvider.notifier).logout();
      accepted
          ? service.answer.complete()
          : service.answer.completeError(AuthException('refused'));

      expect(await change, isNull);
      expect(
        container.read(authStateProvider).valueOrNull?.isAuthenticated,
        isFalse,
      );
      expect(await _storage.getApiToken(), isNull);
      expect(await _storage.getServerProfiles(), isNull);
    });
  }
}
