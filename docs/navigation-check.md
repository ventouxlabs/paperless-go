# Android bottom navigation check for #74

The widget test simulates a 320 × 640 logical pixel screen at 125% text size.
It checks 48 and 16 logical pixel insets with Chat shown and hidden. Actual
Android insets and system touch handling vary by device.

## Hosted emulator run

CI can run `integration_test/navigation_device_test.dart` on an Android 14
emulator, first with three-button and then with gesture navigation. It is off
by default and never runs for a pull request or a push. Start it on a branch:

```bash
gh workflow run ci.yml --ref <branch> -f device_tests=true
```

The same option is in the Actions tab under **CI**, **Run workflow**. The
`android-device-tests` job logs `navigation_mode` before each pass, then the
measured insets and test names. It then runs the
[login, share and scan tests](device-flow-tests.md). The usual
`analyze-and-test` job runs too.

The job does not run the other two tests in `integration_test/`:

- `export_destination_device_test.dart` needs a folder grant that a person
  takes through the Android folder picker. Without it every test skips.
- `sso_browser_device_test.dart` needs temporary certificate trust overrides
  that must not be committed to `main`.

An emulator does not replace the phone procedure below.

## Physical phone procedure

1. Record the phone model, Android version, app version and build source. Use
   portrait orientation and increase the Android font size to about 125%.
2. In Android settings, select three-button system navigation. Open the app
   with a test account on a server without native AI and no Paperless-AI URL.
   Confirm the bar shows Library, Inbox and Scan.
3. Check that each label is fully visible on one line above the system
   buttons. Tap the center and then near the lower edge of each app button.
   Confirm the intended screen opens each time. Return from Scan after each
   tap. Record any unintended Back, Home or Overview action.
4. Open the keyboard from an editable field while the app bar is visible.
   Dismiss it and repeat the checks. Record whether the bar shifts into
   the system row or leaves an extra gap.
5. Repeat with a working chat backend and confirm Chat is visible and
   responds to both taps. Then switch Android to gesture navigation and
   repeat both configurations.

Record results for all four combinations. For any failure, capture a
screenshot with the system row visible and note the affected button and
keyboard state. Use sample documents to avoid exposing personal data.
