# Play Console — App access for v1.6.0

Paperless Go has no backend of its own — it's a client for the user's self-hosted
**Paperless-ngx** server, so reviewers cannot sign in without one. This is the
single most common rejection cause for self-hosted clients. In Play Console →
**App content → App access**, choose "All or some functionality is restricted"
and paste the blurb below (fill in the demo server details first).

## Reviewer blurb (paste into App access instructions)
```
Paperless Go is a client app for the self-hosted Paperless-ngx document
management server. It has no backend of its own and requires a server to sign in.

Demo server for review:
  Server URL: https://paperless-demo.ventouxlabs.com
  Username:   reviewer
  Password:   [enter privately in Play Console]

To review:
  1. Launch the app.
  2. On the login screen, enter the Server URL above.
  3. Sign in with the username and password above.
  4. Browse the sample documents, open Content to select recognized text,
     search the library and try uploading a fictional document.
  5. Chat appears only when an AI backend is available.

If the demo server is unavailable, the app requires the user's own Paperless-ngx
instance (https://docs.paperless-ngx.com) and cannot be exercised without one.
```

## Before submission

Verify sign-in, sample data and the daily reset on the demo instance. Confirm which optional AI features are available and explain any limitations in Console. Keep credentials out of the repository. Use fictional documents throughout review.
