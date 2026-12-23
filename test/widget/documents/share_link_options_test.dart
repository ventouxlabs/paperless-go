// Creating a share link on the document detail screen, and how existing links'
// expiry reads.
//
// The real PaperlessApi runs against a faked server, so the assertions are on
// the request bodies actually sent. The expected dates are built from local
// times, so they hold in any time zone.
//
// Run: flutter test test/widget/documents/share_link_options_test.dart

import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/auth/server_profiles.dart';
import 'package:paperless_go/core/models/document.dart';
import 'package:paperless_go/core/models/share_link_options.dart';
import 'package:paperless_go/core/services/document_lock_service.dart';
import 'package:paperless_go/features/ai_chat/native_chat_providers.dart';
import 'package:paperless_go/features/documents/ai_edit_trail_notifier.dart';
import 'package:paperless_go/features/documents/document_detail_notifier.dart';
import 'package:paperless_go/features/documents/document_detail_screen.dart';
import 'package:paperless_go/features/documents/share_link_dialog.dart';

import '../../helpers/fake_thumbnail_cache.dart';
import '../../helpers/localized_app.dart';
import '../../helpers/screen_harness.dart';

const _links = 'api/share_links/';
const _documentLinks = 'api/documents/7/share_links/';

class _Detail extends DocumentDetail {
  _Detail(this.doc);
  final Document doc;

  @override
  Future<Document> build(int id) async => doc;
}

class _NoTrail extends AiEditTrail {
  @override
  Future<List<AiEditEntry>> build(int documentId) async => const [];
}

class _Unlocked implements DocumentLockService {
  @override
  Future<bool> isLocked(int documentId) async => false;

  @override
  Future<Set<int>> getLockedIds() async => {};

  @override
  Future<void> lock(int documentId) async {}

  @override
  Future<void> unlock(int documentId) async {}
}

class _Profiles extends ServerProfilesNotifier {
  @override
  ServerProfilesState build() => const ServerProfilesState();
}

