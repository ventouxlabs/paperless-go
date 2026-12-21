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
