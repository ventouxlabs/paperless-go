// The main screens, ready to be checked for accessibility.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:paperless_go/app.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/services/document_lock_service.dart';
import 'package:paperless_go/core/services/export_destination_providers.dart';
import 'package:paperless_go/core/services/export_destination_service.dart';
import 'package:paperless_go/features/documents/document_detail_screen.dart';
import 'package:paperless_go/features/documents/documents_screen.dart';
import 'package:paperless_go/features/inbox/inbox_screen.dart';
import 'package:paperless_go/features/login/login_screen.dart';
import 'package:paperless_go/features/scanner/scan_review_screen.dart';
import 'package:paperless_go/features/scanner/upload_screen.dart';
import 'package:paperless_go/features/settings/settings_screen.dart';

import 'fake_saf.dart';
import 'fake_thumbnail_cache.dart';
import 'screen_harness.dart';

class _Unlocked extends Fake implements DocumentLockService {
  @override
  Future<bool> isLocked(int documentId) async => false;

  @override
  Future<Set<int>> getLockedIds() async => {};
}

/// Tag colours a server can send: dark, mid and pale.
const _tagColours = ['#1f78b4', '#fb9a99', '#ffff99', '#33a02c', '#e31a1c'];

Map<String, dynamic> _document(int id) => {
  'id': id,
  'title': 'Electricity bill $id',
  'correspondent': 1,
  'document_type': 2,
  'storage_path': 5,
  'tags': [1, 2, 3, 4, 5],
  'created': '2026-03-0${id}T00:00:00Z',
  'added': '2026-04-0${id}T00:00:00Z',
  'archive_serial_number': 12,
  'archived_file_name': 'bill.pdf',
  'content': 'Total due 42.00',
  'custom_fields': [
    {'field': 1, 'value': 'ABC-1'},
  ],
};

FakeServer _server() => FakeServer()
  ..on('GET api/documents/', page([_document(1), _document(2), _document(3)]))
  ..on('GET api/documents/1/', _document(1))
  ..on('GET api/documents/1/notes/', [
    {'id': 1, 'note': 'Paid', 'created': '2026-04-02T10:00:00Z'},
  ])
  ..on('GET api/correspondents/', page([named(1, 'Acme Energy')]))
  ..on('GET api/document_types/', page([named(2, 'Bill')]))
  ..on('GET api/storage_paths/', page([named(5, 'Household')]))
  ..on(
    'GET api/tags/',
    page([
      for (var i = 0; i < _tagColours.length; i++)
        {...named(i + 1, 'Tag ${i + 1}'), 'color': _tagColours[i]},
    ]),
  )
  ..on(
    'GET api/custom_fields/',
    page([
      {'id': 1, 'name': 'Contract', 'data_type': 'string'},
    ]),
  )
  ..on(
    'GET api/saved_views/',
    page([
      {
        'id': 1,
        'name': 'Unpaid',
        'sort_field': 'created',
        'sort_reverse': true,
        'filter_rules': [
          {'rule_type': 3, 'value': '1'},
        ],
        'show_on_dashboard': false,
        'show_in_sidebar': false,
      },
    ]),
  )
  ..on('GET api/share_links/', page([]))
  ..on('GET api/documents/1/share_links/', [
    {
      'id': 1,
      'slug': 'abc',
      'expiration': '2020-01-01T00:00:00Z',
      'created': '2019-01-01T00:00:00Z',
      'file_version': 'archive',
    },
  ]);

typedef ShowScreen = Future<void> Function(
  WidgetTester tester, {
  required Size size,
  required ThemeData theme,
  Locale locale,
});

/// Height that lets whole lists be built, so that all of them is checked.
double heightToCheck(String screen) =>
    screen == 'Settings' || screen == 'document detail' ? 2600 : 900;

/// Call from `main`: sets up a server and a database for each test and returns
/// the screens by name.
Map<String, ShowScreen> mainScreens() {
  late FakeServer server;
  late AppDatabase database;
  late Directory dir;

  setUp(() {
    useFakeThumbnailCache();
    // Two profiles and the app lock on, so that Settings shows all its rows.
    FlutterSecureStorage.setMockInitialValues({
      'biometric_lock': 'true',
      'server_profiles': jsonEncode([
        {
          'name': 'Home',
          'serverUrl': 'https://paperless.test',
          'token': 'test-token',
        },
        {'name': 'Work', 'serverUrl': 'https://work.test', 'token': 'w'},
      ]),
    });
    PackageInfo.setMockInitialValues(
      appName: 'Paperless Go',
      packageName: 'test',
      version: '9.8.7',
      buildNumber: '65',
      buildSignature: '',
    );
    server = _server();
    database = memoryDatabase();
    dir = tempDir();
  });

  tearDown(() => database.close());

  Future<void> show(
    WidgetTester tester,
    Widget screen, {
    required Size size,
    required ThemeData theme,
    Locale locale = const Locale('en'),
  }) async {
    mockTempDirectory(tester, dir);
    await pumpScreen(
      tester,
      screen,
      size: size,
      theme: theme,
      locale: locale,
      overrides: [
        ...serverOverrides(server, database),
        documentLockServiceProvider.overrideWithValue(_Unlocked()),
        exportDestinationServiceProvider.overrideWithValue(
          ExportDestinationService(
            storage: SecureStorageService(),
            saf: FakeSaf(),
          ),
        ),
      ],
    );
    // Some of these screens animate or work on files without end.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  ShowScreen screen(Widget Function() build) =>
      (tester, {required size, required theme, locale = const Locale('en')}) =>
          show(
            tester,
            build(),
            size: size,
            theme: theme,
            locale: locale,
          );

  return {
    'bottom bar': screen(
      () => const Scaffold(
        bottomNavigationBar: ShellNavBar(location: '/documents', hasChat: true),
      ),
    ),
    'Library': screen(() => const DocumentsScreen()),
    'Library with a saved view applied':
        (tester, {required size, required theme, locale = const Locale('en')}) async {
          await show(
            tester,
            const DocumentsScreen(),
            size: size,
            theme: theme,
            locale: locale,
          );
          await tester.tap(find.text('Unpaid'));
          await tester.pumpAndSettle();
        },
    'Library while selecting':
        (tester, {required size, required theme, locale = const Locale('en')}) async {
          await show(
            tester,
            const DocumentsScreen(),
            size: size,
            theme: theme,
            locale: locale,
          );
          await tester.longPress(find.text('Electricity bill 1'));
          await tester.pumpAndSettle();
          await tester.tap(find.byIcon(Icons.check_box_outline_blank));
          await tester.pumpAndSettle();
        },
    'Inbox': screen(() => const InboxScreen()),
    'document detail': screen(() => const DocumentDetailScreen(documentId: 1)),
    'Scan review': screen(
      () => ScanReviewScreen(
        imagePaths: [writeJpeg(dir, 'a.jpg'), writeJpeg(dir, 'b.jpg')],
      ),
    ),
    'Upload': screen(() {
      final file = File('${dir.path}/invoice.pdf')
        ..writeAsStringSync('%PDF-1.4 test');
      return UploadScreen(
        params: {'filePath': file.path, 'filename': 'invoice.pdf'},
      );
    }),
    'Settings': screen(() => const SettingsScreen()),
    'sign-in': screen(() => const LoginScreen()),
    'sign-in with a token':
        (tester, {required size, required theme, locale = const Locale('en')}) async {
          await show(
            tester,
            const LoginScreen(),
            size: size,
            theme: theme,
            locale: locale,
          );
          await tester.tap(find.byType(Switch));
          await tester.pumpAndSettle();
        },
  };

}
