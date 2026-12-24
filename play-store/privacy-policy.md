# Paperless Go privacy policy

Updated 24 December 2026 for v1.8.0

Paperless Go is an Android client for Paperless-ngx published by Ventoux. You choose the server that stores your documents. Ventoux does not operate a document relay or collect your archive for its own use. The app contains no advertising.

## What stays on your device

The app uses Android secure storage for saved connection credentials. Local data may also include settings, cached previews, downloaded documents, scanned pages waiting to upload, pending changes and a record of accepted AI suggestions for supported fields. Optional biometric locks use the device authentication prompt.

## Where your data goes

Signing in sends authentication information to the server you select. If you sign in through an identity provider that your server offers, its page opens in your browser and handles your login there. The app passes the resulting ID token to your server and saves only the server's own token. Searches, uploads, edits and document requests go to that server. Use an HTTPS address. Sharing or exporting a file sends it to the destination you choose. People with a share link may be able to read the linked document.

Native chat sends your question and, for a document chat, its document ID to Paperless-ngx. Requesting metadata suggestions asks that server to process the document. If you configure a separate Paperless-AI service, it receives its own login details and chat requests. Either service may send questions and document content to a model provider chosen by the administrator. Check that configuration before using AI with sensitive documents.

## Scanning and diagnostics

The standard Android build uses Google ML Kit for the document scanner and on-device text recognition. Google describes SDK diagnostics and usage data, including device and app information and identifiers, in its [ML Kit disclosure](https://developers.google.com/ml-kit/android-data-disclosure). The F-Droid build omits ML Kit. Server-side text recognition is separate and runs after you upload a document.

## Permissions and deletion

The app uses network access to communicate with your services, camera or file access to capture and save documents, notifications for upload status and optional biometric authentication for locks.

Clear app storage or uninstall to remove local app data. Files exported elsewhere, server documents and data retained by configured AI services are managed separately. Contact your server administrator about their retention policies.

## Children and changes

This productivity app is intended for general document management and is not directed at children. Updates to this policy appear here with a revised date.

## Contact

Contact [jd@beary.us](mailto:jd@beary.us) or visit the [project repository](https://github.com/ventouxlabs/paperless-go).
