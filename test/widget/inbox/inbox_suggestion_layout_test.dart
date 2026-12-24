// Suggestions on an inbox card must stay clear of the buttons below them.

import 'dart:math' as math;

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
  const letter = {'id': 1, 'title': 'Scan 0042', 'tags': [1]};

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

  for (final (size, scale) in [
    (const Size(412, 800), 1.0),
    (const Size(360, 660), 1.0),
    (const Size(320, 560), 1.0),
    (const Size(412, 800), 2.0),
    (const Size(360, 660), 2.0),
  ]) {
    testWidgets('five suggestions stay above the buttons at $size, ${scale}x', (
      tester,
    ) async {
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
      final chips = find.byType(StampChip);
      await tester.pumpAndSettle();
      expect(chips, findsNWidgets(5));
      final buttons = [
        for (final label in ['Edit', 'Details', 'Accept'])
          tester.getRect(find.text(label)).top,
      ].reduce(math.min);
      final area = find
          .ancestor(of: chips.last, matching: find.byType(SingleChildScrollView))
          .first;
      expect(tester.getRect(area).bottom, lessThanOrEqualTo(buttons));

      // Whatever does not fit can be scrolled to.
      await tester.ensureVisible(chips.last);
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(chips.last).dy,
        lessThan(tester.getRect(area).bottom),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
