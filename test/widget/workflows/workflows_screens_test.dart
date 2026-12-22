import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/features/workflows/workflow_detail_screen.dart';
import 'package:paperless_go/features/workflows/workflows_screen.dart';
import 'package:paperless_go/shared/widgets/loading_skeleton.dart';

import '../../helpers/screen_harness.dart';

Map<String, dynamic> _workflow({bool enabled = true}) => {
  'id': 7,
  'name': 'File invoices',
  'enabled': enabled,
  'triggers': [
    {
      'id': 1,
      'type': 2,
      'sources': [2],
      'match': 'invoice',
      'matching_algorithm': 3,
      'filter_has_tags': [3, 99],
      'filter_has_correspondent': 1,
    },
  ],
  'actions': [
    {
      'id': 1,
      'type': 1,
      'assign_tags': [3],
      'assign_document_type': 2,
    },
  ],
};

void main() {
  late FakeServer server;
  late AppDatabase database;

  setUp(() {
    server = FakeServer()
      ..on('GET api/workflows/', page([_workflow()]))
      ..on('GET api/tags/', page([named(3, 'Invoice')]))
      ..on('GET api/correspondents/', page([named(1, 'Acme Energy')]))
      ..on('GET api/document_types/', page([named(2, 'Bill')]));
    database = memoryDatabase();
  });

  tearDown(() => database.close());

  Future<Visits> pump(WidgetTester tester, Widget screen) => pumpScreen(
    tester,
    screen,
    overrides: serverOverrides(server, database),
    destinations: ['/workflows/:id'],
  );

  /// Holds the workflow list back until the returned completer finishes.
  Completer<void> holdList() {
    final gate = Completer<void>();
    server.replies['GET api/workflows/'] = (_) async {
      await gate.future;
      return jsonReply(page([_workflow()]));
    };
    return gate;
  }

  void failList() => server.on('GET api/workflows/', {}, status: 500);
  void restoreList() => server.on('GET api/workflows/', page([_workflow()]));

  group('WorkflowsScreen', () {
    testWidgets('shows a skeleton until the list arrives', (tester) async {
      final gate = holdList();
      await pump(tester, const WorkflowsScreen());
      await tester.pump();
      expect(find.byType(WorkflowsSkeleton), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(WorkflowsSkeleton), findsNothing);
      expect(find.text('File invoices'), findsOneWidget);
      expect(find.text('1 trigger · 1 action'), findsOneWidget);
    });

    testWidgets('explains an empty list', (tester) async {
      server.on('GET api/workflows/', page([]));
      await pump(tester, const WorkflowsScreen());
      await tester.pumpAndSettle();
      expect(find.text('No workflows configured'), findsOneWidget);
    });

    testWidgets('retries after a load error', (tester) async {
      failList();
      await pump(tester, const WorkflowsScreen());
      await tester.pumpAndSettle();
      expect(find.textContaining('Failed to load'), findsOneWidget);

      restoreList();
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('File invoices'), findsOneWidget);
    });

    testWidgets('the switch disables the workflow on the server', (
      tester,
    ) async {
      server.replies['PATCH api/workflows/7/'] = (_) {
        server.on('GET api/workflows/', page([_workflow(enabled: false)]));
        return jsonReply(_workflow(enabled: false));
      };
      await pump(tester, const WorkflowsScreen());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch));
      await pumpUntil(
        tester,
        () => !tester.widget<Switch>(find.byType(Switch)).value,
        reason: 'the reloaded list to show the workflow disabled',
      );

      expect(server.sent('PATCH', 'api/workflows/7/').single.data, {
        'enabled': false,
      });
    });

    testWidgets('a refused switch is reported and stays as it was', (
      tester,
    ) async {
      server.on('PATCH api/workflows/7/', {}, status: 403);
      await pump(tester, const WorkflowsScreen());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(find.textContaining('Failed to update workflow'), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    });

    testWidgets('tapping a row opens that workflow', (tester) async {
      final visits = await pump(tester, const WorkflowsScreen());
      await tester.pumpAndSettle();
      await tester.tap(find.text('File invoices'));
      await tester.pumpAndSettle();
      expect(visits.all.single.location, '/workflows/7');
    });
  });

  group('WorkflowDetailScreen', () {
    const detail = WorkflowDetailScreen(workflowId: 7);

    testWidgets('shows progress until the workflow arrives', (tester) async {
      final gate = holdList();
      await pump(tester, detail);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('File invoices'), findsOneWidget);
    });

    testWidgets('describes triggers and actions by name', (tester) async {
      await pump(tester, detail);
      await tester.pumpAndSettle();

      for (final text in [
        'Enabled',
        'Document Added',
        'API Upload',
        'invoice',
        'Exact match',
        // An id with no matching tag is shown as such, not dropped.
        'Invoice, #99',
        'Acme Energy',
        'Assignment',
        'Invoice',
        'Bill',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('says when there are no triggers or actions', (tester) async {
      server.on(
        'GET api/workflows/',
        page([
          {'id': 7, 'name': 'Bare', 'enabled': false},
        ]),
      );
      await pump(tester, detail);
      await tester.pumpAndSettle();
      expect(find.text('Disabled'), findsOneWidget);
      expect(find.text('No triggers'), findsOneWidget);
      expect(find.text('No actions'), findsOneWidget);
    });

    testWidgets('says when the workflow no longer exists', (tester) async {
      server.on('GET api/workflows/', page([]));
      await pump(tester, detail);
      await tester.pumpAndSettle();
      expect(find.text('Workflow not found'), findsOneWidget);
    });

    testWidgets('retries after a load error', (tester) async {
      failList();
      await pump(tester, detail);
      await tester.pumpAndSettle();
      expect(find.textContaining('Failed to load'), findsOneWidget);

      restoreList();
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('File invoices'), findsOneWidget);
    });

    Future<void> tapDelete(WidgetTester tester, String answer) async {
      await pump(tester, detail);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      expect(
        find.text('Delete "File invoices"? This cannot be undone.'),
        findsOneWidget,
      );
      await tester.tap(find.text(answer));
      await tester.pumpAndSettle();
    }

    testWidgets('cancelling the delete sends nothing', (tester) async {
      await tapDelete(tester, 'Cancel');
      expect(server.requests.where((r) => r.method == 'DELETE'), isEmpty);
      expect(find.text('File invoices'), findsOneWidget);
    });

    testWidgets('confirming deletes and leaves the screen', (tester) async {
      server.replies['DELETE api/workflows/7/'] = (_) =>
          ResponseBody.fromString('', 204);
      await tapDelete(tester, 'Delete');
      expect(server.sent('DELETE', 'api/workflows/7/'), hasLength(1));
      expect(find.text('root page'), findsOneWidget);
      expect(find.text('Workflow deleted'), findsOneWidget);
    });

    testWidgets('a failed delete is reported and stays open', (tester) async {
      server.on('DELETE api/workflows/7/', {}, status: 403);
      await tapDelete(tester, 'Delete');
      expect(find.textContaining('Failed to delete workflow'), findsOneWidget);
      expect(find.text('File invoices'), findsOneWidget);
    });
  });
}
