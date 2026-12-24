# Google Play — Store Listing (ready to paste)

Canonical store-listing copy for the Play Console. App: **Paperless Go** ·
package `com.ventouxlabs.paperlessgo` · publisher: Ventoux.
See [release notes](release-notes.md) for the Play and F-Droid variants.

## Title (max 30 chars)
```
Paperless Go
```

## Short description (max 80 chars)
```
Search, organize and upload documents on your own Paperless-ngx server.
```

## Full description (max 4000 chars)
```
Paperless Go connects to your self-hosted Paperless-ngx archive. You need a running Paperless-ngx server and network access to it.

Find a receipt, check an invoice or copy a reference number
• Search the full text of your documents and save frequently used filters.
• Refresh your library without losing your filters.
• Preview PDFs and select or copy text from the entire OCR transcript, even on long documents.

File documents from your phone
• Scan pages with your camera, crop and enhance them, or choose existing files.
• Share files from other apps to upload them to Paperless-ngx.
• Reuse upload templates and sort incoming documents in the inbox.
• Edit tags, correspondents, document types, storage paths, custom fields and notes.
• Rotate, split or compress PDFs and restore deleted documents from the trash.

Optional AI features
• Ask Paperless-ngx questions about one document or your whole archive when your server supports native chat.
• Connect Paperless-AI for chat or choose between the two services if both are available. The Chat tab stays hidden until a service is available.
• Review metadata suggestions from Paperless-ngx, including storage paths. Edit them before saving and see accepted suggestions for supported fields in the edit trail.

Privacy and access
• Use biometric locks for the app or individual documents. Locked documents hide their previews and metadata in the library.
• Paperless Go connects directly to your server. AI processing depends on the services you and your server administrator configure.
• No ads. See the privacy policy for scanner diagnostics.

Paperless Go is free and open source under the AGPL-3.0 license.
https://github.com/ventouxlabs/paperless-go
```

## Categorization & contact
- Application type: App
- Category: Productivity
- Tags: documents, productivity, self-hosted, scanner, paperless-ngx, open source
- Contact email: `jd@beary.us`
- Website: `https://github.com/ventouxlabs/paperless-go`
- Privacy policy URL: `https://ventouxlabs.github.io/paperless-go/privacy-policy.html`

## Graphic assets

Everything is in [upload/](upload/). The screens show the real app code with
answers recorded from a Paperless-ngx 3.6.3 server. All documents are fictional.
They were rendered on a computer, not photographed on a phone; the status bar
and device frame were added.

| Play Console field | File |
|---|---|
| App icon, 512×512 | `icon-512.png` (full square; Play rounds the corners) |
| Feature graphic, 1024×500 | `feature-graphic-1024x500.png` |
| Phone screenshots, 1080×1920 | `phone/1` to `phone/6`, in that order |
| 7-inch tablet screenshots, 1080×1920 | `tablet-7/1` to `tablet-7/5` |
| 10-inch tablet screenshots, 1440×2560 | `tablet-10/1` to `tablet-10/5` |
| Video | the YouTube address, see [youtube.md](youtube.md) |

Upload a build that contains #140 (suggestion chips side by side), because the
inbox screenshot shows it.

## Content rating (IARC questionnaire) — expected result: Everyone
- Violence: No · Sexuality: No · Language: No · Controlled substances: No
- User-generated content: No (connects to the user's own server)
- Shares location: No · In-app purchases: No

## Data safety
- Complete the [data safety review](data-safety.md) for the signed bundle.
- Check the configured AI services and network settings against the disclosure before submission.

## App access (REQUIRED — top rejection cause)
- See `play-store/app-access-instructions.md`. Provide a demo Paperless-ngx
  server URL + reviewer credentials. A working demo instance is strongly
  preferred over instructions-only.
