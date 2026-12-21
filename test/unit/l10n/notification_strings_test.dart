import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/services/notification_service.dart';

void main() {
  test('upload messages follow locale preferences without a screen', () {
    final french = notificationStrings(const [Locale('fr', 'CA')]);
    expect(french.uploadCompleteTitle, 'Document traité');
    expect(french.uploadFailedBody, contains('Vérifiez votre bibliothèque'));
    final english = notificationStrings(const [Locale('nl')]);
    expect(english.uploadStatusChannel, 'Upload Status');
    expect(
      notificationStrings([]).uploadFailedTitle,
      english.uploadFailedTitle,
    );
  });

  test('French matches the template and each message has context', () {
    Map<String, dynamic> read(String locale) =>
        jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
            as Map<String, dynamic>;
    final english = read('en');
    final french = read('fr');
    bool message(String key) => !key.startsWith('@');
    expect(
      french.keys.where(message),
      unorderedEquals(english.keys.where(message)),
    );
    for (final key in english.keys.where(message)) {
      expect(english['@$key']?['description'], isNotEmpty, reason: key);
      expect(french[key], isNotEmpty, reason: key);
    }
  });
}
