// The message after filing must not get in the way of sorting the next card.

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/theme.dart';
import 'package:paperless_go/features/inbox/inbox_screen.dart';

import '../../helpers/screen_harness.dart';
import '../../test_utils/load_app_fonts.dart';

/// Lays the inbox out as the app does, above a navigation bar.
class _Shell extends StatelessWidget {
  const _Shell();

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: InboxScreen(),
    bottomNavigationBar: SizedBox(height: 68),
  );
}

void main() {
  late FakeServer server;
  late AppDatabase database;

  Map<String, Object> letter(int id) => {
    'id': id,
    'title': 'Letter $id: statement of account for the fourth quarter of 2026',
    'tags': [1],
  };

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    database = memoryDatabase();
    server = FakeServer();
    server.on('GET api/documents/', page([for (var i = 1; i < 4; i++) letter(i)]));
    server.on(
      'GET api/tags/',
      page([
        {...named(1, 'Inbox'), 'is_inbox_tag': true},
      ]),
    );
    for (var i = 1; i < 4; i++) {
      server.on('PATCH api/documents/$i/', {...letter(i), 'tags': <int>[]});
    }
  });

  tearDown(() => database.close());

  Future<void> open(WidgetTester tester, Size size, double scale) async {
    await loadAppFontsOnce();
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpScreen(
      tester,
      const _Shell(),
      size: size,
      theme: AppTheme.light(),
      overrides: serverOverrides(server, database),
    );
    await tester.pumpAndSettle();
  }

  Finder filed(int id) => find.textContaining('Filed "Letter $id');

  /// Files the front card and waits for the message, but not for its end.
  Future<void> accept(WidgetTester tester, int id) async {
    await tester.tap(find.text('Accept'));
    await pumpUntilFound(tester, filed(id));
    await tester.pump(const Duration(milliseconds: 500));
  }

  for (final (size, scale) in [
    (const Size(412, 900), 1.0),
    (const Size(320, 560), 1.0),
    (const Size(320, 640), 2.0),
    (const Size(800, 360), 1.0),
  ]) {
    testWidgets('the message stays clear of the card at $size, ${scale}x', (
      tester,
    ) async {
      await open(tester, size, scale);
      await accept(tester, 1);

      final message = tester.getRect(
        find
            .ancestor(of: filed(1), matching: find.byType(Material))
            .first,
      );
      final card = tester.getRect(find.byType(Card).last);
      expect(message.top, greaterThanOrEqualTo(0));
      expect(message.bottom, lessThanOrEqualTo(card.top));
      expect(find.text('Undo').hitTestable(), findsOneWidget);
      expect(find.text('Accept').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('filing the next card at once replaces the message', (
    tester,
  ) async {
    await open(tester, const Size(412, 900), 1);
    await accept(tester, 1);
    await accept(tester, 2);

    expect(server.sent('PATCH', 'api/documents/2/'), hasLength(1));
    expect(filed(1), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
  });
}
