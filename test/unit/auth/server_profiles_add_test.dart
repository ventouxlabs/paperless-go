import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/auth/auth_service.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/auth/server_profiles.dart';
import 'package:paperless_go/core/database/cache_provider.dart';
import 'package:paperless_go/core/database/cache_repository.dart';
import 'package:paperless_go/core/models/tag.dart';
import 'package:paperless_go/core/services/export_destination_providers.dart';
import 'package:paperless_go/core/services/export_destination_service.dart';

import '../../helpers/fake_saf.dart';
import '../../helpers/screen_harness.dart';

final _storage = SecureStorageService();

class _Accepting extends AuthService {
  _Accepting() : super(storage: _storage);

  @override
  Future<void> verifyToken(
    String serverUrl,
    String token, {
    CancelToken? cancelToken,
  }) async {}
}

void main() {
  late CacheRepository cache;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'server_url': 'https://a.test',
      'api_token': 'a',
      'standalone_share_url': 'https://share.a.test',
    });
    final database = memoryDatabase();
    addTearDown(database.close);
    cache = CacheRepository(database);
  });

  Future<ProviderContainer> load() async {
    final container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(_Accepting()),
        secureStorageProvider.overrideWithValue(_storage),
        cacheRepositoryProvider.overrideWithValue(cache),
        exportDestinationServiceProvider.overrideWithValue(
          ExportDestinationService(storage: _storage, saf: FakeSaf()),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(serverProfilesNotifierProvider, (_, _) {});
    await container.read(authStateProvider.future);
    await pumpEventQueue();
    return container;
  }

  Future<String?> add(ProviderContainer container) => container
      .read(serverProfilesNotifierProvider.notifier)
      .addServer(name: 'Work', serverUrl: 'https://b.test', token: 'b');

  test('the current server is kept, with its share address', () async {
    final container = await load();
    expect(await add(container), isNull);
    await pumpEventQueue();

    final state = container.read(serverProfilesNotifierProvider);
    expect(state.profiles.map((p) => p.name), ['a.test', 'Work']);
    expect(state.profiles.first.publicShareUrl, 'https://share.a.test');
    expect(state.activeProfile!.name, 'Work');
    expect(state.publicShareUrl, isNull);
  });

  test('adding a saved server again switches to it, without a copy', () async {
    final container = await load();
    expect(await add(container), isNull);
    await pumpEventQueue();
    expect(await add(container), isNull);
    await pumpEventQueue();

    expect(
      container.read(serverProfilesNotifierProvider).profiles,
      hasLength(2),
    );
  });

  test("switching drops the other server's offline lists", () async {
    final container = await load();
    expect(await add(container), isNull);
    await pumpEventQueue();
    await cache.cacheTags({1: const Tag(id: 1, name: 'work', slug: 'work')});

    await container
        .read(serverProfilesNotifierProvider.notifier)
        .switchToProfile(0);

    expect(await cache.getCachedTags(), isEmpty);
  });

  test('signing out removes every saved server', () async {
    final container = await load();
    expect(await add(container), isNull);
    await container.read(authStateProvider.notifier).logout();

    expect(await _storage.getServerProfiles(), isNull);
    expect(await _storage.getApiToken(), isNull);
  });

  test('asking for a token saves nothing', () async {
    final service = AuthService(
      storage: _storage,
      dioFactory: (url) => Dio(BaseOptions(baseUrl: '$url/'))
        ..httpClientAdapter = (FakeServer()
          ..on('POST api/token/', {'token': 'b'})),
    );
    expect(
      await service.requestToken('https://b.test', 'bob', 'secret'),
      'b',
    );
    expect(await _storage.getServerUrl(), 'https://a.test');
    expect(await _storage.getApiToken(), 'a');
    expect(await _storage.getUsername(), isNull);
    expect(jsonEncode(await const FlutterSecureStorage().readAll()),
        isNot(contains('secret')));
  });
}
