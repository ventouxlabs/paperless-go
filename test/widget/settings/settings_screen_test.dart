import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:paperless_go/core/auth/account_key.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/auth/server_profiles.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/database/cache_repository.dart';
import 'package:paperless_go/core/services/export_destination_providers.dart';
import 'package:paperless_go/core/services/export_destination_service.dart';
import 'package:paperless_go/features/settings/settings_screen.dart';
import 'package:saf/saf.dart';

import '../../helpers/fake_saf.dart';
import '../../helpers/screen_harness.dart';

final _storage = SecureStorageService();

final _account = accountKey('https://paperless.test', 'test-token');

int _logouts = 0;

class _Auth extends SignedIn {
  @override
  Future<void> logout() async => _logouts++;
}

class _ReadOnlyStorage extends SecureStorageService {
  @override
  Future<void> saveStartScreen(String name) async =>
      throw PlatformException(code: 'keystore');
}

class _TooOldProfiles extends ServerProfilesNotifier {
  @override
  ServerProfilesState build() => const ServerProfilesState(
        profiles: [
          ServerProfile(name: 'A', serverUrl: 'https://a.test', token: 'a'),
          ServerProfile(name: 'B', serverUrl: 'https://b.test', token: 'b'),
        ],
      );

  @override
  Future<String?> switchToProfile(int index) async => 'Too old: $index';
}

class _WaitingProfiles extends _TooOldProfiles {
  @override
  ServerProfilesState build() =>
      ServerProfilesState(
        profiles: super.build().profiles,
        loaded: false,
        canCancel: true,
      );

  @override
  void cancelSwitch() => state = super.build();
}

/// A grant check that never answers.
class _PendingSaf extends FakeSaf {
  @override
  Future<List<SafPersistedPermission>> persistedPermissions() =>
      Completer<List<SafPersistedPermission>>().future;
}

const _storedFolder = {
  'downloads_uri': pickedTreeUri,
  'downloads_name': 'Download',
};

