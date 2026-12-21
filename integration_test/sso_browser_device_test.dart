// Manual browser steps and invocation are in docs/sso.md. Only run against
// a disposable test deployment. No existing app session is read or changed.
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:paperless_go/core/api/dio_client.dart';
import 'package:paperless_go/core/api/paperless_api.dart';
import 'package:paperless_go/core/auth/auth_service.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/services/user_trust_store.dart';

const _server = String.fromEnvironment('SSO_TEST_SERVER');
const _provider = String.fromEnvironment('SSO_TEST_PROVIDER');
const _appClient = String.fromEnvironment('SSO_TEST_APP_CLIENT');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Android browser cancellation, retry and account switch',
    (tester) async {
      final uri = Uri.parse(_server);
      expect(uri.scheme, 'https');
      expect(uri.host, isNotEmpty);
      expect(uri.userInfo, isEmpty);
      expect(uri.hasQuery || uri.hasFragment, isFalse);
      final server = _server.replaceFirst(RegExp(r'/+$'), '');
      FlutterSecureStorage.setMockInitialValues({});
      final service = AuthService(
        storage: SecureStorageService(storage: const FlutterSecureStorage()),
      );
      addTearDown(service.logout);
      await UserTrustStore.install();
      final providers = await service.fetchSsoProviders(server);
      final matching = providers.where((p) => p.id == _provider);
      expect(
        matching,
        hasLength(1),
        reason: 'Check the test provider ID and headless API.',
      );

      Future<String?> openBrowser(String instruction) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: Center(child: Text(instruction))),
          ),
        );
        await tester.pumpAndSettle();
        debugPrint(instruction);
        await Future<void>.delayed(const Duration(seconds: 3));
        return service
            .loginWithSso(server, matching.single, appClientId: _appClient)
            .timeout(const Duration(minutes: 2));
      }

      final cancelled = await openBrowser(
        '1/3 Close the browser with Android Back.',
      );
      expect(cancelled == null, isTrue, reason: 'Expected a cancelled login.');
      expect(await service.isAuthenticated(), isFalse);

      Future<int> signIn(String instruction) async {
        final token = await openBrowser(instruction);
        expect(
          token?.isNotEmpty,
          isTrue,
          reason: 'Browser login did not complete.',
        );
        final saved = await service.getSavedCredentials();
        expect(saved?.serverUrl, server);
        expect(saved?.token == token, isTrue);
        final client = DioClient.create(server, token!);
        try {
          final settings = await PaperlessApi(client).getUiSettings();
          final id = settings['user']?['id'];
          expect(
            id is int,
            isTrue,
            reason: 'Expected Paperless to identify the test user.',
          );
          return id as int;
        } finally {
          client.close();
        }
      }

      final first = await signIn('2/3 Choose the first test account.');
      await service.logout();
      expect(await service.isAuthenticated(), isFalse);
      final second = await signIn('3/3 Choose the second test account.');
      expect(
        second != first,
        isTrue,
        reason: 'Paperless returned the same account twice.',
      );
    },
    skip: _server.isEmpty || _provider.isEmpty,
    timeout: const Timeout(Duration(minutes: 9)),
  );
}
