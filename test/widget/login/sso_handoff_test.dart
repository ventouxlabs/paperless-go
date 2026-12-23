// Exercise the real login UI, AuthState, AuthService and the Dart AppAuth
// plugin together. Only the OS channels and Paperless HTTP API are simulated.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:paperless_go/core/api/dio_client.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/auth/auth_service.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/database/cache_provider.dart';
import 'package:paperless_go/features/login/login_screen.dart';

import '../../helpers/localized_app.dart';

const _server = 'https://paperless.example';
const _discovery = 'https://identity.example/.well-known/openid-configuration';
const _appAuth = MethodChannel('crossingthestreams.io/flutter_appauth');
const _certificates = MethodChannel(
  'com.ventoux.paperlessgo/user_certificates',
);

class _Paperless {
  final exchanges = <Object?>[];

  Dio connect(String url) {
    final dio = DioClient.createUnauthenticated(url);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          void reply(Object data) => handler.resolve(
            Response(requestOptions: request, statusCode: 200, data: data),
          );
          switch (request.uri.path) {
            case '/api/statistics/':
              reply({});
            case '/api/auth/headless/app/v1/config':
              reply({
                'data': {
                  'socialaccount': {
                    'providers': [
                      {
                        'id': 'dex',
                        'name': 'Dex',
                        'client_id': 'paperless-web',
                        'openid_configuration_url': _discovery,
                        'flows': ['provider_token'],
                      },
                    ],
                  },
                },
              });
            case '/accounts/login/':
              reply('');
            case '/api/auth/headless/app/v1/auth/provider/token':
              exchanges.add(request.data);
              reply({
                'meta': {'access_token': 'api-${exchanges.length}'},
              });
            default:
              handler.reject(DioException(requestOptions: request));
          }
        },
      ),
    );
    return dio;
  }
}

void main() {
  testWidgets('cancel, retry, sign out and sign in as a second Dex account', (
    tester,
  ) async {
    const package = 'com.ventouxlabs.paperlessgo.nogoogle';
    PackageInfo.setMockInitialValues(
      appName: 'Paperless Go',
      packageName: package,
      version: '1',
      buildNumber: '1',
      buildSignature: '',
    );
    FlutterSecureStorage.setMockInitialValues({});
    final storage = SecureStorageService(storage: const FlutterSecureStorage());
    final server = _Paperless();
    final service = AuthService(storage: storage, dioFactory: server.connect);
    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(storage),
        authServiceProvider.overrideWithValue(service),
        cacheRepositoryProvider.overrideWith((_) => throw StateError('No DB')),
      ],
    );
    addTearDown(container.dispose);

    final messenger = tester.binding.defaultBinaryMessenger;
    final requests = <MethodCall>[];
    messenger.setMockMethodCallHandler(_certificates, (_) async => []);
    messenger.setMockMethodCallHandler(_appAuth, (call) async {
      requests.add(call);
      if (requests.length == 1) {
        throw PlatformException(
          code: 'authorize_and_exchange_code_failed',
          details: {'user_did_cancel': 'true'},
        );
      }
      return {'idToken': 'identity-${requests.length - 1}'};
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(_certificates, null);
      messenger.setMockMethodCallHandler(_appAuth, null);
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: localizedApp(
          home: Consumer(
            builder: (context, ref, _) {
              final auth = ref.watch(authStateProvider).valueOrNull;
              if (auth?.isAuthenticated == true) {
                return Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () =>
                          ref.read(authStateProvider.notifier).logout(),
                      child: const Text('Sign out'),
                    ),
                  ),
                );
              }
              return const LoginScreen();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> tap(String label) async {
      final button = find.text(label);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    Future<void> discover() async {
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Server URL'),
        _server,
      );
      await tester.pump(const Duration(milliseconds: 801));
      await tester.pumpAndSettle();
      await tap('Advanced');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'App client ID'),
        'paperless-mobile',
      );
    }

    await discover();
    await tap('Sign in with Dex');
    expect(requests, hasLength(1));
    expect(find.byType(SnackBar), findsNothing);
    expect(server.exchanges, isEmpty);
    expect(await service.getSavedCredentials(), isNull);
    expect(
      container.read(authStateProvider).requireValue.isAuthenticated,
      isFalse,
    );

    for (var account = 1; account <= 2; account++) {
      if (account == 2) {
        await tap('Sign out');
        expect(await service.getSavedCredentials(), isNull);
        expect(
          container.read(authStateProvider).requireValue.isAuthenticated,
          isFalse,
        );
        await discover();
      }
      await tap('Sign in with Dex');
      expect(find.text('Sign out'), findsOneWidget);
      expect(server.exchanges.last, {
        'provider': 'dex',
        'process': 'login',
        'token': {
          'client_id': 'paperless-web',
          'id_token': 'identity-$account',
        },
      });
      expect(await service.getSavedCredentials(), (
        serverUrl: _server,
        token: 'api-$account',
      ));
      expect(
        container.read(authStateProvider).requireValue.token,
        'api-$account',
      );
      expect(
        container.read(dioProvider).options.headers['Authorization'],
        'Token api-$account',
      );
    }

    expect(requests, hasLength(3));
    expect(server.exchanges, hasLength(2));
    for (final request in requests) {
      expect(request.method, 'authorizeAndExchangeCode');
      final arguments = request.arguments as Map;
      expect(arguments['clientId'], 'paperless-mobile');
      expect(arguments['clientSecret'], isNull);
      expect(arguments['discoveryUrl'], _discovery);
      expect(arguments['redirectUrl'], '$package:/oidc-callback');
      expect(
        arguments['scopes'],
        contains('audience:server:client_id:paperless-web'),
      );
    }
  });
}
