# Tests against real Paperless-ngx servers

The tests in `test/live/` run the app's API code against Paperless-ngx in a
container, so that what the app expects of the server is checked and not only
read in its source. They call the app's Dart code directly, without its
screens.

| File | What it checks |
|---|---|
| `inbox_fresh_live_test.dart` | Start fresh hides the documents added up to the newest one, to the microsecond, shows them again on request and leaves the server unchanged. |
| `share_links_live_test.dart` | An editor creates, lists, opens and deletes share links. A user who may only view the document sees and deletes only their own. An expired link does not open. |
| `sign_in_live_test.dart` | The connection test, the messages for a wrong password, a wrong token and an unreachable server, and switching profile when the other or the current token has been removed. |
| `template_live_test.dart` | The server refuses an upload that names deleted metadata. The app leaves it out of the template and the upload is processed. |
| `csrf_live_test.dart` | The app's request for a CSRF cookie brings none, and writes are accepted without it. |
| `old_server_live_test.dart` | The connection test and both ways to sign in say that a server older than 2.16 is too old. |

`native_chat_live_test.dart` is separate: it needs a server with an AI model
and [its own settings](prp/native-ai-chat-live-verification.md).

## Running them

In CI they are the `server-tests` job, which only runs when asked for and never
for a pull request or a push:

```bash
gh workflow run ci.yml --ref <branch> -f server_tests=true
```

It runs once each for Paperless-ngx 2.16.0, 2.20.0 and `latest`, and for
2.15.3, where only the "too old" tests run. The log names the version behind
`latest`. The usual `analyze-and-test` job runs too.

With Docker on your own computer:

```bash
scripts/server-tests.sh 2.20.0
```

The script starts Redis and Paperless-ngx on a free local port, and removes
both afterwards. The tests create their own users with random passwords through
the server's Django shell. Without the script every one of them is skipped, so
`flutter test` needs no server. Do not point them at a server you use: they
create and delete users, documents and tags.

## Not covered

- HTTPS, a reverse proxy, and an address with a path. The app's screens only
  accept `https`; these tests use plain HTTP.
- SSO and two-factor sign-in. For SSO see [the SSO guide](sso.md).
- The limit of five sign-ins a minute that Paperless-ngx has had since 3.0. The
  script raises it.
- PDF and image processing. The uploads are small text files.
- Other versions, and other databases than SQLite.
- The screens. See [the device tests](device-flow-tests.md).
