// Token login, a file shared from another app, and scan to upload, each run
// through the real app against an HTTPS server inside this test process.
//
// Needs a throwaway certificate and someone to send the share, so run it with
//
//   scripts/device-flow-tests.sh <emulator-id>
//
// Only use an emulator: the test signs the debug app out and `flutter test`
// uninstalls it afterwards. See docs/device-flow-tests.md.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:paperless_go/app.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/main.dart' as app;
import 'package:path_provider/path_provider.dart';

import 'support/local_paperless.dart';

const _certificate = String.fromEnvironment('DEVICE_TEST_CERTIFICATE');
const _privateKey = String.fromEnvironment('DEVICE_TEST_PRIVATE_KEY');
const _sharedName = String.fromEnvironment('DEVICE_TEST_SHARED_NAME');
const _sharedBytes = String.fromEnvironment('DEVICE_TEST_SHARED_BYTES');

/// scripts/device-flow-tests.sh sends the share when it reads this line.
const _shareRequest = 'DEVICE_TEST_HOST: share the file now';

Future<void> _waitFor(
  WidgetTester tester,
  bool Function() done,
  String what, {
  Duration timeout = const Duration(seconds: 60),
}) async {
  final watch = Stopwatch()..start();
  while (!done()) {
    if (watch.elapsed > timeout) {
      final texts = [
        for (final text in tester.widgetList<Text>(find.byType(Text)))
          if (text.data != null) text.data,
      ];
      fail('Timed out waiting for $what. On screen: $texts');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _waitForTappable(WidgetTester tester, Finder finder) => _waitFor(
  tester,
  () => finder.hitTestable().evaluate().length == 1,
  '$finder',
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await _waitForTappable(tester, finder);
  await tester.tap(finder);
  await tester.pump();
}

/// Types [text] once the real keyboard is attached, then closes it. A keyboard
/// that attaches later can put the field's previous text back.
Future<void> _enterText(WidgetTester tester, String label, String text) async {
  final field = find.widgetWithText(TextField, label);
  await _waitForTappable(tester, field);
  await tester.tap(field);
  await _waitFor(
    tester,
    () => tester.view.viewInsets.bottom > 0,
    'the on-screen keyboard to open',
  );
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.pump();
  FocusManager.instance.primaryFocus?.unfocus();
  await _waitFor(
    tester,
    () => tester.view.viewInsets.bottom == 0,
    'the keyboard to close',
  );
  expect(tester.widget<TextField>(field).controller!.text, text);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late LocalPaperless server;

  setUpAll(() {
    for (final value in [
      _certificate,
      _privateKey,
      _sharedName,
      _sharedBytes,
    ]) {
      if (value.isEmpty) {
        fail('Run this test with scripts/device-flow-tests.sh');
      }
    }
    // The app only accepts https. Trust this run's certificate in this
    // process alone; the app's own certificate checks stay in force.
    SecurityContext.defaultContext.setTrustedCertificatesBytes(
      base64.decode(_certificate),
    );
  });

  setUp(() async {
    await SecureStorageService().clearAll();
    server = await LocalPaperless.start(
      certificate: base64.decode(_certificate),
      privateKey: base64.decode(_privateKey),
    );
  });

  tearDown(() async {
    await server.close();
    await SecureStorageService().clearAll();
  });

  /// Starts the app the way Android does, signed out.
  Future<void> startApp(WidgetTester tester) async {
    app.main();
    await _waitFor(
      tester,
      () => find.byType(PaperlessGoApp).evaluate().isNotEmpty,
      'the app to start',
    );
    // main() never disposes its container, which would leave this session's
    // timers and database open during the next test.
    addTearDown(
      ProviderScope.containerOf(
        tester.element(find.byType(PaperlessGoApp)),
      ).dispose,
    );
  }

  Future<void> openTokenLogin(WidgetTester tester) async {
    await startApp(tester);
    await _enterText(tester, 'Server URL', server.url);
    await _tap(tester, find.text('Login with API token'));
  }

  Future<void> submitToken(WidgetTester tester, String token) async {
    await _enterText(tester, 'API Token', token);
    await _tap(tester, find.widgetWithText(FilledButton, 'Login'));
  }

  Future<void> signIn(WidgetTester tester) async {
    await openTokenLogin(tester);
    await submitToken(tester, LocalPaperless.token);
    await _waitForTappable(tester, find.text(LocalPaperless.documentTitle));
  }

  Future<ReceivedUpload> upload(WidgetTester tester) async {
    await _tap(tester, find.widgetWithText(FilledButton, 'Upload'));
    await _waitFor(
      tester,
      () => find
          .text('Document uploaded successfully!')
          .evaluate()
          .isNotEmpty,
      'the upload to be confirmed',
    );
    expect(server.errors, isEmpty);
    return server.uploads.single;
  }

  testWidgets('signs in with an API token', (tester) async {
    await openTokenLogin(tester);

    await submitToken(tester, 'wrong-token');
    await _waitFor(
      tester,
      () => find.text('Invalid or expired token').evaluate().isNotEmpty,
      'the wrong token to be refused',
    );
    expect(await SecureStorageService().getApiToken(), isNull);

    await submitToken(tester, LocalPaperless.token);
    await _waitForTappable(tester, find.text(LocalPaperless.documentTitle));
    expect(await SecureStorageService().getApiToken(), LocalPaperless.token);
    expect(await SecureStorageService().getServerUrl(), server.url);
    expect(server.errors, isEmpty);
  });

  testWidgets('uploads a file shared from another app', (tester) async {
    await signIn(tester);

    debugPrint(_shareRequest);
    await _waitForTappable(tester, find.text('Upload File'));
    expect(find.text(_sharedName), findsOneWidget);

    final received = await upload(tester);
    expect(received.filename, _sharedName);
    expect(received.bytes, base64.decode(_sharedBytes));
  });

  testWidgets('uploads a scanned page as a PDF', (tester) async {
    // Stubbed: the camera permission prompt and Google's document scanner,
    // which needs a camera and Play services. Everything after it is real.
    final page = img.Image(width: 900, height: 1200);
    img.fill(page, color: img.ColorRgb8(245, 245, 245));
    img.drawString(page, 'Device test page', font: img.arial48, x: 80, y: 120);
    final photo = File('${(await getTemporaryDirectory()).path}/scanned.jpg');
    await photo.writeAsBytes(img.encodeJpg(page));

    var scans = 0;
    final messenger = tester.binding.defaultBinaryMessenger;
    void stub(String name, Future<Object?> Function(MethodCall) handler) {
      final channel = MethodChannel(name);
      messenger.setMockMethodCallHandler(channel, handler);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    }

    stub('flutter.baseflow.com/permissions/methods', (call) async {
      expect(call.method, 'requestPermissions');
      const granted = 1;
      return {for (final id in call.arguments as List) id as int: granted};
    });
    stub('cunning_document_scanner', (call) async {
      expect(call.method, 'getPictures');
      scans++;
      return [photo.path];
    });

    await signIn(tester);
    await _tap(tester, find.byIcon(Icons.document_scanner_outlined));
    await _tap(tester, find.text('Scan document'));
    await _waitForTappable(tester, find.text('Review · 1 page'));
    expect(scans, 1);
    await _tap(tester, find.text('Continue'));

    await _enterText(tester, 'Title', 'Scanned on a device');
    final received = await upload(tester);
    expect(received.fields['title'], 'Scanned on a device');
    expect(received.filename, matches(RegExp(r'^scan_\d+\.pdf$')));
    final pdf = latin1.decode(received.bytes);
    expect(pdf, startsWith('%PDF-'));
    expect(pdf.trimRight(), endsWith('%%EOF'));
    expect(RegExp(r'/Subtype\s*/Image').hasMatch(pdf), isTrue);
  });
}