void main() {
  late FakeServer server;

  /// The local time the app believes it is.
  late DateTime now;

  setUp(() {
    useFakeThumbnailCache();
    server = FakeServer()
      ..on('POST $_links', {'id': 1}, status: 201)
      ..on('GET $_documentLinks', <Object>[]);
    now = DateTime(2027, 3, 13, 14, 30, 15, 250);
  });

  Future<void> pumpDetail(
    WidgetTester tester, {
    String? archivedFileName = 'report.pdf',
    Locale locale = const Locale('en'),
    Size size = const Size(600, 1000),
    DateTime Function(DateTime)? toLocal,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    final doc = Document(
      id: 7,
      title: 'Report',
      archivedFileName: archivedFileName,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          paperlessApiProvider.overrideWithValue(server.api),
          shareLinkClockProvider.overrideWithValue(() => now),
          if (toLocal != null)
            shareLinkLocalTimeProvider.overrideWithValue(toLocal),
          serverProfilesNotifierProvider.overrideWith(_Profiles.new),
          documentLockServiceProvider.overrideWithValue(_Unlocked()),
          documentDetailProvider(7).overrideWith(() => _Detail(doc)),
          documentNotesProvider(7).overrideWith(_NoNotes.new),
          aiEditTrailProvider(7).overrideWith(_NoTrail.new),
          chatAvailableProvider.overrideWithValue(false),
          tagsProvider.overrideWith((ref) async => const {}),
          correspondentsProvider.overrideWith((ref) async => const {}),
          documentTypesProvider.overrideWith((ref) async => const {}),
          storagePathsProvider.overrideWith((ref) async => const {}),
          customFieldsProvider.overrideWith((ref) async => const {}),
        ],
        child: localizedApp(
          locale: locale,
          home: const DocumentDetailScreen(documentId: 7),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openDialog(
    WidgetTester tester, {
    String add = 'Add share link',
  }) async {
    final button = find.byTooltip(add);
    await tester.scrollUntilVisible(
      button,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
  }

  Future<void> choose<T>(WidgetTester tester, String option) async {
    await tester.tap(find.byType(DropdownButtonFormField<T>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  Future<Object?> create(WidgetTester tester, {String label = 'Create'}) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    final body = server.sent('POST', _links).single.data;
    return body is String ? jsonDecode(body) : body;
  }

  String utc(DateTime local) => local.toUtc().toIso8601String();

  testWidgets('the defaults are 7 days and the archive version', (
    tester,
  ) async {
    await pumpDetail(tester);
    await openDialog(tester);
    expect(await create(tester), {
      'document': 7,
      'file_version': 'archive',
      'expiration': utc(DateTime(2027, 3, 20, 14, 30, 15, 250)),
    });
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Share link created'), findsOneWidget);
  });

  for (final (label, expiration) in [
    ('1 day', DateTime(2027, 3, 14, 14, 30, 15, 250)),
    ('7 days', DateTime(2027, 3, 20, 14, 30, 15, 250)),
    ('30 days', DateTime(2027, 4, 12, 14, 30, 15, 250)),
    ('Never', null),
  ]) {
    for (final (versionLabel, version) in [
      ('Archive', 'archive'),
      ('Original', 'original'),
    ]) {
      testWidgets('sends $label and $version', (tester) async {
        await pumpDetail(tester);
        await openDialog(tester);
        await choose<ShareLinkExpiry>(tester, label);
        await choose<ShareLinkFileVersion>(tester, versionLabel);
        expect(await create(tester), {
          'document': 7,
          'file_version': version,
          if (expiration != null) 'expiration': utc(expiration),
        });
      });
    }
  }

  testWidgets('the expiry counts from the moment of creation', (tester) async {
    await pumpDetail(tester);
    await openDialog(tester);
    now = DateTime(2027, 6, 1, 23, 59);
    expect(
      (await create(tester) as Map)['expiration'],
      utc(DateTime(2027, 6, 8, 23, 59)),
    );
  });

  testWidgets('without an archived version only the original is offered', (
    tester,
  ) async {
    await pumpDetail(tester, archivedFileName: null);
    await openDialog(tester);
    expect(
      find.text(
        'This document has no archived version, so the link shares the '
        'original file.',
      ),
      findsOneWidget,
    );
    await tester.tap(
      find.byType(DropdownButtonFormField<ShareLinkFileVersion>),
    );
    await tester.pumpAndSettle();
    expect(find.text('Archive'), findsNothing);
    await tester.tap(find.text('Original').last);
    await tester.pumpAndSettle();
    expect((await create(tester) as Map)['file_version'], 'original');
  });

  testWidgets('cancelling creates nothing', (tester) async {
    await pumpDetail(tester);
    await openDialog(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    await openDialog(tester);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    expect(server.sent('POST', _links), isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a server error shows a message', (tester) async {
    server.on('POST $_links', {
      'detail': 'Insufficient permissions.',
    }, status: 403);
    await pumpDetail(tester);
    await openDialog(tester);
    await create(tester);
    expect(find.textContaining('Failed to create link'), findsOneWidget);
    expect(find.text('Share link created'), findsNothing);
  });

  /// Serves one link per expiration, written as the server might: in UTC or
  /// with its own offset.
  void serveLinks(List<String?> expirations) =>
      server.on('GET $_documentLinks', [
        for (final (i, expiration) in expirations.indexed)
          {'id': i + 1, 'slug': 's$i', 'expiration': expiration},
      ]);

  testWidgets("lists this document's links, not every link", (tester) async {
    // What the server's unfiltered list holds: a link to another document.
    server
      ..on(
        'GET $_links',
        page([
          {'id': 9, 'slug': 'other', 'document': 8, 'expiration': null},
        ]),
      )
      ..on('GET $_documentLinks', [
        {'id': 1, 'slug': 'mine', 'expiration': null},
      ]);
    await pumpDetail(tester, size: const Size(600, 3000));
    expect(find.textContaining('/share/mine'), findsOneWidget);
    expect(find.textContaining('/share/other'), findsNothing);
    expect(server.sent('GET', _links), isEmpty);
  });

  testWidgets('a document without links says so', (tester) async {
    await pumpDetail(tester, size: const Size(600, 3000));
    expect(find.text('No share links'), findsOneWidget);
  });

  for (final (status, locale, message) in [
    (500, const Locale('en'), 'Could not load share links.'),
    (500, const Locale('fr'), 'Impossible de charger les liens de partage.'),
  ]) {
    testWidgets('a $status is not shown as no links in $locale', (
      tester,
    ) async {
      server.on('GET $_documentLinks', {'detail': 'no'}, status: status);
      await pumpDetail(tester, locale: locale, size: const Size(600, 3000));
      expect(find.text(message), findsOneWidget);
      expect(find.text('No share links'), findsNothing);
      expect(find.text('Aucun lien de partage'), findsNothing);
    });
  }

  // The server refuses the document's own list to someone who may only view
  // the document, but still lets them create links.
  for (final (locale, note) in [
    (
      const Locale('en'),
      "You can't edit this document, so share links created by others may not "
          'be listed.',
    ),
    (
      const Locale('fr'),
      'Vous ne pouvez pas modifier ce document : les liens de partage créés '
          'par d’autres personnes peuvent ne pas être affichés.',
    ),
  ]) {
    testWidgets('without edit permission your own links show in $locale', (
      tester,
    ) async {
      server
        ..on('GET $_documentLinks', {'detail': 'no'}, status: 403)
        ..on(
          'GET $_links',
          page([
            {'id': 9, 'slug': 'other', 'document': 8, 'expiration': null},
            {'id': 1, 'slug': 'mine', 'document': 7, 'expiration': null},
          ]),
        )
        ..on('DELETE ${_links}1/', null, status: 204);
      await pumpDetail(tester, locale: locale, size: const Size(600, 3000));
      expect(find.text(note), findsOneWidget);
      expect(find.textContaining('/share/mine'), findsOneWidget);
      expect(find.textContaining('/share/other'), findsNothing);
      final fallback = server.sent('GET', _links).single.query;
      expect(fallback['page_size'], 10000);
      expect(fallback['ordering'], '-created');

      final card = find.ancestor(
        of: find.textContaining('/share/mine'),
        matching: find.byType(ListTile),
      );
      server.on('GET $_links', page([]));
      await tester.tap(
        find.descendant(of: card, matching: find.byType(IconButton)),
      );
      await tester.pumpAndSettle();
      expect(server.sent('DELETE', '${_links}1/'), hasLength(1));
      expect(find.textContaining('/share/mine'), findsNothing);
      // Others may have made links, so this must not claim there are none.
      expect(find.text(note), findsOneWidget);
      expect(find.text('No share links'), findsNothing);
      expect(find.text('Aucun lien de partage'), findsNothing);
    });
  }

  testWidgets('a refusal of both lists is a load failure', (tester) async {
    server
      ..on('GET $_documentLinks', {'detail': 'no'}, status: 403)
      ..on('GET $_links', {'detail': 'no'}, status: 403);
    await pumpDetail(tester, size: const Size(600, 3000));
    expect(find.text('Could not load share links.'), findsOneWidget);
    expect(find.text('No share links'), findsNothing);
  });

  testWidgets('links appear once a reload after a failure works', (
    tester,
  ) async {
    server.on('GET $_documentLinks', {'detail': 'no'}, status: 500);
    await pumpDetail(tester);
    await openDialog(tester);
    serveLinks([null]);
    await create(tester);
    expect(find.text('Could not load share links.'), findsNothing);
    expect(find.textContaining('/share/s0'), findsOneWidget);
  });

  for (final (outcome, olderStatus) in [('list', 200), ('failure', 500)]) {
    testWidgets('an older $outcome arriving late is ignored', (tester) async {
      Map<String, Object?> link(int id) => {
        'id': id,
        'slug': 's$id',
        'expiration': null,
      };
      serveLinks([null, null, null]);
      server
        ..on('DELETE ${_links}1/', null, status: 204)
        ..on('DELETE ${_links}2/', null, status: 204);
      await pumpDetail(tester, size: const Size(600, 3000));

      // Each delete reloads; hold both reloads back.
      final reloads = <Completer<ResponseBody>>[];
      server.replies['GET $_documentLinks'] = (_) {
        reloads.add(Completer<ResponseBody>());
        return reloads.last.future;
      };
      for (final slug in ['s0', 's1']) {
        final card = find.ancestor(
          of: find.textContaining('/share/$slug'),
          matching: find.byType(ListTile),
        );
        await tester.tap(
          find.descendant(of: card, matching: find.byType(IconButton)),
        );
        await tester.pumpAndSettle();
      }
      expect(reloads, hasLength(2));

      // The second reload answers first.
      reloads[1].complete(
        jsonReply([
          {'id': 3, 'slug': 'kept', 'expiration': null},
        ]),
      );
      await tester.pumpAndSettle();
      reloads[0].complete(
        jsonReply([link(2), link(3)], status: olderStatus),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('/share/kept'), findsOneWidget);
      expect(find.textContaining('/share/s'), findsNothing);
      expect(find.text('Could not load share links.'), findsNothing);
    });
  }

  for (final (locale, retry, message) in [
    (const Locale('en'), 'Retry', 'Could not load share links.'),
    (
      const Locale('fr'),
      'Réessayer',
      'Impossible de charger les liens de partage.',
    ),
  ]) {
    testWidgets('a failed load can be retried in $locale', (tester) async {
      server.on('GET $_documentLinks', {'detail': 'no'}, status: 500);
      await pumpDetail(tester, locale: locale, size: const Size(600, 3000));
      final button = find.widgetWithText(FilledButton, retry);

      // A retry that fails too leaves the button there.
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(server.sent('GET', _documentLinks), hasLength(2));
      expect(find.text(message), findsOneWidget);

      final reply = Completer<ResponseBody>();
      server.replies['GET $_documentLinks'] = (_) => reply.future;
      await tester.tap(button);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text(message), findsNothing);
      expect(button, findsNothing);

      reply.complete(
        jsonReply([
          {'id': 1, 'slug': 'mine', 'expiration': null},
        ]),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('/share/mine'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(button, findsNothing);
    });
  }

  /// [instant] as a server [hours] from UTC writes it.
  String atOffset(DateTime instant, int hours) {
    final shifted = instant.toUtc().add(Duration(hours: hours));
    final offset =
        '${hours < 0 ? '-' : '+'}${hours.abs().toString().padLeft(2, '0')}:00';
    return shifted.toIso8601String().replaceFirst('Z', offset);
  }

  for (final (locale, expires, expired, never, unknown) in [
    (
      const Locale('en'),
      'Expires: Apr 1, 2027',
      'Expired on Mar 1, 2027',
      'No expiration',
      'Expiry date unknown',
    ),
    (
      const Locale('fr'),
      'Expire le 1 avr. 2027',
      'A expiré le 1 mars 2027',
      'Sans date d’expiration',
      'Date d’expiration inconnue',
    ),
  ]) {
    testWidgets('expiry reads as a local date in $locale', (tester) async {
      // Just after and just before local midnight, so that the date written by
      // a server far from here is a different one.
      final future = DateTime(2027, 4, 1, 0, 30);
      final past = DateTime(2027, 3, 1, 23, 30);
      serveLinks([
        atOffset(future, -12),
        atOffset(future, 14),
        atOffset(past, -12),
        atOffset(past, 14),
        null,
        'soon',
      ]);
      await pumpDetail(tester, locale: locale, size: const Size(600, 3000));

      expect(find.text(expires), findsNWidgets(2));
      expect(find.text(expired), findsNWidgets(2));
      expect(find.text(never), findsOneWidget);
      expect(find.text(unknown), findsOneWidget);
      // No raw timestamp.
      expect(find.textContaining(RegExp(r'\d{4}-\d\d-\d\d')), findsNothing);
      final error = Theme.of(
        tester.element(find.text(never)),
      ).colorScheme.error;
      for (final text in tester.widgetList<Text>(find.text(expired))) {
        expect(text.style?.color, error);
      }
      for (final text in tester.widgetList<Text>(find.text(expires))) {
        expect(text.style?.color, isNot(error));
      }
    });
  }

  // The process's time zone is often UTC, where converting to local time
  // changes nothing, so these devices are stand-ins with a fixed offset.
  for (final (hours, locale, label) in [
    (14, const Locale('en'), 'Expires: Apr 2, 2027'),
    (-12, const Locale('en'), 'Expires: Apr 1, 2027'),
    (14, const Locale('fr'), 'Expire le 2 avr. 2027'),
    (-12, const Locale('fr'), 'Expire le 1 avr. 2027'),
  ]) {
    testWidgets('expiry is the date of a device at UTC$hours in $locale', (
      tester,
    ) async {
      // Already April 2 at UTC+14, still April 1 at UTC-12.
      serveLinks(['2027-04-01T23:00:00Z']);
      await pumpDetail(
        tester,
        locale: locale,
        size: const Size(600, 3000),
        toLocal: (instant) => instant.toUtc().add(Duration(hours: hours)),
      );
      expect(find.text(label), findsOneWidget);
    });
  }

  test('the app converts expiry dates to the device local time', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final instant = DateTime.utc(2027, 4, 1, 23);
    final local = container.read(shareLinkLocalTimeProvider)(instant);
    // Not UTC even where the device's zone is, so this fails without toLocal().
    expect(local.isUtc, isFalse);
    expect(local.isAtSameMomentAs(instant), isTrue);
  });

  testWidgets('the French dialog fits a narrow screen', (tester) async {
    await pumpDetail(
      tester,
      archivedFileName: null,
      locale: const Locale('fr'),
      size: const Size(320, 640),
    );
    await openDialog(tester, add: 'Ajouter un lien de partage');
    expect(find.text('7 jours'), findsOneWidget);
    expect(find.textContaining('pas de version archivée'), findsOneWidget);
    await choose<ShareLinkExpiry>(tester, '1 jour');
    expect(tester.takeException(), isNull);
    expect(await create(tester, label: 'Créer'), {
      'document': 7,
      'file_version': 'original',
      'expiration': utc(DateTime(2027, 3, 14, 14, 30, 15, 250)),
    });
  });
}

class _NoNotes extends DocumentNotes {
  @override
  Future<List<Never>> build(int documentId) async => const [];
}
