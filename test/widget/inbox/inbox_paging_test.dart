// Sorting shows every document in the inbox exactly once, and what is done to a
// document happens on the server it is on.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/services/biometric_service.dart';
import 'package:paperless_go/core/services/document_lock_service.dart';
import 'package:paperless_go/features/inbox/inbox_notifier.dart';
import 'package:paperless_go/features/inbox/inbox_screen.dart';

import '../../helpers/screen_harness.dart';

class _Unlocks extends BiometricService {
  @override
  Future<bool> authenticate({String reason = ''}) async => true;
}

/// Keeps an inbox as Paperless does: what loses its inbox tag leaves the list,
/// and every later page moves up.
class _Paperless extends FakeServer {
  _Paperless(Iterable<int> ids, {super.url, this.maxPage = 25}) {
    ids.forEach(add);
    replies['GET api/tags/'] = (_) => jsonReply(
      page([
        {...named(1, 'Inbox'), 'is_inbox_tag': true},
        named(2, 'Bills'),
      ]),
    );
    replies['GET api/documents/'] = (request) async {
      final size = (request.query['page_size'] as int).clamp(1, maxPage);
      final skip = ((request.query['page'] as int) - 1) * size;
      final ids = inbox;
      final body = {
        'count': ids.length,
        'next': ids.length > skip + size ? 'more' : null,
        'previous': null,
        'results': [for (final id in ids.skip(skip).take(size)) _json(id)],
      };
      // The answer is as of now, however late it arrives.
      await hold?.future;
      return failing ? jsonReply({'detail': 'down'}, status: 503) : jsonReply(body);
    };
  }

  final int maxPage;
  final tags = <int, List<int>>{};

  /// Holds back list answers until completed.
  Completer<void>? hold;

  /// Holds back answers to a filing, which has already taken effect.
  Completer<void>? holdFiling;
  bool failing = false;

  List<int> get inbox => [
    for (final e in tags.entries)
      if (e.value.contains(1)) e.key,
  ]..sort((a, b) => b.compareTo(a));

  /// A higher id was added later.
  void add(int id) {
    tags[id] = [1];
    replies['PATCH api/documents/$id/'] = (request) async {
      final sent = (request.data! as Map)['tags'] as List?;
      if (sent != null) tags[id] = sent.cast<int>();
      await holdFiling?.future;
      return jsonReply(_json(id));
    };
  }

  Map<String, dynamic> _json(int id) => {
    'id': id,
    'title': 'Letter $id',
    'tags': tags[id],
    'added': DateTime.utc(2026).add(Duration(hours: id)).toIso8601String(),
  };

  int get lists => sent('GET', 'api/documents/').length;

  Iterable<SentRequest> get writes => requests.where((r) => r.method != 'GET');
}

