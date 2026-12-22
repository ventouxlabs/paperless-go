// A file shared into the app, from the native channel to the upload request,
// through the real app, router and redirects.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/app.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/features/login/login_screen.dart';
import 'package:paperless_go/features/scanner/scan_review_screen.dart';
import 'package:paperless_go/features/scanner/upload_screen.dart';

import '../../helpers/screen_harness.dart';

const _shareChannel = 'com.ventoux.paperlessgo/share';
const _streamChannel = 'com.ventoux.paperlessgo/share_stream';
const _postPath = 'api/documents/post_document/';

/// The payload SharePlugin.kt emits.
String _payload(String path, String mimeType) => jsonEncode({
  'files': [
    {'path': path, 'filename': path.split('/').last, 'mimeType': mimeType},
  ],
  'requested': 1,
});

/// Signed out until [signIn].
class _LateSignIn extends AuthState {
  @override
  Future<AuthStatus> build() async => const AuthStatus.unauthenticated();

  void signIn() => state = const AsyncData(
    AuthStatus.authenticated(
      serverUrl: 'https://paperless.test',
      token: 'test-token',
    ),
  );
}

void main() {
  late FakeServer server;
  late AppDatabase database;
  late Directory dir;

  setUpAll(() {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    server = FakeServer()..on('POST $_postPath', 'task-1');
    database = memoryDatabase();
  });

  tearDown(() => database.close());

  Future<void> pumpApp(
    WidgetTester tester, {
    String? initialShare,
    AuthState Function() auth = SignedIn.new,
  }) async {
    dir = tempDir();
    // A running app is resumed; the handler holds shares back until it is.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    mockChannel(tester, _shareChannel, (call) async => initialShare);
    mockChannel(tester, _streamChannel, (call) async => null);
    mockChannel(
      tester,
      'dev.fluttercommunity.plus/connectivity',
      (call) async => ['wifi'],
    );
    mockChannel(
      tester,
      'dev.fluttercommunity.plus/connectivity_status',
      (call) async => null,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...serverOverrides(server, database),
          authStateProvider.overrideWith(auth),
        ],
        child: const PaperlessGoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> shareWhileRunning(WidgetTester tester, String payload) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      _streamChannel,
      const StandardMethodCodec().encodeSuccessEnvelope(payload),
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  String pdfFile(Directory dir) {
    final file = File('${dir.path}/statement.pdf')
      ..writeAsStringSync('%PDF-1.4 test');
    return file.path;
  }

  testWidgets('a PDF that launched the app opens upload and is what is sent', (
    tester,
  ) async {
    final source = tempDir();
    await pumpApp(
      tester,
      initialShare: _payload(pdfFile(source), 'application/pdf'),
    );

    expect(find.byType(UploadScreen), findsOneWidget);
    expect(find.text('Upload File'), findsOneWidget);
    expect(find.text('statement.pdf'), findsOneWidget);

    await tester.tap(find.text('Upload'));
    await pumpUntil(
      tester,
      () => server.sent('POST', _postPath).isNotEmpty,
      reason: 'the upload request',
    );
    expect(
      server.sent('POST', _postPath).single.uploadedFilename,
      'statement.pdf',
    );
    await pumpUntilFound(tester, find.text('Processing document...'));
  });

  testWidgets('a PDF shared into the running app opens upload', (tester) async {
    await pumpApp(tester);
    expect(find.byType(UploadScreen), findsNothing);

    await shareWhileRunning(tester, _payload(pdfFile(dir), 'application/pdf'));

    expect(find.byType(UploadScreen), findsOneWidget);
    expect(find.text('statement.pdf'), findsOneWidget);
  });

  testWidgets('a shared image goes to page review, not straight to upload', (
    tester,
  ) async {
    await pumpApp(tester);

    await shareWhileRunning(
      tester,
      _payload(writeJpeg(dir, 'photo.jpg'), 'image/jpeg'),
    );

    expect(find.byType(ScanReviewScreen), findsOneWidget);
    expect(find.text('Review · 1 page'), findsOneWidget);
    expect(find.byType(UploadScreen), findsNothing);
  });

  testWidgets('a share received while signed out opens upload after login', (
    tester,
  ) async {
    final source = tempDir();
    await pumpApp(
      tester,
      initialShare: _payload(pdfFile(source), 'application/pdf'),
      auth: _LateSignIn.new,
    );
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(UploadScreen), findsNothing);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(LoginScreen)),
    );
    (container.read(authStateProvider.notifier) as _LateSignIn).signIn();
    await tester.pumpAndSettle();

    expect(find.byType(UploadScreen), findsOneWidget);
    expect(find.text('statement.pdf'), findsOneWidget);
  });
}
