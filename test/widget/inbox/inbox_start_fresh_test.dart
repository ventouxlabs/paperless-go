// "Start fresh" hides what is in the inbox now, in this app only: it must ask
// the server for the right documents, and never change any of them.

import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart' show ResponseBody;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/constants.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/features/inbox/inbox_notifier.dart';
import 'package:paperless_go/features/inbox/inbox_screen.dart';
import 'package:paperless_go/features/inbox/inbox_start.dart';

import '../../helpers/screen_harness.dart';

const _server = 'https://paperless.test';
const _other = 'https://other.test';
final _firstAdded = DateTime.utc(2026, 1, 1, 8, 0, 0, 0, 123);

class _BrokenStorage extends SecureStorageService {
  @override
  Future<String?> getInboxStarts() async => null;

  @override
  Future<void> saveInboxStarts(String json) async =>
      throw Exception('keystore');
}

class _UnreadableStorage extends SecureStorageService {
  @override
  Future<String?> getInboxStarts() async => throw Exception('keystore');
}

class _FlakyStorage extends SecureStorageService {
  var _failures = 1;

  @override
  Future<void> saveInboxStarts(String json) =>
      _failures-- > 0 ? throw StateError('bug') : super.saveInboxStarts(json);
}

class _Session extends AuthState {
  String _first = _server;

  @override
  Future<AuthStatus> build() async => _on(_first);

  static AuthStatus _on(String url) =>
      AuthStatus.authenticated(serverUrl: url, token: 'test-token');

  void switchTo(String url) => state = AsyncData(_on(url));

  void signOut() => state = const AsyncData(AuthStatus.unauthenticated());
}

