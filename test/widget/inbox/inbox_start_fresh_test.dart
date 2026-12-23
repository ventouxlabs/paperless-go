// "Start fresh" hides what is in the inbox now, in this app only: it must ask
// the server for the right documents, and never change any of them.

import 'dart:async';
import 'dart:convert';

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
final _firstAdded = DateTime.utc(2026, 1, 1, 8, 0, 0, 0, 123);

class _BrokenStorage extends SecureStorageService {
  @override
  Future<String?> getInboxStarts() async => null;

  @override
  Future<void> saveInboxStarts(String json) async =>
      throw Exception('keystore');
}

class _OtherServer extends AuthState {
  @override
  Future<AuthStatus> build() async => const AuthStatus.authenticated(
    serverUrl: 'https://other.test',
    token: 'test-token',
  );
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
  }) async {
    await pumpScreen(
      tester,
      const InboxScreen(),
      overrides: [...serverOverrides(server, database), ...overrides],
      size: size,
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
    expect(find.text('1 to sort'), findsOneWidget);
    expect(find.text('3 older documents hidden'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('4 to sort'), findsOneWidget);
    expect(find.textContaining('older document'), findsNothing);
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
    expect(find.text('3 older documents hidden'), findsOneWidget);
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
      overrides: [authStateProvider.overrideWith(_OtherServer.new)],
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
    expect(find.textContaining('older document'), findsNothing);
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
    expect(find.text('Older documents are hidden'), findsOneWidget);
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
