import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/services/document_lock_service.dart';
import 'package:paperless_go/features/search/similar_screen.dart';
import 'package:paperless_go/shared/widgets/loading_skeleton.dart';

import '../../helpers/screen_harness.dart';

final _results = page([
  {'id': 12, 'title': 'April power bill', 'correspondent': 1},
]);

void main() {
  late FakeServer server;
  late AppDatabase database;

  setUp(() {
    server = FakeServer()
      ..on('GET api/documents/', _results)
      ..on('GET api/correspondents/', page([named(1, 'Acme Energy')]));
    database = memoryDatabase();
  });

  tearDown(() => database.close());

  Future<Visits> pump(WidgetTester tester) => pumpScreen(
    tester,
    const SimilarScreen(documentId: 5),
    overrides: serverOverrides(server, database),
    destinations: ['/documents/:id'],
  );

  testWidgets('asks for documents like this one and lists them', (
    tester,
  ) async {
    final gate = Completer<void>();
    server.replies['GET api/documents/'] = (_) async {
      await gate.future;
      return jsonReply(_results);
    };
    await pump(tester);
    await tester.pump();
    expect(find.byType(DocumentListSkeleton), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(DocumentListSkeleton), findsNothing);
    expect(find.text('April power bill'), findsOneWidget);
    expect(find.textContaining('Acme Energy'), findsOneWidget);
    final query = server.sent('GET', 'api/documents/').single.query;
    expect(query['more_like_id'], 5);
  });

  testWidgets('tapping a result opens that document', (tester) async {
    final visits = await pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('April power bill'));
    await tester.pumpAndSettle();
    expect(visits.all.single.location, '/documents/12');
  });

  testWidgets('says when nothing is similar', (tester) async {
    server.on('GET api/documents/', page([]));
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('No similar documents found'), findsOneWidget);
  });

  testWidgets('retries after a failure', (tester) async {
    server.on('GET api/documents/', {}, status: 500);
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('Failed to find similar documents'), findsOneWidget);

    server.on('GET api/documents/', _results);
    await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
    await tester.pumpAndSettle();
    expect(find.text('April power bill'), findsOneWidget);
  });

  testWidgets('a locked result does not reveal its title', (tester) async {
    await DocumentLockService(database).lock(12);
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('April power bill'), findsNothing);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
  });
}
