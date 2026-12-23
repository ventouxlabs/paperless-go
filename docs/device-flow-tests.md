# Android device tests for login, share and scan

`integration_test/app_flows_device_test.dart` starts the real app on an
Android emulator, signed out, and runs three flows. No Paperless server is
needed: the test serves a few endpoints over HTTPS from its own process.

| Flow | What it checks |
|---|---|
| Token login | A wrong token is refused and not saved. The right one opens the library and is saved in the Android keystore-backed storage. |
| Share | With the app in the background, a PDF arrives through an Android `SEND` intent. The upload has the same name and the same bytes. |
| Scan | From **Scan document** through review, enhancement and PDF creation to the upload, which must be a PDF holding an image and the typed title. |

## Running it

In CI it is part of the `android-device-tests` job, which only runs when
asked for:

```bash
gh workflow run ci.yml --ref <branch> -f device_tests=true
```

With a local emulator (needs `adb` and `openssl`):

```bash
scripts/device-flow-tests.sh emulator-5554
```

The script refuses anything but an emulator, because the test signs the debug
app out and `flutter test` uninstalls it afterwards.

## What is real and what is not

- **Certificate:** the app only accepts `https`, so the script makes a new
  key and certificate for `localhost` on every run. The test process trusts
  it; nothing in the app changes and no key is committed.
- **Share:** the script presses Home, then sends the intent from the Android
  shell with a `content://` address owned by Android's media storage. Android
  picks the app through its manifest filter and the app can read the file only
  through the permission that comes with the intent. The share menu itself is
  not opened.
- **Scan:** two platform channels are replaced: the camera permission request
  and Google's document scanner, which needs a camera and Play services. The
  scanner stand-in returns a generated JPEG. The later steps are the app's
  own. Text recognition runs, but its suggestions are not checked.

## Not covered

- A share that starts the app from cold. `flutter test` has to start the app
  itself, so the share always reaches an app that is already running.
- The camera, edge detection and the scanner's own screens.
- Password and SSO login. For SSO see [the SSO guide](sso.md).
- A real Paperless-ngx server. The [server tests](server-tests.md) run the
  API code against one.
