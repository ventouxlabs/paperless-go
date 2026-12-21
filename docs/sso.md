# Browser sign-in

Paperless Go discovers OpenID Connect providers through the Paperless-ngx
headless API (3.0 or later). Your administrator must enable app sign-in for
the provider. Username, password and API token sign-in remain available.

1. Enter the HTTPS address of your Paperless server. Wait for the connection
   check or tap **Test connection**.
2. For Dex cross-client sign-in, enter the public app client ID supplied by
   your administrator under **Advanced**. Otherwise leave this field empty.
3. Tap **Sign in with** followed by your provider's name. Complete sign-in in
   the system browser and return to Paperless Go.

The app uses authorization code with PKCE. It sends the identity provider's
ID token to Paperless for a Paperless API token. Only the Paperless token
and server address are saved by this sign-in flow. A separate Paperless
two-factor challenge after provider sign-in requires using an API token.

## Administrator setup

Use an existing compatible public client or a dedicated public client with
cross-client support. Keep your web client's credentials and authentication
requirements unchanged. Paperless must accept the ID token for its configured
client ID. For Dex, configure the app client as a trusted peer of the
Paperless client. The app requests the Paperless audience automatically
when the user supplies the Dex app client ID. Never enter a secret in the app.

Register the exact redirect URI for each installed build you support.

| Android build | Redirect URI |
| --- | --- |
| Standard release | `com.ventouxlabs.paperlessgo:/oidc-callback` |
| F-Droid | `com.ventouxlabs.paperlessgo.nogoogle:/oidc-callback` |
| Standard debug | `com.ventouxlabs.paperlessgo.debug:/oidc-callback` |

If the provider cannot issue a suitable ID token to a public client, use
a Paperless API token instead.

## Verify the Android browser flow

Use a disposable Android test device with a browser and an isolated HTTPS
Paperless deployment. Configure two synthetic accounts with distinct
Paperless user IDs and permission to read `api/ui_settings/`. The provider
must offer a choice of accounts on each visit. Signing out of the app
does not sign the browser out of the identity provider.

Register the debug redirect URI above. Replace the example values with the
test server, the provider ID from the headless app configuration and the
public Dex app client ID. Omit the last flag for a shared public client.
Do not pass a secret, password or token.

```sh
flutter run -d DEVICE_ID -t integration_test/sso_browser_device_test.dart \
  --dart-define=SSO_TEST_SERVER=https://paperless.test \
  --dart-define=SSO_TEST_PROVIDER=dex \
  --dart-define=SSO_TEST_APP_CLIENT=paperless-mobile
```

1. Press Android Back in the first browser window. The app should return
   without saving a session.
2. Choose the first synthetic account in the next window. The test checks
   the stored session against Paperless, then signs out locally.
3. Choose the second synthetic account. The test checks that Paperless
   identifies a different user. If the browser selects the first account
   automatically, record that behavior and check the provider's account
   selection settings.

Check the Flutter console for the result. The test uses in-memory app
storage and skips when the server or provider ID is missing. A skipped
test does not verify browser behavior. The companion test
`flutter test test/widget/login/sso_handoff_test.dart` exercises the login
screen with simulated platform and server responses.
