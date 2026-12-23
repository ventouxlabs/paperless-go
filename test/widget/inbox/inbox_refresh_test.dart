// The inbox looks for new documents on return to the app and on a pull, and
// never swaps the card someone is about to act on.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/auth/auth_provider.dart';
import 'package:paperless_go/core/constants.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/database/database_provider.dart';
import 'package:paperless_go/features/inbox/inbox_notifier.dart';
import 'package:paperless_go/features/inbox/inbox_screen.dart';

import '../../helpers/screen_harness.dart';

class _Switching extends AuthState {
  @override
  Future<AuthStatus> build() async => const AuthStatus.authenticated(
    serverUrl: 'https://paperless.test',
    token: 'test-token',
  );

  void toOther() => state = const AsyncData(
    AuthStatus.authenticated(
      serverUrl: 'https://other.test',
      token: 'test-token',
    ),
  );
}

void main() {
  late FakeServer server;
  late AppDatabase database;

  /// Ids in the inbox, the newest first.
  late List<int> inbox;

  /// Holds back the next answers until completed.
  Completer<void>? hold;
  late bool offline;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    database = memoryDatabase();
    hold = null;
    offline = false;
    server = FakeServer();
    server.replies['GET api/documents/'] = (_) async {
      final ids = [...inbox];
      await hold?.future;
      if (offline) return jsonReply({'detail': 'busy'}, status: 503);
      return jsonReply(page([
        for (final id in ids)
          {
            'id': id,
            'title': 'Letter $id',
            'tags': [1],
            'added': DateTime.utc(2026).add(Duration(days: id)).toIso8601String(),
          },
      ]));
    };
    server.replies['GET api/tags/'] = (_) => jsonReply(page([
          {...named(1, 'Inbox'), 'is_inbox_tag': true},
        ]));
  });

  tearDown(() => database.close());

  int asked() => server.sent('GET', 'api/documents/').length;

  Future<ProviderContainer> open(WidgetTester tester) async {
    await pumpScreen(tester, const InboxScreen(),
        overrides: serverOverrides(server, database));
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(InboxScreen)));
  }

  void leaveAndReturn(WidgetTester tester) {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  Future<void> pull(WidgetTester tester, Finder from) async {
    await tester.fling(from, const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
  }

  /// Each step ends with the held answer delivered.
  Future<void> release(WidgetTester tester) async {
    hold!.complete();
    hold = null;
    await tester.pumpAndSettle();
  }

  testWidgets('an empty inbox shows a new document on return', (tester) async {
    inbox = [];
    await open(tester);
    expect(find.text('Nothing to sort'), findsOneWidget);
    inbox = [1];
    leaveAndReturn(tester);
    await tester.pumpAndSettle();
    expect(find.text('Letter 1'), findsOneWidget);
    expect(find.text('1 to sort'), findsOneWidget);
  });

  testWidgets('a dialog over the app is not a return', (tester) async {
    inbox = [];
    await open(tester);
    final before = asked();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(asked(), before);
  });

  testWidgets('on return the card on top stays, new ones come behind it', (
    tester,
  ) async {
    inbox = [2, 1];
    final container = await open(tester);
    inbox = [3, 2, 1];
    leaveAndReturn(tester);
    await tester.pumpAndSettle();
    expect(find.text('3 to sort'), findsOneWidget);
    final ids = container.read(inboxNotifierProvider).requireValue.documents
        .map((d) => d.id);
    expect(ids, [2, 3, 1]);
  });

  testWidgets('a failure on return keeps the cards and says nothing', (
    tester,
  ) async {
    inbox = [1];
    await open(tester);
    offline = true;
    final before = asked();
    leaveAndReturn(tester);
    await tester.pumpAndSettle();
    expect(asked(), greaterThan(before));
    expect(find.text('Letter 1'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('pulling an empty inbox down finds new documents', (
    tester,
  ) async {
    inbox = [];
    await open(tester);
    inbox = [1];
    await pull(tester, find.text('Nothing to sort'));
    expect(find.text('Letter 1'), findsOneWidget);
  });

  testWidgets('pulling the cards down puts the newest on top', (tester) async {
    inbox = [1];
    await open(tester);
    inbox = [2, 1];
    await pull(tester, find.text('Letter 1'));
    expect(find.text('2 to sort'), findsOneWidget);
    expect(find.text('Letter 2').hitTestable(), findsOneWidget);
    expect(find.text('Letter 1').hitTestable(), findsNothing);
    expect(server.requests.every((r) => r.method == 'GET'), isTrue);
  });

  testWidgets('a failed pull keeps the cards and says so', (tester) async {
    inbox = [1];
    await open(tester);
    offline = true;
    await pull(tester, find.text('Letter 1'));
    expect(find.text('Letter 1'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('a swipe never files a card that arrived during it', (
    tester,
  ) async {
    inbox = [1];
    await open(tester);
    hold = Completer();
    leaveAndReturn(tester);
    // The first card was sorted elsewhere, so it cannot stay on top.
    inbox = [2];
    await tester.pump();
    final buttonAt = tester.getCenter(find.byType(FilledButton)).dx;
    final finger = await tester.startGesture(
      tester.getCenter(find.text('Letter 1')),
    );
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(const Offset(30, 0));
      await tester.pump();
    }
    await release(tester);
    // It is in place, not where the last one was dragged to.
    expect(tester.getCenter(find.byType(FilledButton)).dx, buttonAt);
    await finger.up();
    await tester.pumpAndSettle();
    expect(server.requests.every((r) => r.method == 'GET'), isTrue);
    expect(find.text('Letter 2'), findsOneWidget);

    // The next swipe files it.
    await tester.fling(find.text('Letter 2'), const Offset(400, 0), 1000);
    await tester.pumpAndSettle();
    expect(server.sent('PATCH', 'api/documents/2/'), hasLength(1));
  });

  for (final button in ['Accept', 'Edit', 'Details']) {
    testWidgets('a press on $button does nothing to a card that arrived', (
      tester,
    ) async {
      inbox = [1];
      await open(tester);
      hold = Completer();
      final before = asked();
      leaveAndReturn(tester);
      inbox = [2];
      await pumpUntil(tester, () => asked() > before, reason: 'the refresh');
      hold!.complete();
      hold = null;
      final finger = await tester.startGesture(
        tester.getCenter(find.text(button)),
      );
      await pumpUntilFound(tester, find.text('Letter 2'));
      await finger.up();
      await tester.pumpAndSettle();
      expect(server.requests.every((r) => r.method == 'GET'), isTrue);
      expect(find.text('Save'), findsNothing);
      expect(find.text('Letter 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final more in [false, true]) {
    testWidgets(
      'after a server switch, a late ${more ? 'next page' : 'refresh'} '
      'of the last server is ignored',
      (tester) async {
        final other = FakeServer();
        final answer = Completer<void>();
        other.replies['GET api/documents/'] = (_) async {
          await answer.future;
          return jsonReply(page([
            {'id': 9, 'title': 'Letter 9'},
          ]));
        };
        final current = StateProvider((_) => server);
        inbox = [for (var i = 30; i > 0; i--) i];
        final reply = server.replies['GET api/documents/']!;
        server.replies['GET api/documents/'] = (request) async =>
            jsonReply({
              ...jsonDecode(
                await utf8.decodeStream(
                  (await reply(request)).stream.cast<List<int>>(),
                ),
              ) as Map<String, dynamic>,
              'next': 'more',
            });
        await pumpScreen(
          tester,
          const InboxScreen(),
          overrides: [
            ...serverOverrides(server, database).skip(1),
            paperlessApiProvider.overrideWith((ref) => ref.watch(current).api),
          ],
        );
        await tester.pumpAndSettle();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(InboxScreen)),
        );
        final late = hold = Completer();
        final before = asked();
        if (more) {
          unawaited(container.read(inboxNotifierProvider.notifier).loadMore());
        } else {
          leaveAndReturn(tester);
        }
        await pumpUntil(tester, () => asked() > before, reason: 'the request');
        container.read(current.notifier).state = other;
        await pumpUntil(
          tester,
          () => other.requests.isNotEmpty,
          reason: 'the other server',
        );
        late.complete();
        for (var i = 0; i < 20; i++) {
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(container.read(inboxNotifierProvider).isLoading, isTrue);
        expect(find.textContaining('Letter'), findsNothing);
        answer.complete();
        await pumpUntilFound(tester, find.text('Letter 9'));
        await tester.pumpAndSettle();
      },
    );
  }

  testWidgets('a document filed during a refresh does not come back', (
    tester,
  ) async {
    inbox = [2, 1];
    final container = await open(tester);
    server.on('PATCH api/documents/2/', {'id': 2, 'title': 'Letter 2'});
    final answer = hold = Completer();
    final before = asked();
    leaveAndReturn(tester);
    await pumpUntil(tester, () => asked() > before, reason: 'the refresh');
    hold = null;
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(server.sent('PATCH', 'api/documents/2/'), hasLength(1));
    answer.complete();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    final state = container.read(inboxNotifierProvider).requireValue;
    expect(state.documents.map((d) => d.id), [1]);
    expect(state.totalCount, 1);
  });

  testWidgets('a return while the inbox is loading asks nothing more', (
    tester,
  ) async {
    inbox = [1];
    final container = await open(tester);
    hold = Completer();
    final before = asked();
    container.invalidate(inboxNotifierProvider);
    await pumpUntil(tester, () => asked() > before, reason: 'the reload');
    leaveAndReturn(tester);
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(asked(), before + 1);
    await release(tester);
    expect(find.text('Letter 1'), findsOneWidget);
  });

  testWidgets('a return after a failed load tries again', (tester) async {
    inbox = [1];
    offline = true;
    await open(tester);
    expect(find.text('Letter 1'), findsNothing);
    offline = false;
    leaveAndReturn(tester);
    await tester.pumpAndSettle();
    expect(find.text('Letter 1'), findsOneWidget);
  });

  for (final works in [true, false]) {
    testWidgets(
      'the next card is in place when filing ${works ? 'works' : 'fails'} '
      'before the last one has flown off',
      (tester) async {
        inbox = [2, 1];
        final container = await open(tester);
        final at = tester.getCenter(find.byType(FilledButton));
        server.on('PATCH api/documents/2/', {
          'id': 2,
          'title': 'Letter 2',
        }, status: works ? 200 : 500);
        await tester.tap(find.text('Accept'));
        // Only real time passes, so the card is still on its way.
        for (var i = 0; i < 20; i++) {
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pump(const Duration(milliseconds: 1));
        }
        await tester.pump(const Duration(seconds: 1));
        expect(
          container.read(inboxNotifierProvider).requireValue.documents.length,
          works ? 1 : 2,
        );
        expect(tester.getCenter(find.byType(FilledButton)), at);
      },
    );
  }

  testWidgets('a document filed while a page loads does not stop the pages', (
    tester,
  ) async {
    inbox = [for (var i = 25; i > 0; i--) i];
    final container = await open(tester);
    final notifier = container.read(inboxNotifierProvider.notifier);
    InboxState state() => container.read(inboxNotifierProvider).requireValue;
    server.on('PATCH api/documents/25/', {'id': 25, 'title': 'Letter 25'});
    final reply = server.replies['GET api/documents/']!;
    final late = Completer<void>();
    var pages = 0;
    server.replies['GET api/documents/'] = (request) async {
      if (request.query['page'] == 1) {
        return jsonReply({...page([for (final id in inbox) {'id': id, 'title': 'Letter $id'}]), 'next': 'more'});
      }
      if (pages++ == 0) await late.future;
      return reply(request);
    };
    await tester.runAsync(notifier.refresh);
    await tester.pump();
    unawaited(notifier.loadMore());
    await pumpUntil(tester, () => pages == 1, reason: 'the page');
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    late.complete();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(state().isLoadingMore, isFalse);
    unawaited(notifier.loadMore());
    await pumpUntil(tester, () => pages == 2, reason: 'another try');
    await tester.pumpAndSettle();
  });

  testWidgets('a document filed during a server switch does not bring back '
      'the last server', (tester) async {
    final other = FakeServer();
    final answer = Completer<void>();
    other.replies['GET api/documents/'] = (_) async {
      await answer.future;
      return jsonReply(page([
        {'id': 9, 'title': 'Letter 9'},
      ]));
    };
    final filed = Completer<void>();
    server.replies['PATCH api/documents/2/'] = (_) async {
      await filed.future;
      return jsonReply({'id': 2, 'title': 'Letter 2'});
    };
    final current = StateProvider((_) => server);
    inbox = [2, 1];
    await pumpScreen(
      tester,
      const InboxScreen(),
      overrides: [
        ...serverOverrides(server, database).skip(1),
        paperlessApiProvider.overrideWith((ref) => ref.watch(current).api),
      ],
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(InboxScreen)),
    );
    await tester.tap(find.text('Accept'));
    await pumpUntil(
      tester,
      () => server.sent('PATCH', 'api/documents/2/').isNotEmpty,
      reason: 'the filing',
    );
    container.read(current.notifier).state = other;
    await pumpUntil(
      tester,
      () => other.sent('GET', 'api/documents/').isNotEmpty,
      reason: 'the other server',
    );
    filed.complete();
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(container.read(inboxNotifierProvider).isLoading, isTrue);
    expect(find.text('Letter 1'), findsNothing);
    answer.complete();
    await pumpUntilFound(tester, find.text('Letter 9'));
    await tester.pumpAndSettle();
  });

  group('after a switch to a server that fails to load', () {
    late FakeServer other;
    late bool otherWorks;

    Future<ProviderContainer> openBoth(
      WidgetTester tester,
      StateProvider<FakeServer> current,
    ) async {
      otherWorks = false;
      other = FakeServer();
      other.replies['GET api/documents/'] = (request) => otherWorks
          ? jsonReply(page([
              // Only what the start asked for, as the server would.
              for (final id in request.query.containsKey('added__gt')
                  ? [70]
                  : [70, 30])
                {'id': id, 'title': 'Letter $id'},
            ]))
          : jsonReply({'detail': 'down'}, status: 503);
      await pumpScreen(
        tester,
        const InboxScreen(),
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          authStateProvider.overrideWith(_Switching.new),
          paperlessApiProvider.overrideWith((ref) => ref.watch(current).api),
        ],
      );
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(tester.element(find.byType(InboxScreen)));
    }

    void switchOver(ProviderContainer c, StateProvider<FakeServer> current) {
      (c.read(authStateProvider.notifier) as _Switching).toOther();
      c.read(current.notifier).state = other;
    }

    testWidgets('a return loads all of it, not from the last one\'s start', (
      tester,
    ) async {
      FlutterSecureStorage.setMockInitialValues({
        StorageKeys.inboxStarts: jsonEncode({
          'https://paperless.test': '2026-01-01T00:00:00.000Z',
        }),
      });
      final current = StateProvider((_) => server);
      inbox = [2, 1];
      final container = await openBoth(tester, current);
      switchOver(container, current);
      await tester.pumpAndSettle();
      expect(find.textContaining('Letter'), findsNothing);
      otherWorks = true;
      leaveAndReturn(tester);
      await tester.pumpAndSettle();
      expect(find.text('2 to sort'), findsOneWidget);
      expect(find.text('Letter 70'), findsOneWidget);
    });

    testWidgets('a late refresh of the last one is ignored', (tester) async {
      final current = StateProvider((_) => server);
      inbox = [2, 1];
      final container = await openBoth(tester, current);
      final late = hold = Completer();
      final before = asked();
      leaveAndReturn(tester);
      await pumpUntil(tester, () => asked() > before, reason: 'the refresh');
      switchOver(container, current);
      await tester.pumpAndSettle();
      late.complete();
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.textContaining('Letter'), findsNothing);
    });

    testWidgets('a late filing on the last one is ignored', (tester) async {
      final current = StateProvider((_) => server);
      inbox = [2, 1];
      final filed = Completer<void>();
      server.replies['PATCH api/documents/2/'] = (_) async {
        await filed.future;
        return jsonReply({'id': 2, 'title': 'Letter 2'});
      };
      final container = await openBoth(tester, current);
      await tester.tap(find.text('Accept'));
      await pumpUntil(
        tester,
        () => server.sent('PATCH', 'api/documents/2/').isNotEmpty,
        reason: 'the filing',
      );
      switchOver(container, current);
      await tester.pumpAndSettle();
      filed.complete();
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.textContaining('Letter'), findsNothing);
    });
  });

  testWidgets('a document filed while its own server reloads goes at once', (
    tester,
  ) async {
    inbox = [2, 1];
    final container = await open(tester);
    server.on('PATCH api/documents/2/', {'id': 2, 'title': 'Letter 2'});
    final late = hold = Completer();
    final before = asked();
    container.invalidate(inboxNotifierProvider);
    await pumpUntil(tester, () => asked() > before, reason: 'the reload');
    await tester.tap(find.text('Accept'));
    await pumpUntil(
      tester,
      () => server.sent('PATCH', 'api/documents/2/').isNotEmpty,
      reason: 'the filing',
    );
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('Letter 2'), findsNothing);
    expect(find.text('1 to sort'), findsOneWidget);
    late.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('leaving the screen during a refresh is harmless', (
    tester,
  ) async {
    inbox = [1];
    await open(tester);
    hold = Completer();
    final before = asked();
    leaveAndReturn(tester);
    await pumpUntil(tester, () => asked() > before, reason: 'the refresh');
    GoRouter.of(tester.element(find.byType(InboxScreen))).go('/');
    await tester.pumpAndSettle();
    expect(find.text('root page'), findsOneWidget);
    await release(tester);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
