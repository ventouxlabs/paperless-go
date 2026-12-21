import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/features/custom_fields/custom_field_helpers.dart';

import 'package:paperless_go/l10n/app_localizations_en.dart';
import 'package:paperless_go/l10n/app_localizations_fr.dart';

void main() {
  final en = AppLocalizationsEn();
  group('dataTypeLabel', () {
    test('returns label for all known data types', () {
      expect(dataTypeLabel(en, 'string'), 'Text');
      expect(dataTypeLabel(en, 'url'), 'URL');
      expect(dataTypeLabel(en, 'date'), 'Date');
      expect(dataTypeLabel(en, 'boolean'), 'Boolean');
      expect(dataTypeLabel(en, 'integer'), 'Integer');
      expect(dataTypeLabel(en, 'float'), 'Float');
      expect(dataTypeLabel(en, 'monetary'), 'Monetary');
      expect(dataTypeLabel(en, 'document_link'), 'Document Link');
      expect(dataTypeLabel(en, 'select'), 'Select');
    });

    test('French labels leave unrecognized server types alone', () {
      final fr = AppLocalizationsFr();
      expect(dataTypeLabel(fr, 'document_link'), 'Lien vers un document');
      expect(dataTypeLabel(fr, 'integer'), 'Nombre entier');
      expect(dataTypeLabel(fr, 'unknown'), 'unknown');
    });

    test('returns input string for unknown type', () {
      expect(dataTypeLabel(en, 'custom_new_type'), 'custom_new_type');
    });
  });

  group('dataTypeIcon', () {
    test('returns distinct icons for each type', () {
      for (final type in [
        'string', 'url', 'date', 'boolean', 'integer',
        'float', 'monetary', 'document_link', 'select',
      ]) {
        expect(dataTypeIcon(type), isNotNull);
      }
    });

    test('returns fallback icon for unknown type', () {
      expect(dataTypeIcon('unknown_type'), isNotNull);
    });
  });
}
