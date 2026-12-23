# 34 — Session Handoff (2026-12-23) — 1.7.1 is released; F-Droid is waiting for its recipe

Supersedes `33-handoff.md`. Its lists of open problems, PDF search limits and
test gaps still apply, except where this file says otherwise.

## Read first: F-Droid users still have the redaction bug

v1.7.1 is [on GitHub](https://github.com/ventouxlabs/paperless-go/releases/tag/v1.7.1)
with the redaction fix. F-Droid still serves 1.1.7, which has the bug. The way
there is fdroiddata !63489, and the next step needs the owner's GitLab sign-in:

1. On the `patch-1` branch of the `selector4560/fdroiddata` fork, use **Replace**
   on `metadata/com.ventouxlabs.paperlessgo.nogoogle.yml` to upload
   `debug/reports/com.ventouxlabs.paperlessgo.nogoogle-v1.7.1.yml` (local only,
   ignored by git). Keep the existing file name.
2. Answer the reviewer, who asked on 22 December for the format fix and for the
   change of repository to be explained. Their comment, as read without a
   sign-in, stops before it says where.

The merge request fails only its format check, because the file there lost its
blank lines. The new recipe replaces the 1.7.0 entries, which F-Droid never
published.

## Merged since handoff 33

| PR | Change |
|---|---|
| #130 | Screens and sheets stay clear of the Android navigation bar (#74) |
| #131 | Version 1.7.1 |
| #132 | Start fresh in the inbox; newest documents first. Not in 1.7.1 |

## Checked

- **Redaction,** on a Pixel 8 Pro (Android 17) and Android 14 and 15 emulators:
  1.7.1 covers the text and keeps the page size; 1.7.0 leaves it readable.
- **#74,** on an Android 15 emulator with three buttons. Android 14 cannot show
  this bug, because it does not draw the app behind the navigation bar.
- **Start fresh,** on the same Pixel with a debug build of `main` at `55b4bba`
  and a small test server inside the app: the offer, Undo, the menu, a new
  document, and the choice after a restart. The app sent no changes to the
  server.
- **Start fresh against real Paperless-ngx** 2.16.0, 2.20.0 and `latest`: the
  inbox code, without its screens. A document added one microsecond after the
  newest hidden one is shown, and all inbox tags stay.
- **The F-Droid recipe for 1.7.1:** `fdroid build` succeeded for codes 251, 252
  and 253 in F-Droid's build server image, and the format, lint, update and
  fastlane checks passed. These ran in our own GitHub Actions, not on GitLab.

## Next

1. **F-Droid,** as above. Then check the catalog and close #77.
2. **GitLab mirror.** It has no v1.7.1: GitLab refused `GITLAB_MIRROR_TOKEN`
   (run 51377800470). Save a new token that can write to
   `selector4560/paperless-go`, then rerun the job `mirror-tag-to-gitlab`. Keep
   the mirror until F-Droid serves 1.7.1, because its published recipe still
   builds from there.
3. **The inbox does not look for new documents by itself.** Seen on the phone: on
   the empty inbox, a new document did not appear after leaving the app and
   coming back. It appeared after changing tabs, and after a restart. There is no
   pull to refresh. This is older than #132, but starting fresh leaves people on
   exactly that screen. Fix it before the next release.
4. **Phone checks** still open: the list in handoff 33 without redaction, plus
   #74 with three buttons on a phone, and start fresh with TalkBack. (Android
   reports its title as a button with the count; TalkBack itself was not run.)
5. **Owner decisions:** whether CI should check generated files, whether templates
   belong to a server profile, and Google Play (#13, #4).

## For the next phone check

- Build with an application id suffix such as `.phonecheck`, so the installed app
  and its data stay untouched, and remove it afterwards.
- The phone is shared with other projects. Look at the open app and the time of
  the last touch first, and send touches only while the test app is in front.