void main() {
  late AppDatabase database;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    database = memoryDatabase();
  });

  tearDown(() => database.close());

  /// The server that is open, or null when signed out.
  late StateProvider<_Paperless?> current;

  Future<ProviderContainer> open(
    WidgetTester tester,
    _Paperless server, {
    List<Override> overrides = const [],
  }) async {
    current = StateProvider((_) => server);
    await pumpScreen(
      tester,
      const InboxScreen(),
      overrides: [
        ...serverOverrides(server, database).skip(1),
        paperlessApiProvider.overrideWith(
          (ref) =>
              ref.watch(current)?.api ??
              (throw const NotAuthenticatedException()),
        ),
        ...overrides,
      ],
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(InboxScreen)));
  }

  InboxState state(ProviderContainer c) =>
      c.read(inboxNotifierProvider).requireValue;

  List<int> ids(ProviderContainer c) => [
    for (final d in state(c).documents) d.id,
  ];

  /// Lets answers that are not held back arrive.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<int> accept(WidgetTester tester, ProviderContainer c) async {
    final id = ids(c).first;
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    return id;
  }

  /// Files whatever is on top until the inbox says there is nothing.
  Future<List<int>> sortAll(WidgetTester tester, ProviderContainer c) async {
    final filed = <int>[];
    while (find.text('Nothing to sort').evaluate().isEmpty) {
      expect(filed.length, lessThan(100), reason: 'the inbox never ends');
      expect(state(c).totalCount, c.read(current)!.inbox.length);
      filed.add(await accept(tester, c));
    }
    return filed;
  }

  for (final (count, size) in [(14, 7), (60, 25)]) {
    testWidgets('$count documents in pages of $size are all shown once', (
      tester,
    ) async {
      final server = _Paperless([
        for (var i = 1; i <= count; i++) i,
      ], maxPage: size);
      final container = await open(tester, server);
      if (state(container).offerStartFresh) {
        await tester.tap(find.text('Show all documents'));
        await tester.pumpAndSettle();
      }
      final before = server.lists;
      expect(await sortAll(tester, container), [
        for (var i = count; i > 0; i--) i,
      ]);
      expect(server.inbox, isEmpty);
      // The rest, and once to see that nothing has arrived.
      expect(server.lists - before, lessThanOrEqualTo(4));
    });
  }

  testWidgets('documents filed while a page loads are neither skipped nor '
      'shown again', (tester) async {
    final server = _Paperless([
      for (var i = 1; i <= 14; i++) i,
    ], maxPage: 7);
    final container = await open(tester, server);
    final filed = [
      await accept(tester, container),
      await accept(tester, container),
    ];
    server.hold = Completer();
    final before = server.lists;
    filed.add(await accept(tester, container)); // Four left: a page is asked for.
    await pumpUntil(tester, () => server.lists > before, reason: 'the page');
    filed
      ..add(await accept(tester, container))
      ..add(await accept(tester, container));
    expect(ids(container), [9, 8]);
    server.hold!.complete();
    server.hold = null;
    await tester.pumpAndSettle();
    // The page asked for once was used, not asked for again.
    expect(ids(container), [9, 8, 7, 6, 5]);
    expect(state(container).totalCount, 9);
    expect(server.lists, before + 1);
    filed.addAll(await sortAll(tester, container));
    expect(filed, [for (var i = 14; i > 0; i--) i]);
  });

  testWidgets('with every card filed before the page comes, it never says '
      'there is nothing', (tester) async {
    final server = _Paperless([for (var i = 1; i <= 6; i++) i], maxPage: 5);
    final container = await open(tester, server);
    server.hold = Completer();
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Accept'));
      await settle(tester);
    }
    expect(server.inbox, [1]);
    expect(find.text('Nothing to sort'), findsNothing);
    expect(find.text('All caught up'), findsNothing);
    server.hold!.complete();
    server.hold = null;
    await tester.pumpAndSettle();
    expect(find.text('Letter 1'), findsOneWidget);
    expect(find.text('1 to sort'), findsOneWidget);
    await accept(tester, container);
    expect(find.text('Nothing to sort'), findsOneWidget);
    expect(find.text('All caught up'), findsOneWidget);
  });

  testWidgets('a filing the server has done but not confirmed keeps its card '
      'and is counted once', (tester) async {
    final server = _Paperless([
      for (var i = 1; i <= 14; i++) i,
    ], maxPage: 7);
    final container = await open(tester, server);
    await accept(tester, container);
    await accept(tester, container);
    server.hold = Completer();
    await accept(tester, container);
    // The page asked for now comes while the next filing is unconfirmed.
    server.holdFiling = Completer();
    await tester.tap(find.text('Accept'));
    await pumpUntil(tester, () => !server.inbox.contains(11), reason: 'filing');
    server.hold!.complete();
    server.hold = null;
    await settle(tester);
    expect(ids(container).first, 11);
    server.holdFiling!.complete();
    server.holdFiling = null;
    await tester.pumpAndSettle();
    expect(ids(container), isNot(contains(11)));
    expect(state(container).totalCount, server.inbox.length);
    expect(await sortAll(tester, container), [for (var i = 10; i > 0; i--) i]);
  });

  testWidgets('the same when the page was asked for after it', (tester) async {
    final server = _Paperless([for (var i = 1; i <= 8; i++) i], maxPage: 5);
    final container = await open(tester, server);
    server.failing = true;
    await accept(tester, container);
    server.failing = false;
    server.holdFiling = Completer();
    await tester.tap(find.text('Accept'));
    await pumpUntil(tester, () => !server.inbox.contains(7), reason: 'filing');
    final loading = container.read(inboxNotifierProvider.notifier).loadMore();
    await settle(tester);
    await loading;
    // 7 is still counted until confirmed.
    expect(ids(container), [7, 6, 5, 4, 3, 2]);
    expect(state(container).totalCount, 7);
    server.holdFiling!.complete();
    server.holdFiling = null;
    await tester.pumpAndSettle();
    expect(state(container).totalCount, 6);
    expect(await sortAll(tester, container), [6, 5, 4, 3, 2, 1]);
  });

  testWidgets('after Undo nothing is skipped', (tester) async {
    final server = _Paperless([
      for (var i = 1; i <= 14; i++) i,
    ], maxPage: 7);
    final container = await open(tester, server);
    await accept(tester, container);
    await accept(tester, container);
    await accept(tester, container);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    // The message of the last filing is on screen, or one queued before it.
    final back = server.inbox;
    expect(back, hasLength(12));
    expect(await sortAll(tester, container), back);
  });

  testWidgets('documents that arrive meanwhile are shown too', (tester) async {
    final server = _Paperless([
      for (var i = 1; i <= 14; i++) i,
    ], maxPage: 7);
    final container = await open(tester, server);
    final filed = [
      await accept(tester, container),
      await accept(tester, container),
    ];
    // More than a page, so none of those listed are on the next one.
    for (var i = 21; i <= 30; i++) {
      server.add(i);
    }
    filed.add(await accept(tester, container));
    expect(ids(container).take(4), [11, 10, 9, 8]);
    expect(state(container).totalCount, server.inbox.length);
    filed.addAll(await sortAll(tester, container));
    expect(filed, hasLength(24));
    expect(filed.toSet(), {for (var i = 1; i <= 14; i++) i, for (var i = 21; i <= 30; i++) i});
  });

  testWidgets('one that arrives before the last is filed is shown', (
    tester,
  ) async {
    final server = _Paperless([1]);
    final container = await open(tester, server);
    server.add(2);
    await accept(tester, container);
    expect(find.text('Letter 2'), findsOneWidget);
    expect(find.text('1 to sort'), findsOneWidget);
  });

  testWidgets('one sorted elsewhere goes when more are loaded', (tester) async {
    final server = _Paperless([for (var i = 1; i <= 14; i++) i], maxPage: 7);
    final container = await open(tester, server);
    server.tags[10] = [];
    for (var i = 0; i < 3; i++) {
      await accept(tester, container);
    }
    expect(ids(container), [11, 9, 8, 7, 6, 5, 4]);
    expect(await sortAll(tester, container), [11, 9, 8, 7, 6, 5, 4, 3, 2, 1]);
  });

  testWidgets('after a refresh kept the first card on top, all are shown once',
      (tester) async {
    final server = _Paperless([
      for (var i = 1; i <= 14; i++) i,
    ], maxPage: 7);
    final container = await open(tester, server);
    server
      ..add(20)
      ..add(21);
    await tester.runAsync(
      () => container
          .read(inboxNotifierProvider.notifier)
          .refresh(keepFirst: true),
    );
    await tester.pumpAndSettle();
    expect(ids(container).take(3), [14, 21, 20]);
    expect(await sortAll(tester, container), [
      14, 21, 20, //
      for (var i = 13; i > 0; i--) i,
    ]);
  });

  testWidgets('a page that comes after a refresh is ignored', (tester) async {
    final server = _Paperless([
      for (var i = 1; i <= 14; i++) i,
    ], maxPage: 7);
    final container = await open(tester, server);
    await accept(tester, container);
    await accept(tester, container);
    final late = server.hold = Completer();
    final before = server.lists;
    await accept(tester, container);
    await pumpUntil(tester, () => server.lists > before, reason: 'the page');
    server.hold = null;
    server.add(30);
    await tester.runAsync(
      container.read(inboxNotifierProvider.notifier).refresh,
    );
    await tester.pumpAndSettle();
    final fresh = ids(container);
    late.complete();
    await settle(tester);
    expect(fresh.first, 30);
    expect(ids(container), fresh);
  });

  testWidgets('a document filed while the inbox reloads does not come back', (
    tester,
  ) async {
    final server = _Paperless([1, 2]);
    final container = await open(tester, server);
    final late = server.hold = Completer();
    final before = server.lists;
    container.invalidate(inboxNotifierProvider);
    await pumpUntil(tester, () => server.lists > before, reason: 'the reload');
    await tester.tap(find.text('Accept'));
    await settle(tester);
    late.complete();
    server.hold = null;
    await tester.pumpAndSettle();
    expect(ids(container), [1]);
    expect(find.text('1 to sort'), findsOneWidget);
  });

  testWidgets('a page that fails is not asked for over and over; with no cards '
      'left the inbox says so and can try again', (tester) async {
    final server = _Paperless([1, 2, 3, 4, 5, 6], maxPage: 5);
    final container = await open(tester, server);
    server.failing = true;
    final before = server.lists;
    await accept(tester, container);
    await settle(tester);
    expect(server.lists, before + 1);
    expect(ids(container), [5, 4, 3, 2]);
    for (var i = 0; i < 4; i++) {
      await accept(tester, container);
    }
    expect(server.lists, before + 5);
    expect(find.text('Nothing to sort'), findsNothing);
    expect(find.text('Failed to load inbox'), findsOneWidget);
    server.failing = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Letter 1'), findsOneWidget);
  });

  group('after a switch to a server with the same ids', () {
    late _Paperless home;
    late _Paperless other;

    setUp(() {
      home = _Paperless([1, 2, 3]);
      other = _Paperless([1, 2, 3], url: 'https://other.test');
    });

    const refused = 'Not changed: this document is on another server';

    void switchTo(ProviderContainer c, _Paperless? server) =>
        c.read(current.notifier).state = server;

    testWidgets('Undo changes nothing there and says so', (tester) async {
      final container = await open(tester, home);
      await accept(tester, container);
      switchTo(container, other);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(other.writes, isEmpty);
      expect(home.writes, hasLength(1));
      expect(find.text(refused), findsOneWidget);
    });

    testWidgets('and back, Undo works', (tester) async {
      final container = await open(tester, home);
      await accept(tester, container);
      switchTo(container, other);
      await tester.pumpAndSettle();
      switchTo(container, home);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(other.writes, isEmpty);
      expect(home.inbox, [3, 2, 1]);
      expect(ids(container), [3, 2, 1]);
    });

    testWidgets('Save in the edit sheet changes nothing there', (tester) async {
      final container = await open(tester, home);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      switchTo(container, other);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(other.writes, isEmpty);
      expect(home.writes, isEmpty);
      expect(find.text(refused), findsOneWidget);
    });

    testWidgets('nor does Remove from inbox', (tester) async {
      final container = await open(tester, home);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      switchTo(container, other);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove from inbox without changes'));
      await tester.pumpAndSettle();
      expect(other.writes, isEmpty);
      expect(home.writes, isEmpty);
      expect(find.text(refused), findsOneWidget);
    });

    testWidgets('a locked document being filed is not filed there', (
      tester,
    ) async {
      final tags = Completer<void>();
      final reply = home.replies['GET api/tags/']!;
      home.replies['GET api/tags/'] = (request) async {
        await tags.future;
        return reply(request);
      };
      final container = await open(
        tester,
        home,
        overrides: [
          lockedDocumentIdsProvider.overrideWith((ref) async => {1, 2, 3}),
          biometricServiceProvider.overrideWithValue(_Unlocks()),
        ],
      );
      await tester.tap(find.text('Accept'));
      await settle(tester);
      switchTo(container, other);
      await settle(tester);
      tags.complete();
      await tester.pumpAndSettle();
      expect(home.writes, isEmpty);
      expect(other.writes, isEmpty);
    });

    testWidgets('after signing out Undo changes nothing', (tester) async {
      final container = await open(tester, home);
      await accept(tester, container);
      GoRouter.of(tester.element(find.byType(InboxScreen))).go('/');
      await tester.pumpAndSettle();
      switchTo(container, null);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(home.writes, hasLength(1));
      expect(tester.takeException(), isNull);
      expect(find.text(refused), findsOneWidget);
    });
  });

  testWidgets('Undo works after leaving the inbox', (tester) async {
    final server = _Paperless([1, 2]);
    final container = await open(tester, server);
    await accept(tester, container);
    GoRouter.of(tester.element(find.byType(InboxScreen))).go('/');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(server.inbox, [2, 1]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed Undo says so', (tester) async {
    final server = _Paperless([1, 2]);
    final container = await open(tester, server);
    await accept(tester, container);
    server.on('PATCH api/documents/2/', {'detail': 'down'}, status: 500);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Failed to update'), findsOneWidget);
    expect(ids(container), [1]);
  });
}
