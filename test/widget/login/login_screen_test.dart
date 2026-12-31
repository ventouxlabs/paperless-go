import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/auth/auth_service.dart';
import 'package:paperless_go/features/login/login_screen.dart';

import '../../helpers/localized_app.dart';

class _RecordingAuthService extends AuthService {
  final tested = <String>[];

  @override
  Future<({String serverUrl, String token})?> getSavedCredentials() async =>
      null;

  @override
  Future<ConnectionProbe> testConnection(String serverUrl) async {
    tested.add(serverUrl);
    return (ok: false, reason: null);
  }
}

void main() {
  testWidgets('French phone locale uses the translated login form', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: localizedApp(
          locale: const Locale('fr', 'FR'),
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Connectez-vous à votre serveur Paperless-ngx'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'URL du serveur'), findsOneWidget);
    expect(find.text('Server URL'), findsNothing);
  });

  group('LoginScreen server URL validation', () {
    testWidgets('rejects http:// with a clear blocking error', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          child: localizedApp(home: const LoginScreen()),
        ),
      );
      await tester.pump();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Server URL'),
        'http://paperless.example.com',
      );
      await tester.pump();

      final formState = tester.state<FormState>(find.byType(Form));
      expect(formState.validate(), false);
      await tester.pump();

      expect(
        find.text(
          'This app requires https:// — plain http:// connections '
          'are blocked. Put your server behind a reverse proxy or '
          'Tailscale Serve for a valid HTTPS address.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('http:// is blocked by this app — use https:// instead'),
        findsOneWidget,
      );
    });

    testWidgets('accepts https:// with no error', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: localizedApp(home: const LoginScreen()),
        ),
      );
      await tester.pump();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Server URL'),
        'https://paperless.example.com',
      );
      await tester.pump();

      final formState = tester.state<FormState>(find.byType(Form));
      // Other required fields (username/password) are still empty, so the
      // form as a whole is invalid — but no http:// error should appear.
      formState.validate();
      await tester.pump();

      expect(
        find.text('http:// is blocked by this app — use https:// instead'),
        findsNothing,
      );
    });

    for (final (entered, shown) in [
      ('https://https://paperless.example.com', 'https://paperless.example.com'),
      ('https:// HTTPS://paperless.example.com', 'HTTPS://paperless.example.com'),
      // Not upgraded silently: the http:// warning has to appear.
      ('https://http://paperless.example.com', 'http://paperless.example.com'),
      ('https://https.example.com/http', 'https://https.example.com/http'),
    ]) {
      testWidgets('"$entered" becomes "$shown"', (tester) async {
        await tester.pumpWidget(
          ProviderScope(child: localizedApp(home: const LoginScreen())),
        );
        await tester.pump();
        final field = find.widgetWithText(TextFormField, 'Server URL');
        await tester.enterText(field, entered);
        await tester.pump();

        final controller = tester.widget<TextFormField>(field).controller!;
        expect(controller.text, shown);
        expect(controller.selection.extentOffset, shown.length);
        expect(
          find.text('http:// is blocked by this app — use https:// instead'),
          shown.startsWith('http://') ? findsOneWidget : findsNothing,
        );
        // Drop the pending automatic connection test.
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('tests an address with a capitalised scheme once', (
      tester,
    ) async {
      const channel = MethodChannel(
        'com.ventoux.paperlessgo/user_certificates',
      );
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (_) async => []);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final auth = _RecordingAuthService();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authServiceProvider.overrideWithValue(auth)],
          child: localizedApp(home: const LoginScreen()),
        ),
      );
      await tester.pump();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Server URL'),
        'HTTPS://paperless.example.com/',
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(auth.tested, ['https://paperless.example.com']);
    });
  });
}