void main() {
  late FakeServer server;
  late AppDatabase database;
  late FakeSaf saf;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Paperless Go',
      packageName: 'test',
      version: '9.8.7',
      buildNumber: '65',
      buildSignature: '',
    );
    server = FakeServer();
    database = memoryDatabase();
    saf = FakeSaf();
    _logouts = 0;
  });

  tearDown(() => database.close());

  Future<Visits> pump(
    WidgetTester tester, {
    List<Override> overrides = const [],
    bool settle = true,
  }) async {
    final visits = await pumpScreen(
      tester,
      const SettingsScreen(),
      // Tall enough that the whole list is built.
      size: const Size(600, 2600),
      overrides: [
        ...serverOverrides(server, database),
        authStateProvider.overrideWith(_Auth.new),
        exportDestinationServiceProvider.overrideWith(
          (ref) => ExportDestinationService(storage: _storage, saf: saf),
        ),
        ...overrides,
      ],
      destinations: [
        '/labels',
        '/workflows',
        '/custom-fields',
        '/templates',
        '/upload-queue',
        '/trash',
        '/add-server',
      ],
    );
    settle
        ? await tester.pumpAndSettle()
        : await tester.pump(const Duration(seconds: 1));
    return visits;
  }

  testWidgets('shows why a profile switch failed', (tester) async {
    await pump(
      tester,
      overrides: [
        serverProfilesNotifierProvider.overrideWith(_TooOldProfiles.new),
      ],
    );
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    expect(find.text('Too old: 1'), findsOneWidget);
  });

  testWidgets('a profile switch in progress shows it and takes no more taps', (
    tester,
  ) async {
    await pump(
      tester,
      settle: false,
      overrides: [
        serverProfilesNotifierProvider.overrideWith(_WaitingProfiles.new),
      ],
    );
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tester.tap(find.text('B'));
    await tester.pump();
    expect(find.text('Too old: 1'), findsNothing);
    for (final button in tester.widgetList<IconButton>(
      find.widgetWithIcon(IconButton, Icons.close),
    )) {
      expect(button.onPressed, isNull);
    }
    // The name typed there would be dropped.
    await tester.tap(find.text('Save current server as profile'));
    await tester.pump();
    expect(find.byType(AlertDialog), findsNothing);

    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('Cancel'), findsNothing);
  });

  testWidgets('shows the server, the version and an empty queue', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('https://paperless.test'), findsOneWidget);
    expect(find.text('v9.8.7+65'), findsOneWidget);
    expect(find.text('Nothing waiting to upload'), findsOneWidget);
    expect(find.text('Ask each time'), findsOneWidget);
  });

  for (final (row, location) in [
    ('Manage Labels', '/labels'),
    ('Workflows', '/workflows'),
    ('Custom Fields', '/custom-fields'),
    ('Upload Templates', '/templates'),
    ('Upload queue', '/upload-queue'),
    ('Trash', '/trash'),
  ]) {
    testWidgets('$row opens $location', (tester) async {
      final visits = await pump(tester);
      await tester.tap(find.text(row));
      await tester.pumpAndSettle();
      expect(visits.all.single.location, location);
    });
  }

  testWidgets('counts queued uploads and flags the failed one', (tester) async {
    final cache = CacheRepository(database);
    for (final name in ['a.pdf', 'b.pdf']) {
      await cache.enqueueUpload(
        filePath: '/queue/$name',
        filename: name,
        serverUrl: 'https://paperless.test',
      );
    }
    final first = (await database.select(database.pendingUploads).get()).first;
    await cache.markUploadFailed(first.id, 'rejected');

    await pump(tester);

    expect(find.text('2 waiting · 1 need attention'), findsOneWidget);
    expect(find.text('1'), findsOneWidget, reason: 'the badge');
  });

  testWidgets('the chosen theme and start screen are saved', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Dark'));
    await tester.tap(find.text('Inbox'));
    await tester.pumpAndSettle();

    expect(await _storage.getThemeMode(), 'dark');
    expect(await _storage.getStartScreen(), 'inbox');
  });

  testWidgets('a start screen that cannot be saved is reported', (
    tester,
  ) async {
    await pump(
      tester,
      overrides: [secureStorageProvider.overrideWithValue(_ReadOnlyStorage())],
    );
    await tester.tap(find.text('Inbox'));
    await tester.pumpAndSettle();

    expect(find.text('Could not save the start screen.'), findsOneWidget);
    expect(await _storage.getStartScreen(), isNull);
  });

  testWidgets('sign out only happens once confirmed', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('All saved servers are removed'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(_logouts, 0);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();
    expect(_logouts, 1);
  });

  testWidgets('Add server opens the sign-in form', (tester) async {
    final visits = await pump(tester);
    await tester.tap(find.text('Add server'));
    await tester.pumpAndSettle();
    expect(visits.all.single.location, '/add-server');
  });

  testWidgets('biometric lock stays off on a device without it', (
    tester,
  ) async {
    mockChannel(tester, 'plugins.flutter.io/local_auth', (call) async => false);
    await pump(tester);
    await tester.tap(find.text('Biometric Lock'));
    await tester.pumpAndSettle();

    expect(
      find.text('Biometric authentication is not available on this device'),
      findsOneWidget,
    );
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );
    expect(await _storage.getBiometricLock(), isFalse);
  });

  testWidgets('saved profiles are listed and can be removed', (tester) async {
    FlutterSecureStorage.setMockInitialValues({
      'server_profiles': jsonEncode([
        {
          'name': 'Home',
          'serverUrl': 'https://paperless.test',
          'token': 'test-token',
        },
        {
          'name': 'Office',
          'serverUrl': 'https://office.test',
          'token': 'other',
        },
      ]),
    });
    await pump(tester);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Office'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove profile').last);
    await tester.pumpAndSettle();

    expect(find.text('Office'), findsNothing);
    final saved = await _storage.getServerProfiles();
    expect(saved, isNot(contains('office.test')));
    expect(saved, contains('paperless.test'));
  });

  testWidgets('the current server can be saved as a profile', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Save current server as profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  Home ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = jsonDecode((await _storage.getServerProfiles())!) as List;
    expect(saved.single, containsPair('name', 'Home'));
    expect(saved.single, containsPair('serverUrl', 'https://paperless.test'));
  });

  testWidgets('Paperless-AI must be configured before it can be verified', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('Verify Connection'));
    await tester.pumpAndSettle();
    expect(find.text('Set the Paperless-AI URL first.'), findsOneWidget);
    ScaffoldMessenger.of(
      tester.element(find.byType(SettingsScreen)),
    ).removeCurrentSnackBar();

    await tester.tap(find.text('Paperless-AI URL'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), ' http://ai.test:8083 ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('http://ai.test:8083'), findsOneWidget);
    expect(await _storage.getAiChatUrl(_account), 'http://ai.test:8083');

    await tester.tap(find.text('Verify Connection'));
    await tester.pumpAndSettle();
    expect(
      find.text('Set your Paperless-AI credentials first.'),
      findsOneWidget,
    );
  });

  group('download folder', () {
    testWidgets('shows that the stored folder is being checked', (
      tester,
    ) async {
      FlutterSecureStorage.setMockInitialValues({..._storedFolder});
      saf = _PendingSaf();
      await pump(tester);
      expect(find.text('Checking…'), findsOneWidget);
    });

    testWidgets('says when access was revoked', (tester) async {
      FlutterSecureStorage.setMockInitialValues({..._storedFolder});
      await pump(tester);
      expect(
        find.text('Download — no longer available, tap to choose again'),
        findsOneWidget,
      );
    });

    testWidgets('says when access cannot be checked', (tester) async {
      FlutterSecureStorage.setMockInitialValues({..._storedFolder});
      saf.permissionsError = StateError('no provider');
      await pump(tester);
      expect(find.text('Could not check folder access'), findsOneWidget);
    });

    testWidgets('a picked folder is shown and can be forgotten', (
      tester,
    ) async {
      saf
        ..pickResult = pickedDir(pickedTreeUri, name: 'Scans')
        ..permissions = [grantFor(persistedTreeUri)];
      await pump(tester);

      await tester.tap(find.text('Download folder'));
      await tester.pumpAndSettle();
      expect(find.text('Scans'), findsOneWidget);
      expect(await _storage.getDownloadsUri(), pickedTreeUri);

      await tester.tap(find.text('Download folder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Forget this folder'));
      await tester.pumpAndSettle();
      expect(find.text('Ask each time'), findsOneWidget);
      expect(await _storage.getDownloadsUri(), isNull);
      expect(saf.released, [pickedTreeUri]);
    });
  });
}
