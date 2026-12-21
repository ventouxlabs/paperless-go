import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/models/document.dart';
import 'package:paperless_go/core/services/document_lock_service.dart';
import 'package:paperless_go/core/theme.dart';
import 'package:paperless_go/features/trash/trash_notifier.dart';
import 'package:paperless_go/features/trash/trash_screen.dart';

import '../../helpers/localized_app.dart';

class _FakeTrash extends TrashNotifier {
  @override
  Future<TrashState> build() async => TrashState(
        documents: [
          const Document(id: 1, title: 'Secret'),
          Document(id: 2, title: 'Public', deletedAt: DateTime(2026, 3, 2)),
        ],
        totalCount: 2,
        hasMore: false,
      );
}

void main() {
  testWidgets('French trash uses localized dates and deletion warnings', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        trashNotifierProvider.overrideWith(_FakeTrash.new),
        lockedDocumentIdsProvider.overrideWith((ref) async => {1}),
      ],
      child: localizedApp(
        locale: const Locale('fr', 'FR'),
        theme: AppTheme.light(),
        home: const TrashScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Corbeille'), findsOneWidget);
    expect(find.text('Document verrouillé'), findsOneWidget);
    expect(find.text('Secret'), findsNothing);
    expect(find.text('Supprimé le 2 mars 2026'), findsOneWidget);
    await tester.tap(find.text('Public'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Supprimer définitivement'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 document'), findsOneWidget);
    expect(find.text('Annuler'), findsOneWidget);
  });

  testWidgets('trash masks the title of a locked document', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        trashNotifierProvider.overrideWith(_FakeTrash.new),
        lockedDocumentIdsProvider.overrideWith((ref) async => {1}),
      ],
      child: localizedApp(theme: AppTheme.light(), home: const TrashScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Secret'), findsNothing);
    expect(find.text('Locked document'), findsOneWidget);
    expect(find.text('Public'), findsOneWidget);
  });
}
