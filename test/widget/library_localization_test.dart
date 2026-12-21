import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/theme.dart';
import 'package:paperless_go/features/search/search_screen.dart';
import 'package:paperless_go/l10n/l10n.dart';

import '../helpers/localized_app.dart';

void main() {
  testWidgets('French search opens with translated guidance', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tagsProvider.overrideWith((ref) async => const {}),
          correspondentsProvider.overrideWith((ref) async => const {}),
          documentTypesProvider.overrideWith((ref) async => const {}),
        ],
        child: localizedApp(
          locale: const Locale('fr'),
          theme: AppTheme.light(),
          home: const SearchScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rechercher des documents…'), findsOneWidget);
    expect(find.text('Rechercher dans vos documents'), findsOneWidget);
    expect(
      find.text('Recherche en texte intégral dans tous les documents'),
      findsOneWidget,
    );
  });

  testWidgets('French result counts and names preserve user values', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedApp(locale: const Locale('fr'), home: const Scaffold()),
    );
    final l10n = tester.element(find.byType(Scaffold)).l10n;
    expect(l10n.libraryCount(0), 'Aucun document');
    expect(l10n.libraryCount(1), '1 document');
    expect(l10n.libraryCount(2), '2 documents');
    expect(l10n.searchResults(1, 'été'), '1 résultat pour « été »');
    expect(l10n.searchResults(2, 'été'), '2 résultats pour « été »');
    expect(l10n.viewSaved('Factures'), 'Vue « Factures » enregistrée');
    expect(l10n.trashRestored(2), '2 documents restaurés');
    expect(l10n.queuePending(1), '1 envoi en attente');
    expect(l10n.bulkUpdated(2), '2 documents mis à jour');
  });

  testWidgets('unsupported language uses the English template', (tester) async {
    await tester.pumpWidget(
      localizedApp(locale: const Locale('zz'), home: const Scaffold()),
    );
    final l10n = tester.element(find.byType(Scaffold)).l10n;
    expect(l10n.navLibrary, 'Library');
    expect(l10n.libraryCount(0), 'No documents');
    expect(l10n.searchResults(1, 'tax'), '1 result for "tax"');
    expect(l10n.trashRestored(2), '2 documents restored');
  });
}