void main() {
  late FakeServer server;
  late AppDatabase database;
  late List<({int id, DateTime added})> inbox;

  /// Document [i] was added [i] minutes after the first; its own date runs the
  /// other way, so sorting by the wrong one shows.
  void fill(int count) => inbox = [
    for (var i = 1; i <= count; i++)
      (id: i, added: _firstAdded.add(Duration(minutes: i))),
  ];

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    database = memoryDatabase();
    server = FakeServer();
    server.replies['GET api/documents/'] = (request) {
      final after = request.query['added__gt'] as String?;
      final size = request.query['page_size'] as int;
      final number = request.query['page'] as int;
      final matching = [
        for (final d in inbox)
          if (after == null || d.added.isAfter(DateTime.parse(after))) d,
      ];
      if (request.query['ordering'] == '-added') {
        matching.sort((a, b) => b.added.compareTo(a.added));
      }
      return jsonReply({
        'count': matching.length,
        'next': matching.length > number * size ? 'more' : null,
        'previous': null,
        'results': [
          for (final d in matching.skip((number - 1) * size).take(size))
            {
              'id': d.id,
              'title': 'Letter ${d.id}',
              'added': d.added.toIso8601String(),
            },
        ],
      });
    };
  });

  tearDown(() => database.close());

  Future<ProviderContainer> open(
    WidgetTester tester, {
    List<Override> overrides = const [],
    Size size = const Size(600, 1000),
    Locale locale = const Locale('en'),
  }) async {
    await pumpScreen(
      tester,
      const InboxScreen(),
      overrides: [...serverOverrides(server, database), ...overrides],
      size: size,
      locale: locale,
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(InboxScreen)));
  }

  Future<void> choose(WidgetTester tester, String item) async {
    await tester.tap(find.byType(PopupMenuButton<VoidCallback>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item).last);
    await tester.pumpAndSettle();
  }

  /// Reloads [provider] and waits until the inbox has asked the server again.
  Future<void> reload(
    WidgetTester tester,
    ProviderContainer container,
    ProviderOrFamily provider,
  ) async {
    final before = server.sent('GET', 'api/documents/').length;
    container.invalidate(provider);
    await pumpUntil(
      tester,
      () =>
          server.sent('GET', 'api/documents/').length > before &&
          !container.read(inboxNotifierProvider).isLoading,
      reason: 'the inbox to reload',
    );
    await tester.pumpAndSettle();
  }

  Future<Object?> stored() async {
    final json = await const FlutterSecureStorage().read(
      key: StorageKeys.inboxStarts,
    );
    return json == null ? null : jsonDecode(json);
  }

  testWidgets('lists the newest added first, without offering for a few', (
    tester,
  ) async {
    fill(3);
    await open(tester);
    expect(find.text('Letter 3'), findsOneWidget);
    expect(find.text('A lot to sort?'), findsNothing);
    expect(find.text('3 to sort'), findsOneWidget);
    expect(find.text('Show all documents'), findsNothing);
  });

  testWidgets('hides what is there, keeps what comes later, and can be undone', (
    tester,
  ) async {
    fill(3);
    final container = await open(tester);
    await choose(tester, 'Start fresh');

    expect(find.text('Nothing to sort'), findsOneWidget);
    expect(find.text('3 older documents hidden'), findsOneWidget);

    // One microsecond later is still new.
    inbox.add((
      id: 9,
      added: inbox.last.added.add(const Duration(microseconds: 1)),
    ));
    await reload(tester, container, inboxNotifierProvider);
    expect(find.text('Letter 9'), findsOneWidget);
    expect(find.text('1 to sort · 3 older documents hidden'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('4 to sort'), findsOneWidget);
    expect(find.textContaining('older'), findsNothing);
    expect(await stored(), isEmpty);
    expect(server.requests.every((r) => r.method == 'GET'), isTrue);
  });

  testWidgets('a document that arrived since the list loaded stays visible', (
    tester,
  ) async {
    fill(3);
    await open(tester);
    inbox.add((id: 4, added: _firstAdded.add(const Duration(minutes: 4))));
    await choose(tester, 'Start fresh');
    expect(find.text('Letter 4'), findsOneWidget);
    expect(find.text('1 to sort · 3 older documents hidden'), findsOneWidget);
  });

  testWidgets('a very full inbox offers once to start fresh', (tester) async {
    fill(InboxNotifier.offerAbove + 1);
    final container = await open(tester);
    expect(find.text('A lot to sort?'), findsOneWidget);
    expect(find.textContaining('Letter'), findsNothing);

    await tester.tap(find.text('Show all documents'));
    await tester.pumpAndSettle();
    expect(find.text('Letter 51'), findsOneWidget);

    await reload(tester, container, inboxStartProvider);
    expect(find.text('A lot to sort?'), findsNothing);
    expect(await stored(), {_server: 'all'});
  });

  testWidgets('accepting the offer survives a restart, for this server only', (
    tester,
  ) async {
    fill(InboxNotifier.offerAbove + 1);
    final container = await open(tester);
    await tester.tap(find.text('Start fresh'));
    await tester.pumpAndSettle();
    expect(find.text('51 older documents hidden'), findsOneWidget);
    await reload(tester, container, inboxStartProvider);
    expect(find.text('51 older documents hidden'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await open(
      tester,
      overrides: [
        authStateProvider.overrideWith(() => _Session().._first = _other),
      ],
    );
    expect(find.text('A lot to sort?'), findsOneWidget);
  });

  testWidgets('further pages keep to the same start', (tester) async {
    fill(3);
    final container = await open(tester);
    await choose(tester, 'Start fresh');
    final last = inbox.last.added;
    inbox.addAll([
      for (var i = 1; i <= 30; i++)
        (id: 100 + i, added: last.add(Duration(minutes: i))),
    ]);
    await reload(tester, container, inboxNotifierProvider);
    unawaited(container.read(inboxNotifierProvider.notifier).loadMore());
    await pumpUntil(
      tester,
      () => !container.read(inboxNotifierProvider).requireValue.isLoadingMore,
      reason: 'the next page',
    );
    final ids = container
        .read(inboxNotifierProvider)
        .requireValue
        .documents
        .map((d) => d.id);
    expect(ids, [for (var i = 30; i > 0; i--) 100 + i]);
  });

  testWidgets('the older documents can be shown again', (tester) async {
    fill(3);
    await open(tester);
    await choose(tester, 'Start fresh');
    await tester.tap(find.text('Show all documents'));
    await tester.pumpAndSettle();
    expect(find.text('3 to sort'), findsOneWidget);
    expect(find.textContaining('older'), findsNothing);
  });

  testWidgets('without a count, the line still says documents are hidden', (
    tester,
  ) async {
    fill(3);
    final reply = server.replies['GET api/documents/']!;
    server.replies['GET api/documents/'] = (request) =>
        request.query['page_size'] == 1
        ? jsonReply({'detail': 'busy'}, status: 503)
        : reply(request);
    await open(tester);
    await choose(tester, 'Start fresh');
    expect(find.text('Older documents hidden'), findsOneWidget);
    expect(find.text('Nothing to sort'), findsOneWidget);
  });

  testWidgets('a choice that cannot be saved changes nothing', (tester) async {
    fill(3);
    await open(
      tester,
      overrides: [
        secureStorageProvider.overrideWithValue(_BrokenStorage()),
      ],
    );
    await choose(tester, 'Start fresh');
    expect(find.text('This choice could not be saved'), findsOneWidget);
    expect(find.text('Letter 3'), findsOneWidget);
  });

  testWidgets('storage that cannot be read or is damaged shows everything', (
    tester,
  ) async {
    fill(3);
    await open(
      tester,
      overrides: [
        secureStorageProvider.overrideWithValue(_UnreadableStorage()),
      ],
    );
    expect(find.text('3 to sort'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    FlutterSecureStorage.setMockInitialValues({StorageKeys.inboxStarts: '{'});
    await open(tester);
    await choose(tester, 'Start fresh');
    expect(find.text('3 older documents hidden'), findsOneWidget);
  });

  testWidgets('a count that never comes does not keep the list back', (
    tester,
  ) async {
    fill(3);
    FlutterSecureStorage.setMockInitialValues({
      StorageKeys.inboxStarts: jsonEncode({
        _server: _firstAdded.toIso8601String(),
      }),
    });
    final reply = server.replies['GET api/documents/']!;
    server.replies['GET api/documents/'] = (request) =>
        request.query['page_size'] == 1
        ? Completer<ResponseBody>().future
        : reply(request);
    await open(tester);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Letter 3'), findsOneWidget);
    expect(find.text('3 to sort · Older documents hidden'), findsOneWidget);
  });

  testWidgets('a screen reader announces the heading as a button', (
    tester,
  ) async {
    fill(3);
    await open(tester);
    expect(
      tester.getSemantics(find.text('Inbox')),
      isSemantics(
        label: 'Inbox\n3 to sort',
        isButton: true,
        hasTapAction: true,
      ),
    );
  });

  testWidgets('the heading takes no more room than without the menu', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    FlutterSecureStorage.setMockInitialValues({
      StorageKeys.inboxStarts: jsonEncode({
        _server: _firstAdded.toIso8601String(),
      }),
    });
    fill(3);
    inbox.add((id: 0, added: DateTime.utc(2025)));
    await open(tester, size: const Size(1200, 1000));
    final count = tester.getSize(
      find.text('3 to sort · 1 older document hidden'),
    );
    expect(find.byType(IconButton), findsNWidgets(2));
    tester.view.physicalSize = const Size(400, 1000);
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.text('3 to sort · 1 older document hidden')).height,
      count.height,
    );
  });

  testWidgets('only the message about the last choice is shown', (
    tester,
  ) async {
    fill(3);
    await open(tester);
    await choose(tester, 'Start fresh');
    await tester.tap(find.text('Show all documents'));
    await tester.pumpAndSettle();
    expect(find.text('Showing all documents'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  group('after switching servers', () {
    const others = {_other: '2026-01-01T07:00:00.000Z'};

    Future<ProviderContainer> openWithOther(WidgetTester tester) {
      FlutterSecureStorage.setMockInitialValues({
        StorageKeys.inboxStarts: jsonEncode(others),
      });
      return open(
        tester,
        overrides: [authStateProvider.overrideWith(_Session.new)],
      );
    }

    void switchServer(ProviderContainer container) =>
        (container.read(authStateProvider.notifier) as _Session).switchTo(
          _other,
        );

    testWidgets('undo is for the server where the choice was made', (
      tester,
    ) async {
      fill(3);
      final container = await openWithOther(tester);
      await choose(tester, 'Start fresh');
      expect((await stored() as Map).keys, {_server, _other});
      switchServer(container);
      await tester.pump();
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(await stored(), others);
      expect(
        container.read(inboxStartProvider).requireValue.since,
        DateTime.parse(others[_other]!),
      );
    });

    for (final signOut in [false, true]) {
      testWidgets('undo from another screen, after '
          '${signOut ? 'signing out' : 'switching'}', (tester) async {
        fill(3);
        final container = await openWithOther(tester);
        await choose(tester, 'Start fresh');
        final before = await stored();
        unawaited(
          Navigator.of(tester.element(find.byType(InboxScreen))).pushReplacement(
            MaterialPageRoute<void>(builder: (_) => const Scaffold()),
          ),
        );
        await tester.pumpAndSettle();
        final session = container.read(authStateProvider.notifier) as _Session;
        signOut ? session.signOut() : session.switchTo(_other);
        await tester.pump();
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(await stored(), signOut ? before : others);
      });
    }

    testWidgets('a save that breaks does not block the next', (tester) async {
      fill(3);
      final container = await open(
        tester,
        overrides: [secureStorageProvider.overrideWithValue(_FlakyStorage())],
      );
      final starts = container.read(inboxStartProvider.notifier);
      const all = InboxStart(serverUrl: _server, answered: true);
      final first = expectLater(starts.set(all), throwsStateError);
      final second = starts.set(all);
      await tester.pumpAndSettle();
      await first;
      expect(await second, isTrue);
    });

    testWidgets('saves for two servers at once are both kept', (tester) async {
      fill(3);
      final container = await openWithOther(tester);
      final starts = container.read(inboxStartProvider.notifier);
      final both = Future.wait([
        for (final url in [_server, _other])
          starts.set(InboxStart(serverUrl: url, answered: true)),
      ]);
      await tester.pumpAndSettle();
      expect(await both, [true, true]);
      expect(await stored(), {_server: 'all', _other: 'all'});
    });

    testWidgets("a server that fails to load gets no choice from the last one's"
        ' documents', (tester) async {
      fill(3);
      final container = await openWithOther(tester);
      server.on('GET api/documents/', {'detail': 'down'}, status: 503);
      switchServer(container);
      await pumpUntil(
        tester,
        () => container.read(inboxNotifierProvider).hasError,
      );
      await tester.pumpAndSettle();
      expect(find.byType(PopupMenuButton<VoidCallback>), findsNothing);
      expect((await stored() as Map)[_other], others[_other]);
    });
  });

  for (final (size, scale) in [
    (const Size(360, 640), 1.3),
    (const Size(360, 640), 1.5),
    (const Size(640, 360), 1.0),
  ]) {
    testWidgets('an empty inbox with older documents fits $size in French at '
        '$scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      FlutterSecureStorage.setMockInitialValues({
        StorageKeys.inboxStarts: jsonEncode({_server: '2027-01-01T00:00:00Z'}),
      });
      fill(312);
      await open(tester, size: size, locale: const Locale('fr'));
      expect(
        find.text('312 anciens masqués'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Afficher tous les documents'));
    });
  }

  testWidgets('the offer fits a small screen with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    fill(InboxNotifier.offerAbove + 1);
    await open(tester, size: const Size(320, 480));
    await tester.scrollUntilVisible(
      find.text('Show all documents'),
      50,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);
  });
}
