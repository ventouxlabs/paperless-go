import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/models/document_template.dart';
import 'package:paperless_go/core/services/template_service.dart';
import 'package:paperless_go/features/templates/templates_screen.dart';
import 'package:paperless_go/l10n/l10n.dart';

void main() {
  testWidgets('French templates preserve user names and pluralize tag counts', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          templatesProvider.overrideWith(
            (_) async => const [
              DocumentTemplate(id: 1, name: 'Invoice', tagIds: [4]),
              DocumentTemplate(id: 2, name: 'Statement', tagIds: [4, 7]),
            ],
          ),
        ],
        child: const MaterialApp(
          locale: Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TemplatesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 étiquette'), findsOneWidget);
    expect(find.text('2 étiquettes'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(
      find.text('Supprimer « Invoice » ? Cette action est irréversible.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Invoice'), findsOneWidget);
  });
}
