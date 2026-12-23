import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/auth/auth_service.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/auth/server_profiles.dart';
import 'package:paperless_go/core/settings/public_share_url.dart';

/// Every saved server accepts its token.
class _AcceptingAuth extends AuthService {
  _AcceptingAuth(SecureStorageService storage) : super(storage: storage);

  @override
  Future<void> verifyToken(
    String serverUrl,
    String token, {
    CancelToken? cancelToken,
  }) async {}
}

class _DelayedStorage extends SecureStorageService {
  _DelayedStorage() : super(storage: const FlutterSecureStorage());

  final writing = Completer<void>();
  final finish = Completer<void>();

  @override
  Future<void> saveActiveProfileIndex(int index) {
    writing.complete();
    return finish.future;
  }
}

void main() {
  const login = 'https://private.test/access-prefix/';
  const public = 'https://public.test:8443/docs';
  final provider = serverProfilesNotifierProvider;

  test('only the public base and encoded slug appear in the link', () {
    expect(
      buildShareLink(loginUrl: login, publicUrl: ' $public/// ', slug: 'a/b'),
      '$public/share/a%2Fb',
    );
    for (final unset in [null, '', '   ']) {
      expect(
        buildShareLink(loginUrl: login, publicUrl: unset, slug: 'abc'),
        '${login}share/abc',
      );
    }
  });

  test('rejects ambiguous public URLs instead of sharing the login path', () {
    for (final invalid in [
      '/path',
      'ftp://public.test',
      'https://',
      'https://user:pass@public.test',
      'https://public.test?foo',
      'https://public.test#fragment',
      'https://not a host',
      'https://public.test:65536',
    ]) {
      expect(
        () => buildShareLink(loginUrl: login, publicUrl: invalid, slug: 'abc'),
        throwsFormatException,
        reason: invalid,
      );
    }
  });

  Future<ProviderContainer> load(
    Map<String, String> values, {
    SecureStorageService? storage,
  }) async {
    FlutterSecureStorage.setMockInitialValues({
      'server_url': login,
      'api_token': 'token',
      ...values,
    });
    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(
          storage ??
              SecureStorageService(storage: const FlutterSecureStorage()),
        ),
        authServiceProvider.overrideWith(
          (ref) => _AcceptingAuth(ref.watch(secureStorageProvider)),
        ),
      ],
    );
    addTearDown(container.dispose);
    final auth = container.listen(authStateProvider, (_, _) {});
    await container.read(authStateProvider.future);
    expect(container.read(provider).loaded, isFalse);
    await Future<void>.delayed(Duration.zero);
    auth.close();
    expect(container.read(provider).loaded, isTrue);
    return container;
  }

  test('unsaved login carries its override into a saved profile', () async {
    final container = await load({});
    final profiles = container.read(provider.notifier);
    await profiles.setPublicShareUrl(public, container.read(provider));
    await profiles.addCurrentAsProfile('Home');
    expect(container.read(provider).activeProfile!.publicShareUrl, public);
    await profiles.renameProfile(0, 'Renamed');
    expect(container.read(provider).publicShareUrl, public);
    await profiles.setPublicShareUrl('', container.read(provider));
    expect(container.read(provider).publicShareUrl, isNull);
  });

  test(
    'legacy profiles stay separate when an earlier profile is removed',
    () async {
      final container = await load({
        'active_profile_index': '1',
        'server_profiles': jsonEncode([
          const ServerProfile(name: 'A', serverUrl: login, token: 'other'),
          const ServerProfile(name: 'B', serverUrl: login, token: 'token'),
          const ServerProfile(name: 'C', serverUrl: login, token: 'third'),
        ]),
      });
      final profiles = container.read(provider.notifier);
      final editing = container.read(provider);
      expect(editing.publicShareUrl, isNull);
      await profiles.setPublicShareUrl(public, editing);
      await profiles.removeProfile(0);
      expect(container.read(provider).activeProfile!.name, 'B');
      final storage = container.read(secureStorageProvider);
      final saved = jsonDecode((await storage.getServerProfiles())!) as List;
      expect(saved.first['publicShareUrl'], public);
      expect(saved.last['publicShareUrl'], isNull);
      await expectLater(
        profiles.setPublicShareUrl('', editing),
        throwsStateError,
      );
    },
  );

  for (final remove in [false, true]) {
    final action = remove ? 'removal' : 'switch';
    test('sharing stays blocked during a failed profile $action', () async {
      final storage = _DelayedStorage();
      final container = await load({
        'server_profiles': jsonEncode([
          const ServerProfile(
            name: 'A',
            serverUrl: login,
            token: 'token',
            publicShareUrl: public,
          ),
          const ServerProfile(
            name: 'B',
            serverUrl: 'https://other.test',
            token: 'other',
          ),
        ]),
      }, storage: storage);
      final profiles = container.read(provider.notifier);
      final editing = container.read(provider);
      expect(editing.publicShareUrl, public);
      final transition = remove
          ? profiles.removeProfile(0)
          : profiles.switchToProfile(1);
      await storage.writing.future;
      expect(container.read(provider).loaded, isFalse);
      await expectLater(
        profiles.setPublicShareUrl('', editing),
        throwsStateError,
      );
      storage.finish.completeError(StateError('Write failed'));
      await transition;
      expect(container.read(provider).loaded, isFalse);
      expect(container.read(provider).loadFailed, isTrue);
      expect(container.read(authStateProvider).valueOrNull?.serverUrl, login);
    });
  }
}
