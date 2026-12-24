// Suggestions on an inbox card must stay clear of the buttons below them.

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/database/app_database.dart';
import 'package:paperless_go/core/models/document.dart';
import 'package:paperless_go/core/theme.dart';
import 'package:paperless_go/features/inbox/inbox_screen.dart';
import 'package:paperless_go/features/inbox/inbox_suggestions_provider.dart';
import 'package:paperless_go/features/scanner/processing/metadata_matcher.dart';
import 'package:paperless_go/shared/widgets/stamp_chip.dart';

import '../../helpers/screen_harness.dart';
import '../../test_utils/load_app_fonts.dart';

void main() {
  late FakeServer server;
  late AppDatabase database;
  const letter = {
    'id': 1,
    'title': 'Statement of account for the fourth quarter of 2026',
    'tags': [1],
  };

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    database = memoryDatabase();
    server = FakeServer();
    server.replies['GET api/documents/'] = (_) => jsonReply(page([letter]));
    server.replies['GET api/correspondents/'] =
        (_) => jsonReply(page([named(1, 'Deutsche Telekom AG')]));
    server.replies['GET api/document_types/'] =
        (_) => jsonReply(page([named(1, 'Bank statement')]));
    server.replies['GET api/tags/'] = (_) => jsonReply(page([
          {...named(1, 'Inbox'), 'is_inbox_tag': true},
          named(2, 'Insurance'),
          named(3, 'Tax 2026'),
          named(4, 'Household'),
        ]));
  });

  tearDown(() => database.close());

  Future<void> open(WidgetTester tester, Size size, double scale) async {
    await loadAppFontsOnce();
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpScreen(
      tester,
      const InboxScreen(),
      size: size,
      theme: AppTheme.light(),
      overrides: [
        ...serverOverrides(server, database),
        inboxSuggestionsProvider(Document.fromJson(letter)).overrideWith(
          (ref) async => const MetadataSuggestions(
            correspondentId: 1,
            documentTypeId: 1,
            tagIds: [2, 3, 4],
          ),
        ),
      ],
    );
    await tester.pumpAndSettle();
  }

  // Heights are without system bars and the navigation bar.
  for (final (size, scale) in [
    (const Size(412, 800), 1.0),
    (const Size(360, 560), 1.0),
    (const Size(320, 440), 1.0),
    (const Size(320, 490), 1.5),
    (const Size(412, 700), 2.0),
    (const Size(360, 560), 2.0),
    (const Size(800, 280), 1.0),
  ]) {
    testWidgets('suggestions and buttons fit the card at $size, ${scale}x', (
      tester,
    ) async {
      await open(tester, size, scale);
      final chips = find.byType(StampChip);
      expect(chips, findsNWidgets(5));
      final buttons = [
        for (final label in ['Edit', 'Details', 'Accept'])
          tester.getRect(
            find.ancestor(
              of: find.text(label),
              matching: find.bySubtype<ButtonStyleButton>(),
            ),
          ),
      ];
      final area = find
          .ancestor(
            of: chips.first,
            matching: find.byType(SingleChildScrollView),
          )
          .first;
      final card = tester.getRect(find.byType(Card).last);
      for (final button in buttons) {
        expect(tester.getRect(area).bottom, lessThanOrEqualTo(button.top));
        expect(button.bottom, lessThanOrEqualTo(card.bottom));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a screen reader reads the suggestions with the card', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await open(tester, const Size(360, 560), 2);
    final label = tester
        .getSemantics(find.textContaining('Statement of account'))
        .label;
    for (final name in [
      'Deutsche Telekom AG',
      'Bank statement',
      'Insurance',
      'Tax 2026',
      'Household',
    ]) {
      expect(label, contains(name));
      expect(find.semantics.byLabel(name), findsNothing);
    }
    handle.dispose();
  });
}
