import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/api_providers.dart';
import 'package:paperless_go/core/api/paperless_api.dart';
import 'package:paperless_go/core/models/custom_field.dart';
import 'package:paperless_go/core/models/storage_path.dart';
import 'package:paperless_go/core/models/tag.dart';
import 'package:paperless_go/core/theme.dart';
import 'package:paperless_go/features/custom_fields/custom_fields_screen.dart';
import 'package:paperless_go/features/labels/labels_screen.dart';

import '../helpers/localized_app.dart';

class _Api extends PaperlessApi {
  _Api() : super(Dio());
  CustomField? created;

  @override
  Future<CustomField> createCustomField({
    required String name,
    required String dataType,
    Map<String, dynamic>? extraData,
  }) async {
    final field = CustomField(
      id: 1,
      name: name,
      dataType: dataType,
      extraData: extraData ?? {},
    );
    created = field;
    return field;
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen,
  List<Override> overrides, {
  String language = 'fr',
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: localizedApp(
        locale: Locale(language),
        theme: AppTheme.light(),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('French label tabs, counts and path example keep server tokens', (
    tester,
  ) async {
    await _pump(tester, const LabelsScreen(), [
      tagsProvider.overrideWith(
        (_) async => const {
          1: Tag(id: 1, name: 'Été', slug: 'ete', documentCount: 1),
        },
      ),
      correspondentsProvider.overrideWith((_) async => const {}),
      documentTypesProvider.overrideWith((_) async => const {}),
      storagePathsProvider.overrideWith(
        (_) async => const {
          2: StoragePath(
            id: 2,
            name: 'Archive',
            slug: 'archive',
            path: '{title}',
            documentCount: 2,
          ),
        },
      ),
    ]);
    expect(find.text('1 document'), findsOneWidget);
    await tester.tap(find.byTooltip('Supprimer'));
    await tester.pumpAndSettle();
    expect(
      find.text('Supprimer « Été » ? Cette action est irréversible.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    for (final entry in {
      'Correspondants': 'Aucun correspondant',
      'Types de documents': 'Aucun type de document',
      'Chemins': '2 documents — {title}',
    }.entries) {
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
    }
    await tester.tap(find.byTooltip('Créer un chemin de stockage'));
    await tester.pumpAndSettle();
    expect(find.text('Ex. : archive/{correspondent}/{title}'), findsOneWidget);
  });

  testWidgets(
    'select options have French plurals and a named deletion warning',
    (tester) async {
      await _pump(tester, const CustomFieldsScreen(), [
        customFieldsProvider.overrideWith(
          (_) async => const {
            1: CustomField(id: 1, name: 'Projet', dataType: 'select'),
            2: CustomField(
              id: 2,
              name: 'Statut',
              dataType: 'select',
              extraData: {
                'select_options': ['En cours'],
              },
            ),
            3: CustomField(
              id: 3,
              name: 'Type',
              dataType: 'select',
              extraData: {
                'select_options': ['A', 'B'],
              },
            ),
          },
        ),
      ]);
      expect(find.text('Liste de choix · 0 option'), findsOneWidget);
      expect(find.text('Liste de choix · 1 option'), findsOneWidget);
      expect(find.text('Liste de choix · 2 options'), findsOneWidget);
      await tester.tap(find.byTooltip('Supprimer le champ').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('« Projet »'), findsOneWidget);
      expect(find.textContaining('tous les documents'), findsOneWidget);
    },
  );

  testWidgets('translated field types submit original API values', (
    tester,
  ) async {
    final api = _Api();
    await _pump(tester, const CustomFieldsScreen(), [
      customFieldsProvider.overrideWith((_) async => const {}),
      paperlessApiProvider.overrideWithValue(api),
    ]);
    await tester.tap(find.byTooltip('Créer un champ personnalisé'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Statut');
    await tester.tap(find.text('Texte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Liste de choix').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Prêt, En cours');
    await tester.tap(find.text('Créer'));
    await tester.pumpAndSettle();
    expect(api.created?.dataType, 'select');
    expect(api.created?.name, 'Statut');
    expect(api.created?.extraData, {
      'select_options': ['Prêt', 'En cours'],
    });
    expect(find.text('Champ personnalisé créé'), findsOneWidget);
  });

  testWidgets('English label fallback keeps the original navigation', (
    tester,
  ) async {
    await _pump(tester, const LabelsScreen(), [
      tagsProvider.overrideWith((_) async => const {}),
    ], language: 'zz');
    expect(find.text('No tags'), findsOneWidget);
    expect(find.text('Doc Types'), findsOneWidget);
    await tester.tap(find.byTooltip('Create Tag'));
    await tester.pumpAndSettle();
    expect(find.text('Create Tag'), findsOneWidget);
    expect(find.text('Color (hex, e.g. #ff0000)'), findsOneWidget);
  });
}
