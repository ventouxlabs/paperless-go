import 'package:paperless_go/l10n/app_localizations_en.dart';
import 'package:paperless_go/l10n/app_localizations_fr.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/features/workflows/workflow_helpers.dart';

void main() {
  final en = AppLocalizationsEn();
  test('French workflow codes retain their meanings', () {
    final fr = AppLocalizationsFr();
    expect(triggerTypeLabel(fr, 2), 'Document ajouté');
    expect(actionTypeLabel(fr, 1), 'Attribution');
    expect(sourceLabel(fr, 2), 'Envoi par API');
    expect(matchingAlgorithmLabel(fr, 99), 'Inconnu');
    expect(fr.workflowTriggersCount(0), '0 déclencheur');
    expect(fr.workflowActionsCount(0), '0 action');
    expect(fr.workflowActionsCount(1), '1 action');
    expect(fr.templateTags(0), '0 étiquette');
    expect(fr.searchResults(0, 'test'), startsWith('0 résultat'));
    expect(fr.workflowActionsCount(2), '2 actions');
  });
  group('triggerTypeLabel', () {
    test('returns label for known types', () {
      expect(triggerTypeLabel(en, 1), 'Consumption');
      expect(triggerTypeLabel(en, 2), 'Document Added');
      expect(triggerTypeLabel(en, 3), 'Document Updated');
      expect(triggerTypeLabel(en, 4), 'Removal');
      expect(triggerTypeLabel(en, 5), 'Scheduled');
    });

    test('returns Unknown for invalid type', () {
      expect(triggerTypeLabel(en, 99), 'Unknown');
    });
  });

  group('actionTypeLabel', () {
    test('returns label for known types', () {
      expect(actionTypeLabel(en, 1), 'Assignment');
      expect(actionTypeLabel(en, 2), 'Removal');
      expect(actionTypeLabel(en, 3), 'Email');
    });

    test('returns Unknown for invalid type', () {
      expect(actionTypeLabel(en, 0), 'Unknown');
    });
  });

  group('sourceLabel', () {
    test('returns label for known sources', () {
      expect(sourceLabel(en, 1), 'Consume Folder');
      expect(sourceLabel(en, 2), 'API Upload');
      expect(sourceLabel(en, 3), 'Mail Fetch');
    });

    test('returns Unknown for invalid source', () {
      expect(sourceLabel(en, 42), 'Unknown');
    });
  });

  group('matchingAlgorithmLabel', () {
    test('returns label for known algorithms', () {
      expect(matchingAlgorithmLabel(en, 0), 'None');
      expect(matchingAlgorithmLabel(en, 1), 'Any word');
      expect(matchingAlgorithmLabel(en, 2), 'All words');
      expect(matchingAlgorithmLabel(en, 3), 'Exact match');
      expect(matchingAlgorithmLabel(en, 4), 'RegEx');
      expect(matchingAlgorithmLabel(en, 5), 'Fuzzy');
      expect(matchingAlgorithmLabel(en, 6), 'Auto');
    });

    test('returns Unknown for invalid algorithm', () {
      expect(matchingAlgorithmLabel(en, 99), 'Unknown');
    });
  });
}
