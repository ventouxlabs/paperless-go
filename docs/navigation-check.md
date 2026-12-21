# Android bottom navigation check for #74

The widget test simulates a 320 × 640 logical pixel screen at 125% text size.
It checks 48 and 16 logical pixel insets with Chat shown and hidden. Actual
Android insets and system touch handling vary by device.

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
