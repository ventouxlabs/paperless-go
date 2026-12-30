// Adding a second server while signed in (#152).
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/auth/auth_service.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/auth/server_profiles.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/database/database_provider.dart';
import 'package:paperless_go/features/login/login_screen.dart';

import '../../helpers/screen_harness.dart';

final _storage = SecureStorageService();

/// Server B accepts the password "right" and the token "b".
class _Service extends AuthService {
  _Service() : super(storage: _storage);

  bool refuseVerify = false;

  /// Set to keep the new server from answering.
  Completer<void>? silent;

  @override
  Future<String> requestToken(
    String serverUrl,
    String username,
    String password,
  ) async {
    if (password != 'right') throw AuthException('Wrong password');
    return 'b';
  }

  @override
  Future<void> verifyToken(
    String serverUrl,
    String token, {
    CancelToken? cancelToken,
  }) async {
    await silent?.future;
    if (refuseVerify || token != 'b') throw AuthException('Refused');
  }

  @override
  Future<ConnectionProbe> testConnection(String serverUrl) async =>
      (ok: true, reason: null);

  @override
  Future<List<SsoProvider>> fetchSsoProviders(String serverUrl) async =>
      const [];
}

void main() {
  late _Service service;
  late AppDatabase database;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'server_url': 'https://a.test',
      'api_token': 'a',
      'username': 'alice',
    });
    service = _Service();
    database = memoryDatabase();
  });

  tearDown(() => database.close());

  Future<void> submit(
    WidgetTester tester, {
    String password = 'right',
    bool useToken = false,
    bool settle = true,
  }) async {
    // Without an answer the trust store waits on a timer the test outlives.
    mockChannel(
      tester,
      'com.ventoux.paperlessgo/user_certificates',
      (call) async => <Object?>[],
    );
    await pumpScreen(
      tester,
      const LoginScreen(addServer: true),
      overrides: [
        authServiceProvider.overrideWithValue(service),
        secureStorageProvider.overrideWithValue(_storage),
        appDatabaseProvider.overrideWithValue(database),
      ],
    );
    await tester.pumpAndSettle();
    Future<void> enter(String label, String text) =>
        tester.enterText(find.widgetWithText(TextFormField, label), text);
    await enter('Profile name', 'Work');
    await enter('Server URL', 'https://b.test');
    if (useToken) {
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await enter('API Token', 'b');
    } else {
      await enter('Username', 'bob');
      await enter('Password', password);
    }
    await tester.tap(find.widgetWithText(FilledButton, 'Add server'));
    // A spinner never settles.
    settle
        ? await tester.pumpAndSettle()
        : await tester.pump(const Duration(seconds: 3));
  }

  for (final useToken in [false, true]) {
    testWidgets('saves both servers and switches (token: $useToken)', (
      tester,
    ) async {
      await submit(tester, useToken: useToken);

      expect(find.text('root page'), findsOneWidget);
      expect(await _storage.getServerUrl(), 'https://b.test');
      expect(await _storage.getApiToken(), 'b');
      expect(await _storage.getActiveProfileIndex(), 1);
      final stored = await _storage.getServerProfiles();
      expect(stored, contains('https://a.test'));
      expect(stored, contains('"name":"Work"'));
      // Neither the password nor the new user name is kept.
      expect(stored, isNot(contains('right')));
      expect(await _storage.getUsername(), 'alice');
    });
  }

  testWidgets('leaving before the server answers adds nothing', (tester) async {
    final answer = service.silent = Completer<void>();
    await submit(tester, settle: false);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    answer.complete();
    await tester.pumpAndSettle();

    expect(find.text('root page'), findsOneWidget);
    expect(await _storage.getApiToken(), 'a');
    expect(await _storage.getServerProfiles() ?? '[]', '[]');
  });

  for (final refusedAt in ['sign-in', 'verification']) {
    testWidgets('a server refused at $refusedAt changes nothing', (
      tester,
    ) async {
      service.refuseVerify = refusedAt == 'verification';
      await submit(
        tester,
        password: refusedAt == 'sign-in' ? 'wrong' : 'right',
      );

      expect(
        find.textContaining(
          refusedAt == 'sign-in' ? 'Wrong password' : 'Refused',
        ),
        findsOneWidget,
      );
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(await _storage.getServerUrl(), 'https://a.test');
      expect(await _storage.getApiToken(), 'a');
      expect(await _storage.getServerProfiles() ?? '[]', '[]');
      final container = ProviderScope.containerOf(
        tester.element(find.byType(LoginScreen)),
      );
      expect(container.read(authStateProvider).valueOrNull?.token, 'a');
      expect(container.read(serverProfilesNotifierProvider).profiles, isEmpty);
    });
  }
}
