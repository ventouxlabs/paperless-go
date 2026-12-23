import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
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

/// Refuses one save of the active profile, after the list was saved.
class _FailingOnce extends SecureStorageService {
  bool fail = false;

  @override
  Future<void> saveActiveProfileIndex(int index) async {
    if (fail) {
      fail = false;
      throw PlatformException(code: 'keystore');
    }
    await super.saveActiveProfileIndex(index);
  }
}

class _Service extends AuthService {
  _Service() : super(storage: _storage);

  /// What the other server answers; an [AuthException] refuses the token.
  Completer<void> answer = Completer();

  @override
  Future<void> verifyToken(
    String serverUrl,
    String token, {
    CancelToken? cancelToken,
  }) => answer.future;

  /// The keystore stops working between the address and the token of B.
  bool canSave = true;

  @override
  Future<void> saveSession(String serverUrl, String token) async {
    if (!canSave && token == 'b') {
      await _storage.saveServerUrl(serverUrl);
      throw PlatformException(code: 'keystore');
    }
    await super.saveSession(serverUrl, token);
  }
}

void main() {
  late _Service service;

  Future<ProviderContainer> load({SecureStorageService? storage}) async {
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
        secureStorageProvider.overrideWithValue(storage ?? _storage),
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

  for (final remove in [false, true]) {
    test('keeps the session when the new one cannot be saved '
        '(removing: $remove)', () async {
      final container = await load();
      service
        ..canSave = false
        ..answer.complete();
      final notifier = container.read(serverProfilesNotifierProvider.notifier);

      expect(
        await (remove ? notifier.removeProfile(0) : notifier.switchToProfile(1)),
        'Could not switch to B. You are still signed in to the current '
        'server. An unexpected error occurred.',
      );
      await Future<void>.delayed(Duration.zero);
      await expectUnchanged(container);
    });

    test('keeps the session when the profiles cannot be saved '
        '(removing: $remove)', () async {
      final storage = _FailingOnce();
      final container = await load(storage: storage);
      service.answer.complete();
      storage.fail = true;
      final notifier = container.read(serverProfilesNotifierProvider.notifier);

      expect(
        await (remove ? notifier.removeProfile(0) : notifier.switchToProfile(1)),
        'Could not switch to B. You are still signed in to the current '
        'server. An unexpected error occurred.',
      );
      await expectUnchanged(container);
    });

    test('cancelling keeps the session at once and says nothing '
        '(removing: $remove)', () async {
      final container = await load();
      final notifier = container.read(serverProfilesNotifierProvider.notifier);
      // B never answers.
      final change =
          remove ? notifier.removeProfile(0) : notifier.switchToProfile(1);
      expect(container.read(serverProfilesNotifierProvider).canCancel, isTrue);
      notifier.cancelSwitch();
      expect(await change, isNull);
      await expectUnchanged(container);

      // A late answer changes nothing, and the next switch works.
      service.answer.complete();
      await Future<void>.delayed(Duration.zero);
      await expectUnchanged(container);
      expect(await notifier.switchToProfile(1), isNull);
      expect(container.read(authStateProvider).valueOrNull?.token, 'b');
    });
  }

  test('cancelling as the server accepts keeps the session', () async {
    final container = await load();
    final notifier = container.read(serverProfilesNotifierProvider.notifier);
    final change = notifier.switchToProfile(1);
    service.answer.complete();
    notifier.cancelSwitch();
    expect(await change, isNull);
    await expectUnchanged(container);
  });

  test('cancelling once the switch is being saved is too late', () async {
    final container = await load();
    final notifier = container.read(serverProfilesNotifierProvider.notifier);
    var saving = false;
    container.listen(serverProfilesNotifierProvider, (_, next) {
      if (next.loaded || next.canCancel || saving) return;
      saving = true;
      notifier.cancelSwitch();
    });
    service.answer.complete();
    expect(await notifier.switchToProfile(1), isNull);
    expect(saving, isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(authStateProvider).valueOrNull?.token, 'b');
    expect(await _storage.getServerUrl(), 'https://b.test');
    expect(await _storage.getApiToken(), 'b');
    expect(
      container.read(serverProfilesNotifierProvider).activeProfile!.name,
      'B',
    );
  });

  test('cancelling also ends the retries of an unreachable server', () async {
    // A port that refuses connections until the test opens it again.
    final closed = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = closed.port;
    await closed.close();
    final cancel = CancelToken();
    final verify = AuthService(
      storage: _storage,
    ).verifyToken('http://127.0.0.1:$port', 'b', cancelToken: cancel);
    final failed = expectLater(verify, throwsA(isA<AuthException>()));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    cancel.cancel();

    var connections = 0;
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
    addTearDown(server.close);
    server.listen((socket) {
      connections++;
      socket.destroy();
    });
    await failed;
    // Without the token the retries come after 0.5 and 1.5 seconds.
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(connections, 0);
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
