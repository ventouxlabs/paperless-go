# Languages and translations

The development version after v1.6.0 supports English and French. Android
users can choose French in the device language preferences. The app follows
those preferences and falls back to English. There is no separate language
switch in the app.

Paperless Go translates its interface. Document titles, recognized text,
user-defined labels, server responses and AI answers retain their original
language. Tapping a suggested question sends the question as displayed.
Android may retain an existing notification channel name after the language
changes.

## Add or change a translation

1. Start with `lib/l10n/app_en.arb`. Give each message a camelCase key
   prefixed by its feature, or use `common` for shared controls. Add an
   `@key` description that gives translators the screen and purpose.
2. Update `lib/l10n/app_fr.arb` with the same placeholders. Use ICU plurals
   for counts. In French the singular form can apply to zero. Use the actual
   count in that branch or add a separate zero case.
3. Use `context.l10n` in widgets and `deviceStrings()` when a background
   task has no widget context. Pass the locale to display formatters.
   Keep backend identifiers, API dates and stored values unchanged.
4. For the Android home widget, update the corresponding XML resources in
   `android/app/src/main/res/values` and `values-fr`. F-Droid listing copy
   lives in `metadata/en-US` and `metadata/fr-FR`.
5. Generate the Dart files with the Flutter version pinned by CI. Commit
   the resulting `lib/l10n/app_localizations*.dart` files alongside the ARBs.

```sh
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
```

Use `test/helpers/localized_app.dart` for widget tests. Keep English golden
comparisons stable. Check French copy on a narrow display, exercise count
values 0, 1 and 2, and verify that submitting a translated choice sends the
same API value as English.
