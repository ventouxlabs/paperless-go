import 'package:flutter/material.dart';
import 'package:paperless_go/l10n/app_localizations.dart';

/// A [MaterialApp] with the app's localization delegates, defaulting to English.
///
/// Use it instead of a bare `MaterialApp` for any widget that reads
/// `AppLocalizations.of(context)` (or `context.l10n`): without the delegates
/// that call throws. The default locale is fixed so tests, goldens included, render
/// the same English strings whatever the machine's language.
MaterialApp localizedApp({
  required Widget home,
  Locale locale = const Locale('en'),
  ThemeData? theme,
  bool debugShowCheckedModeBanner = true,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: debugShowCheckedModeBanner,
    theme: theme,
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

/// [localizedApp] for tests that drive the real router.
MaterialApp localizedRouterApp({
  required RouterConfig<Object> routerConfig,
  Locale locale = const Locale('en'),
  ThemeData? theme,
}) {
  return MaterialApp.router(
    theme: theme,
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: routerConfig,
  );
}
