# Data safety review for v1.6.0+23

Use this inventory with the [Google Play form guide](https://support.google.com/googleplay/android-developer/answer/10787469). Review the signed Play bundle before submitting. A user-configured server alone does not establish the answers for all components.

| Feature | Data and destination | Review |
|---|---|---|
| Login and archive | Credentials, searches, files and metadata go to the selected Paperless-ngx server | Confirm transport settings, storage and deletion behavior |
| Native AI | Requests go to Paperless-ngx, which can send content to a configured model provider | Check optional processing and the in-app notice |
| Paperless-AI | Separate credentials and questions go to the selected service | Check both backends independently |
| Scan and recognition | Local recognition in the standard build | Match the packaged SDK versions to [Google’s ML Kit disclosure](https://developers.google.com/ml-kit/android-data-disclosure), including identifiers and diagnostics |
| Export and sharing | Files or links go to destinations the user chooses | Review the user-initiated sharing flow |

Record the final Console answers and supporting build evidence during submission. The [privacy policy](privacy-policy.md) is published on [GitHub Pages](https://ventouxlabs.github.io/paperless-go/privacy-policy.html).
