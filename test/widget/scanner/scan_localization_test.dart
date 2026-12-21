import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/auth/secure_storage.dart';
import 'package:paperless_go/core/theme.dart';
import 'package:paperless_go/features/scanner/pdf/pdf_generator.dart';
import 'package:paperless_go/features/scanner/processing/presets.dart';
import 'package:paperless_go/features/scanner/scan_strings.dart';
import 'package:paperless_go/features/scanner/scanner_screen.dart';
import 'package:paperless_go/l10n/app_localizations_en.dart';
import 'package:paperless_go/l10n/app_localizations_fr.dart';

import '../../helpers/localized_app.dart';

void main() {
  final en = AppLocalizationsEn();
  final fr = AppLocalizationsFr();

  test('scan labels preserve English presets and unreadable page numbers', () {
    for (final preset in ProcessingPreset.values) {
      expect(scanPresetLabel(en, preset), preset.label);
      expect(scanPresetDescription(en, preset), preset.description);
      expect(scanPresetLabel(fr, preset), isNotEmpty);
      expect(scanPresetDescription(fr, preset), isNotEmpty);
    }
    for (final pages in [
      [1],
      [2, 4],
    ]) {
      expect(
        scanDecodeFailure(en, pages),
        PdfPageDecodeException(pages).message,
      );
      expect(scanDecodeFailure(fr, pages), contains(pages.join(', ')));
    }
    expect(scanStageLabel(fr, 'Removing shadows'), 'Suppression des ombres');
    expect(scanStageLabel(fr, 'New step'), 'New step');
    expect(fr.scanReview(fr.scanPages(0)), 'Vérifier · 0 page');
    expect(fr.scanCaptured(1), '1 page numérisée');
    expect(fr.scanPreviewCount(3), '3 pages numérisées');
    expect(fr.scanTemplateSaved('Été'), 'Modèle « Été » enregistré');
  });

  testWidgets('French preset selection persists the original identifier', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        child: localizedApp(
          locale: const Locale('fr'),
          theme: AppTheme.light(),
          home: const ScannerScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ajouter un document'), findsOneWidget);
    expect(find.text('Numériser'), findsOneWidget);
    expect(find.text('Importer'), findsOneWidget);
    await tester.tap(find.text('Aucun'));
    await tester.pumpAndSettle();
    expect(await SecureStorageService().getScannerPreset(), 'none');
  });
}
