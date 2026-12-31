# Play Console — App access for v1.8.0

> The demo server is online as of [25 December](SUBMISSION_CHECKLIST.md).
> Confirm access before copying these instructions into Console.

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
  2. On the login screen, clear the Server URL field (it already contains
     https://), then enter the Server URL above.
  3. Sign in with the username and password above.
  4. Browse the sample documents, open Content to select recognized text,
     search the library and try uploading a fictional document.
  5. Chat appears only when an AI backend is available.

```

## Before submission

Verify sign-in, sample data and the daily reset on the demo instance. Confirm which optional AI features are available and explain any limitations in Console. Keep credentials out of the repository. Use fictional documents throughout review. The daily reset keeps uploaded documents, so remove any extra ones by hand.

Keep Cloudflare Access and bot checks off the demo address. The app cannot pass them, which is also why the public Paperless-ngx demo is unsuitable.

## Between releases

[Google requires reusable reviewer access at all times](https://support.google.com/googleplay/android-developer/answer/15748846?hl=en).
Keep the same isolated server and account available between releases.
Check that resets preserve the credentials and restore the sample data.
If either the URL or account changes, update App access in Console and
test the revised instructions from a clean install.
