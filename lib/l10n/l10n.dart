import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// Shorthand for the app's translated strings: `context.l10n.settingsTitle`.
extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Device preferences for background work that has no widget context.
AppLocalizations deviceStrings([List<Locale>? preferences]) =>
    lookupAppLocalizations(
      basicLocaleListResolution(
        preferences ?? PlatformDispatcher.instance.locales,
        AppLocalizations.supportedLocales,
      ),
    );
