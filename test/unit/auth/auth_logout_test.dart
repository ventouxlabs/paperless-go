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
import 'package:paperless_go/core/settings/biometric_grace.dart';

import '../../helpers/fake_saf.dart';

void main() {
  group('AuthState.logout', () {
    late FakeSaf saf;
    late SecureStorageService storage;
    late ProviderContainer container;

    setUp(() {
      FlutterSecureStorage.setMockInitialValues(<String, String>{
        'server_url': 'https://paperless.example',
        'api_token': 'token',
        'downloads_uri': pickedTreeUri,
        'downloads_name': 'Download',
      });
      saf = FakeSaf()..permissions = [grantFor(persistedTreeUri)];
      storage = SecureStorageService(storage: const FlutterSecureStorage());
      container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(storage),
          authServiceProvider.overrideWithValue(AuthService(storage: storage)),
          exportDestinationServiceProvider.overrideWithValue(
            ExportDestinationService(storage: storage, saf: saf),
          ),
          // No database in a unit test; logout tolerates a missing cache.
          cacheRepositoryProvider.overrideWith(
            (_) => throw StateError('no cache in this test'),
          ),
        ],
      );
      addTearDown(container.dispose);
    });

    test('a new login starts without the old lock, grace or share URL', () async {
      final auth = container.listen(authStateProvider, (_, _) {});
      addTearDown(auth.close);
      await container.read(authStateProvider.future);
      await container.read(biometricLockProvider.notifier).setEnabled(true);
      await container.read(biometricGraceProvider.future);
      await container
          .read(biometricGraceProvider.notifier)
          .set(BiometricGrace.fifteenMinutes);
      const publicUrl = 'https://public.example';
      await storage.saveStandaloneShareUrl(publicUrl);
      final profiles = serverProfilesNotifierProvider;
      container.read(profiles);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(profiles).publicShareUrl, publicUrl);
      expect(container.read(biometricLockProvider), isTrue);

      await container.read(authStateProvider.notifier).logout();
      expect(container.read(profiles).publicShareUrl, isNull);
      expect(await storage.getStandaloneShareUrl(), isNull);
      await storage.saveServerUrl('https://second.example');
      await storage.saveApiToken('second-token');
      container.invalidate(authStateProvider);
      await container.read(authStateProvider.future);
      container.read(profiles);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(profiles).loaded, isTrue);
      expect(container.read(profiles).publicShareUrl, isNull);
      expect(container.read(biometricLockProvider), isFalse);
      expect(
        await container.read(biometricGraceProvider.future),
        BiometricGrace.immediately,
      );
    });

    test('releases the downloads folder grant, not just the stored hint',
        () async {
      await container.read(authStateProvider.future);
      await container.read(authStateProvider.notifier).logout();

      expect(
        saf.released,
        [pickedTreeUri],
        reason: 'the OS write grant must be revoked on sign-out; once storage '
            'is wiped nothing can release it any more',
      );
      expect(await storage.getDownloadsUri(), isNull);
      expect(await storage.getApiToken(), isNull);
    });

    test('still signs out when releasing the grant blows up', () async {
      // Not a SafException, so forget() does not swallow it: the plugin
      // channel itself is missing, as on a platform without the plugin.
      saf.releaseError = MissingPluginException('saf');
      await container.read(authStateProvider.future);
      await container.read(authStateProvider.notifier).logout();

      expect(await storage.getApiToken(), isNull);
      expect(
        container.read(authStateProvider).valueOrNull,
        const AuthStatus.unauthenticated(),
      );
    });

    test('still signs out when no folder was ever chosen', () async {
      FlutterSecureStorage.setMockInitialValues(<String, String>{
        'server_url': 'https://paperless.example',
        'api_token': 'token',
      });
      await container.read(authStateProvider.future);
      await container.read(authStateProvider.notifier).logout();

      expect(saf.released, isEmpty);
      expect(await storage.getApiToken(), isNull);
    });
  });
}
