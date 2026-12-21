import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/auth/auth_service.dart';
import 'package:paperless_go/features/login/login_screen.dart';

import '../../helpers/localized_app.dart';

SsoProvider _provider(String name) => SsoProvider(
  id: name,
  name: name,
  clientId: 'web',
  openidConfigurationUrl: 'https://login.example.com/config',
);

class _Service extends AuthService {
  final discoveries = <Completer<List<SsoProvider>>>[];
  final logins = <String?>[];

  @override
  Future<({String serverUrl, String token})?> getSavedCredentials() async =>
      null;

  @override
  Future<ConnectionProbe> testConnection(String serverUrl) async =>
      (ok: true, reason: null);

  @override
  Future<List<SsoProvider>> fetchSsoProviders(String serverUrl) {
    final result = Completer<List<SsoProvider>>();
    discoveries.add(result);
    return result.future;
  }

  @override
  Future<String?> loginWithSso(
    String serverUrl,
    SsoProvider provider, {
    String? appClientId,
  }) async {
    logins.add(appClientId);
    return null;
  }
}

void main() {
  late _Service service;
  const channel = MethodChannel('com.ventoux.paperlessgo/user_certificates');
  final url = find.widgetWithText(TextFormField, 'Server URL');

  Future<void> showLogin(WidgetTester tester) async {
    service = _Service();
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => []);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authServiceProvider.overrideWithValue(service)],
        child: localizedApp(home: const LoginScreen()),
      ),
    );
    await tester.pump();
    await tester.enterText(url, 'https://paperless.example.com');
    await tester.pump(const Duration(milliseconds: 801));
    await tester.pump();
  }

  testWidgets('late discovery cannot replace a newer check of the same URL', (
    tester,
  ) async {
    await showLogin(tester);
    await tester.tap(find.byTooltip('Test connection'));
    await tester.pump();
    service.discoveries.last.complete([_provider('Current')]);
    await tester.pump();
    service.discoveries.first.complete([_provider('Old')]);
    await tester.pump();
    expect(find.text('Sign in with Current'), findsOneWidget);
    expect(find.text('Sign in with Old'), findsNothing);
  });

  testWidgets(
    'one browser login during CA refresh and cancellation allows retry',
    (tester) async {
      await showLogin(tester);
      service.discoveries.single.complete([_provider('Dex')]);
      await tester.pump();
      final button = find.text('Sign in with Dex');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      final refresh = Completer<List<Object?>>();
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (_) => refresh.future);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.tap(button);
      await tester.tap(button);
      refresh.complete([]);
      await tester.pumpAndSettle();
      expect(service.logins, hasLength(1));
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(service.logins, hasLength(2));
    },
  );

  testWidgets('changing the server clears the Dex client ID', (tester) async {
    await showLogin(tester);
    service.discoveries.single.complete([_provider('Dex')]);
    await tester.pump();
    final advanced = find.text('Advanced');
    await tester.ensureVisible(advanced);
    await tester.pumpAndSettle();
    await tester.tap(advanced);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'App client ID'),
      'old-id',
    );
    await tester.enterText(url, 'https://other.example.com');
    await tester.pump(const Duration(milliseconds: 801));
    service.discoveries.last.complete([_provider('Other')]);
    await tester.pumpAndSettle();
    final button = find.text('Sign in with Other');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(service.logins, ['']);
  });
}
