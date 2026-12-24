# Data safety review for v1.8.0+26

Use this inventory with the [Google Play form guide](https://support.google.com/googleplay/android-developer/answer/10787469). Review the signed Play bundle before submitting. A user-configured server alone does not establish the answers for all components.

| Feature | Data and destination | Review |
|---|---|---|
| Login and archive | Credentials, searches, files and metadata go to the selected Paperless-ngx server | Confirm transport settings, storage and deletion behavior |
| Browser sign-in | The identity provider handles the login in the system browser; its ID token goes to the selected server | Paperless-ngx 3.0 or later, only where the administrator enabled it |
| Native AI | Requests go to Paperless-ngx, which can send content to a configured model provider | Check optional processing and the in-app notice |
| Paperless-AI | Separate credentials and questions go to the selected service | Check both backends independently |
| Scan and recognition | Google ML Kit document scanner and local text recognition in the standard build | Match the packaged SDK versions to [Google’s ML Kit disclosure](https://developers.google.com/ml-kit/android-data-disclosure), including identifiers and diagnostics |
| Export and sharing | Files or links go to destinations the user chooses | Review the user-initiated sharing flow |

Sign-in accepts only HTTPS Paperless servers. The optional Paperless-AI address may use `http://`, so its login, questions and answers can travel unencrypted. Take that into account for the question whether all data is encrypted in transit.

Record the final Console answers and supporting build evidence during submission. The [privacy policy](privacy-policy.md) is published on [GitHub Pages](https://ventouxlabs.github.io/paperless-go/privacy-policy.html).
