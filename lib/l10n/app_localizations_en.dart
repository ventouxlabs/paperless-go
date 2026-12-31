// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonUsername => 'Username';

  @override
  String get commonPassword => 'Password';

  @override
  String get loginSubtitle => 'Connect to your Paperless-ngx server';

  @override
  String get loginServerUrlLabel => 'Server URL';

  @override
  String get loginTestConnectionTooltip => 'Test connection';

  @override
  String get loginServerUrlRequired => 'Enter your server URL';

  @override
  String get loginServerUrlSchemeRequired =>
      'URL must start with https:// or http://';

  @override
  String get loginServerUrlHttpBlocked =>
      'This app requires https:// — plain http:// connections are blocked. Put your server behind a reverse proxy or Tailscale Serve for a valid HTTPS address.';

  @override
  String get loginServerUrlInvalid => 'Enter a valid URL';

  @override
  String get loginHttpWarning =>
      'http:// is blocked by this app — use https:// instead';

  @override
  String get loginUseApiToken => 'Login with API token';

  @override
  String get loginApiTokenLabel => 'API Token';

  @override
  String get loginApiTokenRequired => 'Enter your API token';

  @override
  String get loginUsernameRequired => 'Enter your username';

  @override
  String get loginPasswordRequired => 'Enter your password';

  @override
  String get loginSubmit => 'Login';

  @override
  String loginConnectionError(String message) {
    return 'Connection error: $message';
  }

  @override
  String get lockSubtitle => 'Authenticate to continue';

  @override
  String get lockUnlock => 'Unlock';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionAccount => 'Account';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsSectionSecurity => 'Security';

  @override
  String get settingsSectionStorage => 'Storage';

  @override
  String get settingsSectionAiChat => 'AI Chat';

  @override
  String get settingsSectionData => 'Data';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String get settingsServer => 'Server';

  @override
  String get settingsServerNotConnected => 'Not connected';

  @override
  String get settingsRemoveProfileTooltip => 'Remove profile';

  @override
  String settingsProfileSwitchFailed(String profile, String reason) {
    return 'Could not switch to $profile. You are still signed in to the current server. $reason';
  }

  @override
  String get settingsSaveProfile => 'Save current server as profile';

  @override
  String get settingsSaveProfileTitle => 'Save Server Profile';

  @override
  String get settingsProfileNameLabel => 'Profile name';

  @override
  String get settingsProfileNameHint => 'e.g., Home Server';

  @override
  String get settingsAddServer => 'Add server';

  @override
  String get settingsSignOut => 'Sign out';

  @override
  String get settingsSignOutConfirmTitle => 'Sign out?';

  @override
  String get settingsSignOutConfirmMessage =>
      'All saved servers are removed from this device. You will need to log in again.';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsStartScreen => 'Start screen';

  @override
  String get settingsStartScreenLibrary => 'Library';

  @override
  String get settingsStartScreenInbox => 'Inbox';

  @override
  String get settingsStartScreenSaveFailed =>
      'Could not save the start screen.';

  @override
  String get settingsBiometricLock => 'Biometric Lock';

  @override
  String get settingsBiometricLockSubtitle =>
      'Require authentication on app launch';

  @override
  String get settingsBiometricUnavailable =>
      'Biometric authentication is not available on this device';

  @override
  String get settingsBiometricVerifyReason => 'Verify to enable biometric lock';

  @override
  String get settingsDownloadFolder => 'Download folder';

  @override
  String get settingsDownloadFolderAskEachTime => 'Ask each time';

  @override
  String settingsDownloadFolderUnavailable(String folder) {
    return '$folder — no longer available, tap to choose again';
  }

  @override
  String get settingsDownloadFolderCheckFailed =>
      'Could not check folder access';

  @override
  String get settingsDownloadFolderChecking => 'Checking…';

  @override
  String get settingsDownloadFolderChooseOther => 'Choose a different folder';

  @override
  String get settingsDownloadFolderForget => 'Forget this folder';

  @override
  String get settingsDownloadFolderForgetSubtitle =>
      'Save to folder will ask each time';

  @override
  String get settingsAiUrl => 'Paperless-AI URL';

  @override
  String get settingsAiUrlNotConfigured => 'Not configured';

  @override
  String get settingsAiUrlDescription =>
      'Enter the URL of your Paperless-AI instance (e.g., http://your-server:8083)';

  @override
  String get settingsAiUrlFieldLabel => 'URL';

  @override
  String get settingsAiUrlRequired => 'Set the Paperless-AI URL first.';

  @override
  String get settingsAiCredentials => 'Paperless-AI Credentials';

  @override
  String settingsAiLoggedInAs(String username) {
    return 'Logged in as $username';
  }

  @override
  String get settingsAiCredentialsNotConfigured =>
      'Not configured (required for chat)';

  @override
  String get settingsAiCredentialsDescription =>
      'Enter your Paperless-AI login credentials. Required for chat.';

  @override
  String get settingsAiCredentialsRequired =>
      'Set your Paperless-AI credentials first.';

  @override
  String get settingsAiVerifyAndSave => 'Verify & save';

  @override
  String get settingsAiCredentialsVerified => 'Credentials verified';

  @override
  String get settingsAiVerify => 'Verify Connection';

  @override
  String get settingsAiVerifySubtitle =>
      'Check server reachability and credentials';

  @override
  String get settingsAiVerifying => 'Verifying...';

  @override
  String get settingsAiVerified => 'Paperless-AI connection verified';

  @override
  String get settingsManageLabels => 'Manage Labels';

  @override
  String get settingsManageLabelsSubtitle =>
      'Tags, correspondents, document types';

  @override
  String get settingsWorkflows => 'Workflows';

  @override
  String get settingsWorkflowsSubtitle => 'View and manage automation rules';

  @override
  String get settingsCustomFields => 'Custom Fields';

  @override
  String get settingsCustomFieldsSubtitle =>
      'Create and manage field definitions';

  @override
  String get settingsUploadTemplates => 'Upload Templates';

  @override
  String get settingsUploadTemplatesSubtitle =>
      'Save metadata presets for quick upload';

  @override
  String get settingsUploadQueue => 'Upload queue';

  @override
  String get settingsUploadQueueEmpty => 'Nothing waiting to upload';

  @override
  String settingsUploadQueueWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count waiting to upload',
    );
    return '$_temp0';
  }

  @override
  String settingsUploadQueueNeedsAttention(int waiting, int stuck) {
    return '$waiting waiting · $stuck need attention';
  }

  @override
  String get settingsTrash => 'Trash';

  @override
  String get settingsTrashSubtitle => 'View and restore deleted documents';

  @override
  String get lockCannotAuthenticate =>
      'This device cannot verify you. Signing out clears the saved session so you can log in again.';

  @override
  String get settingsChatBackend => 'Chat backend';

  @override
  String get settingsChatLoading => 'Loading saved preference…';

  @override
  String get settingsChatAuto => 'Auto (prefer Paperless native AI)';

  @override
  String get settingsChatNative => 'Paperless native AI only';

  @override
  String get settingsChatPaperlessAi => 'Paperless-AI only';

  @override
  String get settingsChatSaveFailed =>
      'Could not save chat backend preference.';

  @override
  String get settingsNativeChatAvailable => 'Paperless AI chat is available';

  @override
  String get settingsNativeChatDescription =>
      'Your connected Paperless server provides AI chat. No Paperless-AI URL is required.';

  @override
  String get settingsAiUrlFallback => 'Paperless-AI URL (optional fallback)';

  @override
  String get settingsUnlockAfter => 'Require unlock after';

  @override
  String get settingsUnlockAfterHint =>
      'Time away from the app. A fresh start always requires unlock.';

  @override
  String get settingsUnlockImmediately => 'Immediately';

  @override
  String settingsUnlockMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get settingsUnlockSaveFailed => 'Could not save unlock interval';

  @override
  String get settingsShareUrlTitle => 'Public URL for share links';

  @override
  String get settingsShareUrlLoadFailed => 'Could not read share settings';

  @override
  String get settingsShareUrlLoading => 'Loading…';

  @override
  String get settingsShareUrlDefault => 'Use server URL';

  @override
  String get settingsShareUrlHint =>
      'Use a trusted public address for this server. Only shared links use it. Leave blank to use the login URL.';

  @override
  String get settingsShareUrlLabel => 'Public URL';

  @override
  String get settingsShareUrlInvalid =>
      'Enter an HTTP or HTTPS URL without credentials, query or fragment.';

  @override
  String get settingsShareUrlSaveFailed => 'Could not save public URL';

  @override
  String get loginInvalidCredentials => 'Invalid username or password';

  @override
  String get loginInvalidToken => 'Invalid or expired token';

  @override
  String get loginNoToken => 'Paperless did not return an API token';

  @override
  String loginHttpStatus(String status) {
    return 'Server returned HTTP $status';
  }

  @override
  String get loginConnectionFailed => 'Could not connect to the server.';

  @override
  String get loginSsoFailed =>
      'Sign-in with the identity provider failed. Check your connection and the SSO setup in docs/sso.md.';

  @override
  String get loginSsoTwoFactor =>
      'This account uses two-factor login, which SSO in the app does not support yet. Use an API token instead.';

  @override
  String get loginSsoNotAllowed =>
      'Paperless did not allow this account to sign in. Ask your Paperless admin.';

  @override
  String get loginSsoClientMismatch =>
      'The identity provider client does not match Paperless. Check the SSO setup in docs/sso.md.';

  @override
  String loginWithProvider(String provider) {
    return 'Sign in with $provider';
  }

  @override
  String get loginAdvanced => 'Advanced';

  @override
  String get loginClientId => 'App client ID';

  @override
  String get loginClientIdHint =>
      'Only for Dex cross-client setups. Leave empty otherwise.';

  @override
  String get uploadCompleteTitle => 'Document processed';

  @override
  String get uploadCompleteBody => 'Your document has been added to Paperless.';

  @override
  String get uploadFailedTitle => 'Document processing failed';

  @override
  String get uploadFailedBody =>
      'Check your library before trying the upload again.';

  @override
  String get uploadCompleteChannel => 'Upload Complete';

  @override
  String get uploadCompleteChannelDescription =>
      'Notifications when document uploads complete';

  @override
  String get uploadStatusChannel => 'Upload Status';

  @override
  String get uploadStatusChannelDescription =>
      'Notifications about document upload status';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonShare => 'Share';

  @override
  String get commonSaveToFolder => 'Save to folder';

  @override
  String get commonClear => 'Clear';

  @override
  String get commonSearch => 'Search';

  @override
  String get commonDetails => 'Details';

  @override
  String get commonCorrespondent => 'Correspondent';

  @override
  String get commonDocumentType => 'Document Type';

  @override
  String get commonTags => 'Tags';

  @override
  String get commonLockedDocument => 'Locked document';

  @override
  String get commonSearchTags => 'Search tags...';

  @override
  String commonFailedUpdate(String error) {
    return 'Failed to update: $error';
  }

  @override
  String commonFailedDelete(String error) {
    return 'Failed to delete: $error';
  }

  @override
  String commonFailedSave(String error) {
    return 'Failed to save: $error';
  }

  @override
  String commonFailedDownload(String names) {
    return 'Failed to download: $names';
  }

  @override
  String commonFailedLoadMore(String error) {
    return 'Failed to load more: $error';
  }

  @override
  String commonSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '1 selected',
    );
    return '$_temp0';
  }

  @override
  String get navNotFound => 'Page not found';

  @override
  String get navHome => 'Go home';

  @override
  String get navWorkflowId => 'Invalid workflow ID';

  @override
  String get navNoData => 'No data';

  @override
  String get navInvalidId => 'Invalid ID';

  @override
  String get navNoImages => 'No images provided';

  @override
  String get navNoUpload => 'No upload data provided';

  @override
  String get navDocumentId => 'Invalid document ID';

  @override
  String navDocument(int id) {
    return 'Document $id';
  }

  @override
  String get navOffline => 'No internet connection';

  @override
  String get navLibrary => 'Library';

  @override
  String get navInbox => 'Inbox';

  @override
  String get navScan => 'Scan';

  @override
  String get navChat => 'Chat';

  @override
  String get libraryExportReason => 'Authenticate to export locked document';

  @override
  String get libraryMergeReason => 'Authenticate to merge locked document';

  @override
  String get libraryExportRequired =>
      'Authentication required to export a locked document';

  @override
  String get libraryMergeRequired =>
      'Authentication required to merge a locked document';

  @override
  String libraryShareFailed(String error) {
    return 'Failed to share: $error';
  }

  @override
  String get librarySelect => 'Select';

  @override
  String libraryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents',
      one: '1 document',
      zero: 'No documents',
    );
    return '$_temp0';
  }

  @override
  String get libraryCancelSelection => 'Cancel selection';

  @override
  String get libraryLoadFailed => 'Failed to load documents';

  @override
  String get libraryLoadError => 'Failed to load documents.';

  @override
  String get libraryShareTitle => 'Share documents?';

  @override
  String libraryShareConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Sharing $count documents requires downloading them all. Continue?',
      one: 'Sharing this document requires downloading it. Continue?',
    );
    return '$_temp0';
  }

  @override
  String get librarySaveTitle => 'Save documents?';

  @override
  String librarySaveConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Saving $count documents requires downloading them all. Continue?',
      one: 'Saving this document requires downloading it. Continue?',
    );
    return '$_temp0';
  }

  @override
  String get librarySearch => 'Search documents';

  @override
  String get libraryFilter => 'Filter';

  @override
  String get libraryNoMatchesStamp => 'NO MATCHES';

  @override
  String get libraryEmptyStamp => 'EMPTY';

  @override
  String get libraryNoMatches => 'No documents found';

  @override
  String get libraryEmpty => 'Nothing here yet';

  @override
  String get libraryAdjustFilters => 'Try adjusting your filters';

  @override
  String get libraryUploadFirst => 'Upload a document to get started';

  @override
  String get libraryClearFilters => 'Clear filters';

  @override
  String get libraryUntitled => 'Untitled document';

  @override
  String get libraryOpen => 'Open document';

  @override
  String get libraryActions => 'Show actions';

  @override
  String get filterNewest => 'Newest first';

  @override
  String get filterOldest => 'Oldest first';

  @override
  String get filterAdded => 'Recently added';

  @override
  String get filterTitleAsc => 'Title A-Z';

  @override
  String get filterTitleDesc => 'Title Z-A';

  @override
  String get filterAsn => 'ASN';

  @override
  String get filterTitle => 'Filters';

  @override
  String get filterClear => 'Clear all';

  @override
  String get filterSort => 'Sort by';

  @override
  String get filterFailed => 'Failed to load';

  @override
  String get filterCreated => 'Created Date';

  @override
  String get filterFrom => 'From';

  @override
  String get filterTo => 'To';

  @override
  String get filterApply => 'Apply Filters';

  @override
  String get filterDate => 'Pick date';

  @override
  String get filterAny => 'Any';

  @override
  String get viewSave => 'Save as view';

  @override
  String get viewName => 'View name';

  @override
  String get viewHint => 'e.g. Invoices 2024';

  @override
  String get viewSidebar => 'Show in sidebar';

  @override
  String get viewDashboard => 'Show on dashboard';

  @override
  String viewSaved(String name) {
    return '\"$name\" saved';
  }

  @override
  String viewSaveFailed(String error) {
    return 'Failed to save view: $error';
  }

  @override
  String get viewRename => 'Rename';

  @override
  String get viewDelete => 'Delete view?';

  @override
  String viewDeleteConfirm(String name) {
    return 'Delete \"$name\"? This cannot be undone.';
  }

  @override
  String viewDeleted(String name) {
    return '\"$name\" deleted';
  }

  @override
  String get viewRenameTitle => 'Rename view';

  @override
  String get viewNewName => 'Name';

  @override
  String viewRenamed(String name) {
    return 'Renamed to \"$name\"';
  }

  @override
  String viewRenameFailed(String error) {
    return 'Failed to rename: $error';
  }

  @override
  String get inboxTitle => 'Inbox';

  @override
  String inboxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count to sort',
      one: '1 to sort',
      zero: 'All caught up',
    );
    return '$_temp0';
  }

  @override
  String get inboxStartFresh => 'Start fresh';

  @override
  String get inboxShowAll => 'Show all documents';

  @override
  String get inboxOfferTitle => 'A lot to sort?';

  @override
  String get inboxOfferBody =>
      'Start fresh to see only documents added from now on. Nothing changes in Paperless, and you can bring the others back at any time.';

  @override
  String get inboxStartedFresh => 'Showing only documents added from now on';

  @override
  String get inboxShowingAll => 'Showing all documents';

  @override
  String get inboxStartNotSaved => 'This choice could not be saved';

  @override
  String get inboxServerChanged =>
      'Not changed: this document is on another server';

  @override
  String get inboxOlderHidden => 'Older documents hidden';

  @override
  String inboxOlderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count older documents hidden',
      one: '1 older document hidden',
    );
    return '$_temp0';
  }

  @override
  String get inboxLoadError => 'Failed to load inbox.';

  @override
  String get inboxUnlock => 'Authenticate to open locked document';

  @override
  String get inboxUnlockRequired =>
      'Authentication required for locked documents';

  @override
  String inboxFiled(String title) {
    return 'Filed \"$title\"';
  }

  @override
  String get inboxUndo => 'Undo';

  @override
  String inboxFileFailed(String error) {
    return 'Failed to file: $error';
  }

  @override
  String get inboxEdit => 'Edit';

  @override
  String get inboxAccept => 'Accept';

  @override
  String get inboxReading => 'Reading document…';

  @override
  String get inboxNoSuggestions => 'No suggestions — accept just files it';

  @override
  String get inboxRemove => 'Remove from inbox without changes';

  @override
  String get inboxUpdated => 'Document updated';

  @override
  String inboxRemoveFailed(String error) {
    return 'Failed to remove: $error';
  }

  @override
  String get inboxStamp => 'ALL CAUGHT UP';

  @override
  String get inboxEmpty => 'Nothing to sort';

  @override
  String get inboxHint => 'New documents land here first.';

  @override
  String get inboxScan => 'Scan something';

  @override
  String get inboxLoadFailed => 'Failed to load inbox';

  @override
  String get searchHint => 'Search documents…';

  @override
  String searchEmpty(String query) {
    return 'No results for \"$query\"';
  }

  @override
  String get searchTryAgain => 'Check your spelling or try different keywords';

  @override
  String searchResults(int count, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
    );
    return '$_temp0 for \"$query\"';
  }

  @override
  String searchFailed(String error) {
    return 'Search failed: $error';
  }

  @override
  String get searchTitle => 'Search your documents';

  @override
  String get searchDescription => 'Full-text search across all documents';

  @override
  String get searchSimilar => 'Similar Documents';

  @override
  String get searchSimilarFailed => 'Failed to find similar documents';

  @override
  String get searchSimilarEmpty => 'No similar documents found';

  @override
  String get searchSimilarHint =>
      'Nothing in your library resembles this document yet.';

  @override
  String get trashDeleted => 'Deleted';

  @override
  String trashDeletedOn(String date) {
    return 'Deleted $date';
  }

  @override
  String get trashRestoreSelected => 'Restore selected';

  @override
  String get trashPermanent => 'Delete permanently';

  @override
  String get trashTitle => 'Trash';

  @override
  String get trashLoadFailed => 'Failed to load trash';

  @override
  String get trashEmptyTitle => 'Trash is empty';

  @override
  String get trashEmptyHint => 'Deleted documents will appear here';

  @override
  String get trashRestore => 'Restore';

  @override
  String trashRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents restored',
      one: '1 document restored',
    );
    return '$_temp0';
  }

  @override
  String trashRestoreFailed(String error) {
    return 'Failed to restore documents: $error';
  }

  @override
  String get trashConfirmTitle => 'Delete permanently?';

  @override
  String trashConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Permanently delete $count documents?',
      one: 'Permanently delete 1 document?',
    );
    return '$_temp0 This cannot be undone.';
  }

  @override
  String trashRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents permanently deleted',
      one: '1 document permanently deleted',
    );
    return '$_temp0';
  }

  @override
  String trashFailed(String error) {
    return 'Failed to delete documents: $error';
  }

  @override
  String get metadataNone => 'None';

  @override
  String get metadataStorage => 'Storage Path';

  @override
  String get metadataDate => 'Date';

  @override
  String get metadataAuto => 'Auto-detect';

  @override
  String get metadataTagsError => 'Failed to load tags';

  @override
  String get metadataSearchTags => 'Search tags to add…';

  @override
  String get metadataNoTags => 'No tags selected';

  @override
  String get metadataSuggested => 'Suggested';

  @override
  String get bulkClear => 'Clear selection';

  @override
  String get bulkEdit => 'Edit metadata';

  @override
  String get bulkMore => 'More actions';

  @override
  String get bulkRemoveTags => 'Remove tags';

  @override
  String get bulkSetStorage => 'Set storage path';

  @override
  String get bulkMerge => 'Merge';

  @override
  String get bulkRotate => 'Rotate';

  @override
  String get bulkOcr => 'Re-run OCR';

  @override
  String bulkEditing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Editing $count documents',
      one: 'Editing 1 document',
    );
    return '$_temp0';
  }

  @override
  String bulkCorrespondentError(String error) {
    return 'correspondent ($error)';
  }

  @override
  String bulkTypeError(String error) {
    return 'document type ($error)';
  }

  @override
  String bulkTagError(String error) {
    return 'tags ($error)';
  }

  @override
  String bulkUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents updated',
      one: '1 document updated',
    );
    return '$_temp0';
  }

  @override
  String get bulkTagsTitle => 'Remove Tags';

  @override
  String bulkRemove(int count) {
    return 'Remove ($count)';
  }

  @override
  String bulkTagsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tags removed from $count documents',
      one: 'Tags removed from 1 document',
    );
    return '$_temp0';
  }

  @override
  String bulkTagsFailed(String error) {
    return 'Failed to remove tags: $error';
  }

  @override
  String get bulkStorageTitle => 'Set Storage Path';

  @override
  String bulkStorageSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Storage path set on $count documents',
      one: 'Storage path set on 1 document',
    );
    return '$_temp0';
  }

  @override
  String bulkStorageFailed(String error) {
    return 'Failed to set storage path: $error';
  }

  @override
  String get bulkMergeTitle => 'Merge documents?';

  @override
  String bulkMergeQuestion(int count) {
    return 'Merge $count documents into one? The first selected document will be the primary.';
  }

  @override
  String bulkMerged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents merged',
      one: '1 document merged',
    );
    return '$_temp0';
  }

  @override
  String bulkMergeFailed(String error) {
    return 'Failed to merge: $error';
  }

  @override
  String get bulkRotateTitle => 'Rotate documents';

  @override
  String get bulkRotate90 => '90 degrees clockwise';

  @override
  String get bulkRotate180 => '180 degrees';

  @override
  String get bulkRotate270 => '270 degrees clockwise';

  @override
  String bulkRotated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents rotated',
      one: '1 document rotated',
    );
    return '$_temp0';
  }

  @override
  String bulkRotateFailed(String error) {
    return 'Failed to rotate: $error';
  }

  @override
  String get bulkOcrTitle => 'Re-run OCR?';

  @override
  String bulkOcrConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Re-run OCR on $count documents?',
      one: 'Re-run OCR on 1 document?',
    );
    return '$_temp0 This may take a while.';
  }

  @override
  String bulkOcrStarted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'OCR re-run started for $count documents',
      one: 'OCR re-run started for 1 document',
    );
    return '$_temp0';
  }

  @override
  String bulkOcrFailed(String error) {
    return 'Failed to re-run OCR: $error';
  }

  @override
  String get bulkTrashTitle => 'Move to trash?';

  @override
  String bulkTrashConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Move $count documents to trash?',
      one: 'Move 1 document to trash?',
    );
    return '$_temp0';
  }

  @override
  String get bulkTrash => 'Move to trash';

  @override
  String bulkTrashed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents moved to trash',
      one: '1 document moved to trash',
    );
    return '$_temp0';
  }

  @override
  String get bulkSearch => 'Search...';

  @override
  String queueNotDelivered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uploads never reached your server',
      one: '1 upload never reached your server',
    );
    return '$_temp0';
  }

  @override
  String get queueView => 'View';

  @override
  String get queueReview => 'Review';

  @override
  String get queueDismiss => 'Dismiss';

  @override
  String queuePending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uploads not sent yet',
      one: '1 upload not sent yet',
    );
    return '$_temp0';
  }

  @override
  String queueOpen(String label) {
    return '$label. View upload queue';
  }

  @override
  String get exportChoose => 'Choose a download folder';

  @override
  String get exportUnavailable => 'Download folder unavailable';

  @override
  String get exportHint =>
      'Pick a folder to save files into. It will be remembered for next time.';

  @override
  String exportLost(String folder) {
    return 'Access to \"$folder\" was revoked or the folder was removed. Pick a folder again.';
  }

  @override
  String get exportShare => 'Share instead';

  @override
  String get exportFolder => 'Choose folder';

  @override
  String exportFailed(String folder, String error) {
    return 'Could not save to $folder: $error';
  }

  @override
  String exportSavedOne(String name, String folder) {
    return 'Saved $name to $folder';
  }

  @override
  String exportSaved(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Saved $count files',
      one: '1 file saved',
    );
    return '$_temp0 to $folder';
  }

  @override
  String exportPartial(int count, String folder, int failed) {
    return 'Saved $count to $folder, $failed failed';
  }

  @override
  String get chatDefaultDocument => 'Document';

  @override
  String get chatDocumentTitle => 'Document Chat';

  @override
  String get chatAiTitle => 'AI Chat';

  @override
  String get chatMore => 'More';

  @override
  String get chatClear => 'Clear chat';

  @override
  String get chatNotConfigured => 'AI Chat not configured';

  @override
  String get chatConfigure =>
      'Enable AI on your Paperless server, or set up a Paperless-AI URL in settings to start chatting about your documents.';

  @override
  String get chatOpenSettings => 'Open Settings';

  @override
  String get chatDocumentHeading => 'Ask questions about this document';

  @override
  String get chatLibraryHeading => 'Ask about your documents';

  @override
  String get chatDocumentIntro =>
      'Chat with AI to understand, summarize, and explore this document.';

  @override
  String get chatLibraryIntro =>
      'Chat with AI to search, summarize, and understand your documents.';

  @override
  String get chatIndependent =>
      'Each question is answered independently, so include any context you need.';

  @override
  String get chatSummarizeDocument => 'Summarize this document';

  @override
  String get chatKeyPoints => 'What are the key points?';

  @override
  String get chatDates => 'Extract important dates';

  @override
  String get chatInvoices => 'Summarize recent invoices';

  @override
  String get chatTaxes => 'What tax documents do I have?';

  @override
  String get chatContracts => 'Find contracts expiring soon';

  @override
  String get chatThinking => 'Thinking...';

  @override
  String get chatDocumentHint => 'Ask about this document...';

  @override
  String get chatLibraryHint => 'Ask about your documents...';

  @override
  String get chatSend => 'Send';

  @override
  String get chatStop => 'Stop';

  @override
  String get chatReferences => 'Referenced documents:';

  @override
  String chatLimit(int limit) {
    return 'Native chat questions can be at most $limit characters.';
  }

  @override
  String get dashboardHeading => 'Dashboard';

  @override
  String get dashboardSearch => 'Search';

  @override
  String get dashboardFailed => 'Failed to load statistics';

  @override
  String get dashboardDocuments => 'Documents';

  @override
  String get dashboardTags => 'Tags';

  @override
  String get dashboardCorrespondents => 'Correspondents';

  @override
  String get dashboardTypes => 'Document Types';

  @override
  String get dashboardPaths => 'Storage Paths';

  @override
  String get commonName => 'Name';

  @override
  String get commonCreate => 'Create';

  @override
  String commonLoadFailed(String error) {
    return 'Failed to load\n$error';
  }

  @override
  String get commonUnexpectedError => 'An unexpected error occurred.';

  @override
  String get labelsTitle => 'Labels';

  @override
  String get labelsCorrespondents => 'Correspondents';

  @override
  String get labelsTypes => 'Doc Types';

  @override
  String get labelsPaths => 'Paths';

  @override
  String labelsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents',
      one: '1 document',
      zero: '0 documents',
    );
    return '$_temp0';
  }

  @override
  String labelsPathSummary(String documents, String path) {
    return '$documents — $path';
  }

  @override
  String get labelsNoTags => 'No tags';

  @override
  String get labelsTagsHint =>
      'Tags help you organize and find documents quickly';

  @override
  String get labelsNoCorrespondents => 'No correspondents';

  @override
  String get labelsCorrespondentsHint =>
      'Track who sent or received your documents';

  @override
  String get labelsNoTypes => 'No document types';

  @override
  String get labelsTypesHint =>
      'Categorize documents by type for easier filtering';

  @override
  String get labelsNoPaths => 'No storage paths';

  @override
  String get labelsPathsHint => 'Control where documents are stored on disk';

  @override
  String get labelsCreateTag => 'Create Tag';

  @override
  String get labelsEditTag => 'Edit Tag';

  @override
  String get labelsDeleteTag => 'Delete Tag?';

  @override
  String get labelsColor => 'Color (hex, e.g. #ff0000)';

  @override
  String get labelsCreateCorrespondent => 'Create Correspondent';

  @override
  String get labelsEditCorrespondent => 'Edit Correspondent';

  @override
  String get labelsDeleteCorrespondent => 'Delete Correspondent?';

  @override
  String get labelsCreateType => 'Create Document Type';

  @override
  String get labelsEditType => 'Edit Document Type';

  @override
  String get labelsDeleteType => 'Delete Document Type?';

  @override
  String get labelsCreatePath => 'Create Storage Path';

  @override
  String get labelsEditPath => 'Edit Storage Path';

  @override
  String get labelsDeletePath => 'Delete Storage Path?';

  @override
  String get labelsPath => 'Path';

  @override
  String labelsPathExample(String example) {
    return 'e.g. $example';
  }

  @override
  String labelsDeleteConfirm(String name) {
    return 'Delete \"$name\"? This cannot be undone.';
  }

  @override
  String labelsSaveFailed(String error) {
    return 'Failed: $error';
  }

  @override
  String labelsDeleteFailed(String error) {
    return 'Delete failed: $error';
  }

  @override
  String get customFieldsEmpty => 'No custom fields defined';

  @override
  String get customFieldsHint => 'Tap + to create one';

  @override
  String get customFieldsDeleteTooltip => 'Delete field';

  @override
  String customFieldsOptionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count options',
      one: '1 option',
      zero: '0 options',
    );
    return 'Select · $_temp0';
  }

  @override
  String get customFieldsCreate => 'Create Custom Field';

  @override
  String get customFieldsType => 'Type';

  @override
  String get customFieldsOptions => 'Options (comma-separated)';

  @override
  String get customFieldsExample => 'e.g. Option A, Option B, Option C';

  @override
  String get customFieldsCreated => 'Custom field created';

  @override
  String customFieldsCreateFailed(String error) {
    return 'Failed to create: $error';
  }

  @override
  String get customFieldsRename => 'Rename Field';

  @override
  String get customFieldsRenamed => 'Field renamed';

  @override
  String customFieldsRenameFailed(String error) {
    return 'Failed to rename: $error';
  }

  @override
  String get customFieldsDelete => 'Delete Custom Field?';

  @override
  String customFieldsDeleteConfirm(String name) {
    return 'Delete \"$name\"? This will remove the field from all documents and cannot be undone.';
  }

  @override
  String get customFieldsDeleted => 'Custom field deleted';

  @override
  String get customFieldsText => 'Text';

  @override
  String get customFieldsUrl => 'URL';

  @override
  String get customFieldsDate => 'Date';

  @override
  String get customFieldsBoolean => 'Boolean';

  @override
  String get customFieldsInteger => 'Integer';

  @override
  String get customFieldsFloat => 'Float';

  @override
  String get customFieldsMonetary => 'Monetary';

  @override
  String get customFieldsLink => 'Document Link';

  @override
  String get customFieldsSelect => 'Select';

  @override
  String get templateNoTemplatesYet => 'No templates yet';

  @override
  String get templateEmptyHint =>
      'Tap + to create one, or use \"Save as template\" on the upload screen';

  @override
  String get templateCorrespondentSet => 'Correspondent set';

  @override
  String get templateDocTypeSet => 'Doc type set';

  @override
  String get templateStoragePathSet => 'Storage path set';

  @override
  String get templateNoMetadata => 'No metadata';

  @override
  String get templateCreateTitle => 'Create Template';

  @override
  String get templateNameHint => 'e.g. Invoice, Bank Statement';

  @override
  String get templateCreated => 'Template created';

  @override
  String get templateRenameTitle => 'Rename Template';

  @override
  String get templateRenamed => 'Template renamed';

  @override
  String get templateDeleteTitle => 'Delete Template?';

  @override
  String get templateDeleted => 'Template deleted';

  @override
  String get workflowTitle => 'Workflow';

  @override
  String get workflowNotFound => 'Workflow not found';

  @override
  String get workflowStatus => 'Status: ';

  @override
  String get workflowEnabled => 'Enabled';

  @override
  String get workflowDisabled => 'Disabled';

  @override
  String get workflowTriggers => 'Triggers';

  @override
  String get workflowNoTriggers => 'No triggers';

  @override
  String get workflowActions => 'Actions';

  @override
  String get workflowNoActions => 'No actions';

  @override
  String get workflowDeleteTitle => 'Delete Workflow?';

  @override
  String get workflowDeleted => 'Workflow deleted';

  @override
  String get workflowType => 'Type';

  @override
  String get workflowSources => 'Sources';

  @override
  String get workflowMatch => 'Match';

  @override
  String get workflowAlgorithm => 'Algorithm';

  @override
  String get workflowCaseInsensitive => 'Case insensitive';

  @override
  String get workflowYes => 'Yes';

  @override
  String get workflowFilenameFilter => 'Filename filter';

  @override
  String get workflowPathFilter => 'Path filter';

  @override
  String get workflowFilterTags => 'Filter tags';

  @override
  String get workflowFilterCorrespondent => 'Filter correspondent';

  @override
  String get workflowFilterDocType => 'Filter doc type';

  @override
  String get workflowAssignTitle => 'Assign title';

  @override
  String get workflowAssignTags => 'Assign tags';

  @override
  String get workflowAssignCorrespondent => 'Assign correspondent';

  @override
  String get workflowAssignDocType => 'Assign doc type';

  @override
  String get workflowAssignStoragePath => 'Assign storage path';

  @override
  String get workflowNoWorkflowsConfigured => 'No workflows configured';

  @override
  String get workflowEmptyHint =>
      'Workflows are created in the Paperless-ngx web UI';

  @override
  String get workflowConsumption => 'Consumption';

  @override
  String get workflowDocumentAdded => 'Document Added';

  @override
  String get workflowDocumentUpdated => 'Document Updated';

  @override
  String get workflowRemoval => 'Removal';

  @override
  String get workflowScheduled => 'Scheduled';

  @override
  String get workflowUnknown => 'Unknown';

  @override
  String get workflowAssignment => 'Assignment';

  @override
  String get workflowEmail => 'Email';

  @override
  String get workflowConsumeFolder => 'Consume Folder';

  @override
  String get workflowApiUpload => 'API Upload';

  @override
  String get workflowMailFetch => 'Mail Fetch';

  @override
  String get workflowNone => 'None';

  @override
  String get workflowAnyWord => 'Any word';

  @override
  String get workflowAllWords => 'All words';

  @override
  String get workflowExactMatch => 'Exact match';

  @override
  String get workflowRegex => 'RegEx';

  @override
  String get workflowFuzzy => 'Fuzzy';

  @override
  String get workflowAuto => 'Auto';

  @override
  String workflowOrTemplateLoadError(String error) {
    return 'Failed to load\n$error';
  }

  @override
  String workflowOrTemplateConfirmDelete(String name) {
    return 'Delete \"$name\"? This cannot be undone.';
  }

  @override
  String templateTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tags',
      one: '1 tag',
    );
    return '$_temp0';
  }

  @override
  String workflowTriggersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count triggers',
      one: '1 trigger',
    );
    return '$_temp0';
  }

  @override
  String workflowActionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actions',
      one: '1 action',
    );
    return '$_temp0';
  }

  @override
  String templateCreateError(String error) {
    return 'Failed to create: $error';
  }

  @override
  String templateRenameError(String error) {
    return 'Failed to rename: $error';
  }

  @override
  String templateDeleteError(String error) {
    return 'Failed to delete: $error';
  }

  @override
  String workflowDeleteError(String error) {
    return 'Failed to delete workflow: $error';
  }

  @override
  String workflowUpdateError(String error) {
    return 'Failed to update workflow: $error';
  }

  @override
  String get queueDeleteAll => 'Delete all failed';

  @override
  String get queueReadError => 'Could not read the queue';

  @override
  String get queueReopen => 'Reopen this screen to try again.';

  @override
  String get queueEmpty => 'Nothing waiting';

  @override
  String get queueEmptyHint =>
      'Documents you share or scan while offline will appear here until they reach your server.';

  @override
  String queueOtherWarning(int count, String servers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count of them were queued for a different server',
      one: '$count of them was queued for a different server',
    );
    return '$_temp0 ($servers).';
  }

  @override
  String queueLegacyWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count were queued before server profiles existed, so there is no record of where they belong.',
      one:
          '$count was queued before server profiles existed, so there is no record of where it belongs.',
    );
    return '$_temp0';
  }

  @override
  String queueDeleteFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count failed uploads',
      one: '$count failed upload',
    );
    return 'Delete $_temp0?';
  }

  @override
  String get queueBulkConsequence =>
      'Their files are deleted from this device. If a document was only ever shared into Paperless Go, this is the last copy of it.';

  @override
  String queueDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count failed uploads',
      one: '$count failed upload',
    );
    return 'Deleted $_temp0.';
  }

  @override
  String queueStatusDate(String status, String date) {
    return '$status · queued $date';
  }

  @override
  String get queueDestination => 'Queued for';

  @override
  String get queueUnknownServer => 'an unknown server';

  @override
  String get queueNote => 'Note';

  @override
  String get queueOtherAccountNote =>
      'Queued for another account on this server.';

  @override
  String get queueReassignTitle => 'Send with the current account?';

  @override
  String get queueReassignBody =>
      'This upload was queued for another account on this server. It would be added under the account you are signed in to now.';

  @override
  String get queueReassignConfirm => 'Send';

  @override
  String get queueLegacyNote =>
      'This upload predates server profiles, so Paperless Go will not guess which server it belongs to. Delete it and share the document again.';

  @override
  String get queueAttempts => 'Attempts';

  @override
  String get queueRetryStarted => 'Retrying…';

  @override
  String get queueDeleteOne => 'Delete this upload?';

  @override
  String get queueSingleConsequence =>
      'The file is deleted from this device. If this document was only ever shared into Paperless Go, this is the last copy of it.';

  @override
  String get queueWaiting => 'Waiting';

  @override
  String get queueRetrying => 'Retrying';

  @override
  String get queueFailed => 'Failed';

  @override
  String get queueOtherServer => 'Queued for another server';

  @override
  String get queueNeedsAttention => 'Needs attention';

  @override
  String queueUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count queued items are damaged and cannot be read. Their files are still on this device. Clearing the app\'s storage is the only way to reclaim them.',
      one:
          '$count queued item is damaged and cannot be read. Its file is still on this device. Clearing the app\'s storage is the only way to reclaim it.',
    );
    return '$_temp0';
  }

  @override
  String get queueRetention =>
      'Paperless Go keeps the file for an upload it has given up on, rather than deleting it — it may be the only copy of that document. Delete them here once you no longer need them.';

  @override
  String get queueErrorReleased =>
      'Stopped trying after waiting too long to reach it, and the file was deleted from this device to free up storage.';

  @override
  String get queueErrorAbandoned =>
      'Stopped trying after waiting too long to reach it.';

  @override
  String get queueErrorMissing => 'The file is no longer on this device.';

  @override
  String get queueErrorTags =>
      'The saved tags for this document could not be read.';

  @override
  String get queueErrorUnreachable => 'Could not reach the server.';

  @override
  String get queueErrorLookup => 'Could not find that server address.';

  @override
  String get queueErrorTimeout => 'The server took too long to respond.';

  @override
  String get queueErrorSend => 'The upload timed out.';

  @override
  String get queueErrorSignedOut => 'You were not signed in.';

  @override
  String get queueErrorUnauthorized =>
      'Your server rejected the sign-in for this upload.';

  @override
  String get queueErrorForbidden =>
      'Your account is not allowed to upload this document.';

  @override
  String get queueErrorTooLarge =>
      'The server rejected this document as too large.';

  @override
  String get queueErrorServer =>
      'The server had a problem accepting this document.';

  @override
  String get queueErrorGeneric => 'The upload did not complete.';

  @override
  String get annotateSaving => 'Saving annotated PDF...';

  @override
  String annotateShareFailed(String error) {
    return 'Share failed: $error';
  }

  @override
  String annotateSaveFailed(String error) {
    return 'Save failed: $error';
  }

  @override
  String get annotateUndo => 'Undo';

  @override
  String get annotateRedo => 'Redo';

  @override
  String get annotateLoadFailed => 'Failed to load PDF';

  @override
  String get annotateNoPages => 'No pages found';

  @override
  String annotatePage(int page, int total) {
    return 'Page $page of $total';
  }

  @override
  String get annotatePen => 'Pen';

  @override
  String get annotateHighlight => 'Highlight';

  @override
  String get annotateRedact => 'Redact';

  @override
  String get annotateEraser => 'Eraser';

  @override
  String annotateColor(int index) {
    return 'Color $index';
  }

  @override
  String annotateWidth(int width) {
    return 'Stroke width $width';
  }

  @override
  String get detailAuthReason => 'Authenticate to view locked document';

  @override
  String get detailLockedMessage => 'This document is locked';

  @override
  String get detailAuthenticate => 'Authenticate';

  @override
  String get detailLoadError => 'Failed to load document';

  @override
  String get detailPreview => 'Preview document';

  @override
  String get detailTitle => 'Title';

  @override
  String get detailUseCreated => 'Use as created';

  @override
  String get detailAsn => 'Archive Serial Number';

  @override
  String get detailNotSet => 'Not set';

  @override
  String get detailEditAsn => 'Edit ASN';

  @override
  String get detailAsnHint => 'Archive serial number';

  @override
  String get detailAsnClear => 'Leave empty to clear';

  @override
  String get detailInvalidNumber => 'Invalid number';

  @override
  String get detailView => 'View';

  @override
  String get detailPreviewPdf => 'Preview PDF';

  @override
  String get detailChat => 'Chat about document';

  @override
  String get detailSimilar => 'More like this';

  @override
  String get detailSplitDocument => 'Split document';

  @override
  String get detailAnnotate => 'Annotate';

  @override
  String get detailExport => 'Export';

  @override
  String get detailCompressShare => 'Compress & Share';

  @override
  String get detailCompressSave => 'Compress & Save';

  @override
  String get detailProtectShare => 'Password Protect & Share';

  @override
  String get detailProtectNotice =>
      'The shared copy only opens with this password, and a forgotten password cannot be recovered. Its pages become images, so text can no longer be selected or searched and links stop working.';

  @override
  String get detailProtectConfirm => 'Confirm password';

  @override
  String get detailProtectEmpty => 'Enter a password';

  @override
  String get detailProtectMismatch => 'The passwords do not match';

  @override
  String get detailProtectUnsupported =>
      'Use only Latin letters, digits and common symbols';

  @override
  String get detailProtectShow => 'Show password';

  @override
  String get detailProtectHide => 'Hide password';

  @override
  String get detailProtecting => 'Protecting...';

  @override
  String get detailProtectNotPdf =>
      'This document isn\'t a PDF, so it can\'t be password protected.';

  @override
  String detailProtectError(String error) {
    return 'Password protection failed: $error';
  }

  @override
  String get detailManage => 'Manage';

  @override
  String get detailRemoveLock => 'Remove Lock';

  @override
  String get detailLock => 'Lock Document';

  @override
  String get detailRotateRight => 'Rotate 90° CW';

  @override
  String get detailRotateHalf => 'Rotate 180°';

  @override
  String get detailRotateLeft => 'Rotate 90° CCW';

  @override
  String get detailLocked => 'Document locked';

  @override
  String get detailUnlockReason => 'Unlock document';

  @override
  String get detailUnlocked => 'Document unlocked';

  @override
  String get detailDownloading => 'Downloading...';

  @override
  String get detailPageRanges => 'Page ranges';

  @override
  String get detailPageRangesHint => 'e.g. 1-3, 4-6';

  @override
  String get detailSplit => 'Split';

  @override
  String get detailSplitDone => 'Document split successfully';

  @override
  String get detailQuality => 'Select compression quality';

  @override
  String get detailCompressing => 'Compressing...';

  @override
  String get detailTrashMessage =>
      'The document will be moved to the trash. You can restore it later.';

  @override
  String get detailCreated => 'Created';

  @override
  String get detailEditDetails => 'Edit details';

  @override
  String get detailNoFields => 'No custom fields configured on this server';

  @override
  String get detailNoValues => 'No values set — tap + to add';

  @override
  String get detailAllFields => 'All custom fields already assigned';

  @override
  String get detailAddField => 'Add Custom Field';

  @override
  String get detailNo => 'No';

  @override
  String get detailNotes => 'Notes';

  @override
  String get detailNoNotes => 'No notes yet';

  @override
  String get detailAddNote => 'Add Note';

  @override
  String get detailNoteHint => 'Enter note...';

  @override
  String get detailAdd => 'Add';

  @override
  String get detailLinkCreated => 'Share link created';

  @override
  String get detailLinkDeleted => 'Share link deleted';

  @override
  String get detailShareSettingsError => 'Could not read share link settings.';

  @override
  String get detailLinks => 'Share Links';

  @override
  String get detailAddLink => 'Add share link';

  @override
  String get detailLinkExpiry => 'Expires';

  @override
  String detailLinkDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get detailLinkNever => 'Never';

  @override
  String get detailLinkFileVersion => 'File version';

  @override
  String get detailLinkArchive => 'Archive';

  @override
  String get detailLinkOriginal => 'Original';

  @override
  String get detailLinkNoArchive =>
      'This document has no archived version, so the link shares the original file.';

  @override
  String detailExpiredOn(String date) {
    return 'Expired on $date';
  }

  @override
  String get detailExpiryUnknown => 'Expiry date unknown';

  @override
  String get detailLinksIncomplete =>
      'You can\'t edit this document, so share links created by others may not be listed.';

  @override
  String get detailLinksLoadError => 'Could not load share links.';

  @override
  String get detailNoLinks => 'No share links';

  @override
  String get detailCheckUrl => 'Check the public URL in Settings.';

  @override
  String get detailNoExpiration => 'No expiration';

  @override
  String get detailDeleteLink => 'Delete link';

  @override
  String get detailCopied => 'Link copied to clipboard';

  @override
  String get detailAiSuggested => 'AI Suggested';

  @override
  String get detailAiUpload => 'AI Applied at Upload';

  @override
  String get detailAiEdits => 'AI Edits';

  @override
  String get detailCleared => 'Cleared';

  @override
  String get detailRemoveHistory => 'Remove from history';

  @override
  String get detailContent => 'Content';

  @override
  String get detailContentFind => 'Find in content';

  @override
  String get detailContentPreviousMatch => 'Previous match';

  @override
  String get detailContentNextMatch => 'Next match';

  @override
  String get detailContentCloseFind => 'Close search';

  @override
  String get detailContentNoMatches => 'No matches';

  @override
  String detailContentMatchCount(int current, int total) {
    return '$current of $total';
  }

  @override
  String detailContentMatchCountLabel(int current, int total) {
    return 'Match $current of $total';
  }

  @override
  String get previewLoading => 'Loading...';

  @override
  String get previewTitle => 'Preview';

  @override
  String get previewUnavailable => 'No preview for this file type';

  @override
  String get previewOtherApp =>
      'This document isn\'t a PDF. Share it to open it in another app.';

  @override
  String detailScanned(String date) {
    return 'Scanned $date';
  }

  @override
  String detailRotated(int degrees) {
    return 'Rotated $degrees°';
  }

  @override
  String detailField(int id) {
    return 'Field $id';
  }

  @override
  String detailExpires(String date) {
    return 'Expires: $date';
  }

  @override
  String detailEditField(String name) {
    return 'Edit $name';
  }

  @override
  String previewPages(int page, int total) {
    return 'Page $page of $total';
  }

  @override
  String get previewSearch => 'Search in document';

  @override
  String get previewSearchClose => 'Close search';

  @override
  String get previewPreviousMatch => 'Previous match';

  @override
  String get previewNextMatch => 'Next match';

  @override
  String get previewSearching => 'Searching…';

  @override
  String get previewNoMatches => 'No matches';

  @override
  String get previewNoText => 'No searchable text in this file';

  @override
  String get previewSearchFailed => 'Could not search this file';

  @override
  String previewMatchCount(int current, int total) {
    return '$current of $total';
  }

  @override
  String previewMatchCountLabel(int current, int total) {
    return 'Match $current of $total';
  }

  @override
  String previewMissingPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages could not be loaded. Search may be incomplete.',
      one: '1 page could not be loaded. Search may be incomplete.',
    );
    return '$_temp0';
  }

  @override
  String previewFileType(String extension) {
    return 'No preview for .$extension files';
  }

  @override
  String detailTitleError(String error) {
    return 'Failed to update title: $error';
  }

  @override
  String detailDateError(String error) {
    return 'Failed to update date: $error';
  }

  @override
  String detailAsnError(String error) {
    return 'Failed to update ASN: $error';
  }

  @override
  String detailMetadataError(String error) {
    return 'Failed to update details: $error';
  }

  @override
  String detailDownloadError(String error) {
    return 'Download failed: $error';
  }

  @override
  String detailSplitError(String error) {
    return 'Failed to split: $error';
  }

  @override
  String detailOpenError(String error) {
    return 'Failed to load document: $error';
  }

  @override
  String detailCompressError(String error) {
    return 'Compress failed: $error';
  }

  @override
  String detailUpdateFieldError(String error) {
    return 'Failed to update field: $error';
  }

  @override
  String detailAddFieldError(String error) {
    return 'Failed to add field: $error';
  }

  @override
  String detailNotesError(String error) {
    return 'Failed to load notes: $error';
  }

  @override
  String detailDeleteNoteError(String error) {
    return 'Failed to delete note: $error';
  }

  @override
  String detailAddNoteError(String error) {
    return 'Failed to add note: $error';
  }

  @override
  String detailCreateLinkError(String error) {
    return 'Failed to create link: $error';
  }

  @override
  String detailDeleteLinkError(String error) {
    return 'Failed to delete link: $error';
  }

  @override
  String get detailQualityLow => 'Low (smallest file)';

  @override
  String get detailQualityMedium => 'Medium';

  @override
  String get detailQualityHigh => 'High (best quality)';

  @override
  String get aiSuggest => 'Suggest with AI';

  @override
  String get aiSuggestDisclosure =>
      'Sends this document\'s text to your server\'s AI provider';

  @override
  String get aiErrorAiDisabled => 'AI is turned off on your Paperless server.';

  @override
  String get aiErrorAiMisconfigured =>
      'Your Paperless server\'s AI settings are invalid. Ask your server admin to check them.';

  @override
  String get aiErrorCannotEdit =>
      'You can\'t edit this document, so AI can\'t suggest changes to it.';

  @override
  String get aiErrorDocumentGone =>
      'This document no longer exists on the server.';

  @override
  String get aiErrorServerError =>
      'The server hit an error. Its AI service may be unreachable.';

  @override
  String get aiErrorAiRejected =>
      'The AI service rejected the request. Your server admin can find details in the Paperless logs.';

  @override
  String get aiErrorAiTimedOut => 'The AI service timed out. Try again later.';

  @override
  String get aiErrorProxyTimeout =>
      'Your server\'s proxy stopped waiting for the AI. Try again in a minute: the server may still finish and keep the answer.';

  @override
  String get aiErrorTooSlow =>
      'The AI took too long to answer. Try again later.';

  @override
  String get aiErrorLibraryUnavailable =>
      'Couldn\'t load your tags, correspondents or document types. Check your connection and try again.';

  @override
  String get aiErrorLibraryForbidden =>
      'Couldn\'t load your tags, correspondents or document types: your account isn\'t allowed to view them.';

  @override
  String get aiErrorFailed => 'Could not get AI suggestions.';

  @override
  String get aiNoChanges => 'No changes suggested';

  @override
  String get aiProgress =>
      'Asking AI for suggestions… This can take a minute or two.\n\nCancel stops waiting; the server may still finish the request.';

  @override
  String get aiUseTitle => 'Use this title';

  @override
  String get aiSuggestions => 'AI suggestions';

  @override
  String get aiNewNames => 'Not in your library';

  @override
  String get aiCreateFirst => 'Create them in Paperless first to use them.';

  @override
  String get aiNotLoaded => 'Not loaded in the app yet — try again later';

  @override
  String get aiDocumentTypes => 'Document types';

  @override
  String get aiStoragePaths => 'Storage paths';

  @override
  String get aiDateInfo => 'Info only: the document date isn\'t changed.';

  @override
  String aiDates(String value) {
    return 'Dates in the document: $value';
  }

  @override
  String aiCorrespondent(String value) {
    return 'AI suggests correspondent: $value';
  }

  @override
  String aiDocumentType(String value) {
    return 'AI suggests document type: $value';
  }

  @override
  String aiStoragePath(String value) {
    return 'AI suggests storage path: $value';
  }

  @override
  String aiItems(String kind, String names) {
    return '$kind: $names';
  }

  @override
  String get scanAddDocument => 'Add a document';

  @override
  String get scanSteps => 'Capture, confirm, upload';

  @override
  String get scanEnhancement => 'ENHANCEMENT';

  @override
  String get scanPresetSaveError =>
      'Couldn\'t save that enhancement preset. Please try again.';

  @override
  String get scanBatch => 'Batch scan';

  @override
  String get scanUploadFile => 'Upload file';

  @override
  String scanCameraError(String error) {
    return 'Scanner error: $error';
  }

  @override
  String scanPickerError(String error) {
    return 'File picker error: $error';
  }

  @override
  String get scanMixedFiles => 'Select one PDF or only image files at a time.';

  @override
  String get scanDocument => 'Scan document';

  @override
  String get scanCamera => 'Camera scan';

  @override
  String scanCaptured(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
      zero: '0 pages',
    );
    return 'Scanned $_temp0';
  }

  @override
  String get scanCrop => 'Crop';

  @override
  String get scanReset => 'Reset';

  @override
  String get scanApplyCrop => 'Apply crop';

  @override
  String scanCropError(String error) {
    return 'Crop failed: $error';
  }

  @override
  String scanPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
      zero: '0 pages',
    );
    return '$_temp0';
  }

  @override
  String scanReview(String pages) {
    return 'Review · $pages';
  }

  @override
  String get scanNoPages => 'No pages';

  @override
  String scanPage(int page) {
    return 'Page $page';
  }

  @override
  String get scanContinue => 'Continue';

  @override
  String get scanAdjust => 'Adjust enhancement & quality';

  @override
  String scanPrepareError(String error) {
    return 'Could not prepare document: $error';
  }

  @override
  String scanRotateError(String error) {
    return 'Rotate failed: $error';
  }

  @override
  String get scanLastPage => 'Cannot remove the last page';

  @override
  String get scanRemovePage => 'Remove page';

  @override
  String get scanRotateLeft => 'Rotate left';

  @override
  String get scanRotateRight => 'Rotate right';

  @override
  String get scanMoveLeft => 'Move left';

  @override
  String get scanMoveRight => 'Move right';

  @override
  String scanUnreadablePage(int page) {
    return 'Page $page could not be read, so it would be missing from the PDF. Re-scan that page and try again.';
  }

  @override
  String scanUnreadablePages(String pages) {
    return 'Pages $pages could not be read, so they would be missing from the PDF. Re-scan those pages and try again.';
  }

  @override
  String scanEnhance(int page, int total) {
    return 'Enhance ($page/$total)';
  }

  @override
  String get scanOriginal => 'Original';

  @override
  String get scanShowOriginal => 'Long press to see original';

  @override
  String scanStage(int page, String stage, int percent) {
    return 'Page $page: $stage  $percent%';
  }

  @override
  String scanProgress(int current, int total) {
    return 'Processing $current/$total pages...';
  }

  @override
  String scanPdfError(String error) {
    return 'PDF generation failed: $error';
  }

  @override
  String get scanUpload => 'Upload';

  @override
  String get scanGenerating => 'Generating PDF...';

  @override
  String scanPdfReady(String size) {
    return 'PDF ready — $size';
  }

  @override
  String get scanQuality => 'Quality';

  @override
  String scanBytes(String size) {
    return '$size B';
  }

  @override
  String scanKilobytes(String size) {
    return '$size KB';
  }

  @override
  String scanMegabytes(String size) {
    return '$size MB';
  }

  @override
  String get scanUploadSuccess => 'Document uploaded successfully!';

  @override
  String get scanUploadQueued => 'No connection — upload queued for later';

  @override
  String get scanUploadScanTitle => 'Upload Scan';

  @override
  String get scanUploadFileTitle => 'Upload File';

  @override
  String get scanUploadApplyTemplate => 'Apply template';

  @override
  String get scanUploadTitle => 'Title';

  @override
  String get scanUploadTitleHint => 'Leave empty for auto-detection';

  @override
  String get scanUploadEdit => 'Edit details';

  @override
  String get scanUploadSending => 'Uploading...';

  @override
  String get scanUploadProcessing => 'Processing document...';

  @override
  String get scanUploadSaveTemplate => 'Save as template';

  @override
  String get scanUploadNoMetadata => 'No metadata yet — add details below';

  @override
  String get scanUploadNoTemplates => 'No templates saved yet';

  @override
  String get scanUploadApplyHeading => 'Apply Template';

  @override
  String get scanUploadSaveHeading => 'Save as Template';

  @override
  String get scanUploadTemplateName => 'Template name';

  @override
  String get scanUploadTemplateExample => 'e.g. Invoice, Bank Statement';

  @override
  String scanUploadFailure(String error) {
    return 'Upload failed: $error';
  }

  @override
  String get scanUnknownError => 'Unknown error';

  @override
  String scanPreviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count scanned pages',
      one: '1 scanned page',
      zero: '0 scanned pages',
    );
    return '$_temp0';
  }

  @override
  String scanAddValue(String value) {
    return 'Add $value';
  }

  @override
  String scanTemplateAppliedWithout(String name, String items) {
    return 'Applied template \"$name\". Left out, not found on the server: $items';
  }

  @override
  String scanTemplateApplied(String name) {
    return 'Applied template \"$name\"';
  }

  @override
  String scanTemplateSaved(String name) {
    return 'Saved template \"$name\"';
  }

  @override
  String scanTemplateError(String error) {
    return 'Failed to save template: $error';
  }

  @override
  String get scanPresetNoneLabel => 'None';

  @override
  String get scanPresetAutoLabel => 'Auto';

  @override
  String get scanPresetReceiptLabel => 'Receipt';

  @override
  String get scanPresetBwTextLabel => 'B&W Text';

  @override
  String get scanPresetColorDocumentLabel => 'Color Doc';

  @override
  String get scanPresetPhotoLabel => 'Photo';

  @override
  String get scanPresetNoneDescription => 'No processing applied';

  @override
  String get scanPresetAutoDescription => 'Deskew + contrast + sharpen';

  @override
  String get scanPresetReceiptDescription =>
      'Deskew + high contrast + binarize for thermal paper';

  @override
  String get scanPresetBwTextDescription =>
      'Deskew + contrast + sharpen + binarize';

  @override
  String get scanPresetColorDocumentDescription =>
      'Deskew + contrast + sharpen, preserves color';

  @override
  String get scanPresetPhotoDescription =>
      'Light sharpen, preserves everything';

  @override
  String get scanStageReadingFile => 'Reading file';

  @override
  String get scanStageDetectingSkew => 'Detecting skew';

  @override
  String get scanStageDecoding => 'Decoding';

  @override
  String get scanStageResizing => 'Resizing';

  @override
  String get scanStageDeskewing => 'Deskewing';

  @override
  String get scanStageApplyingFilters => 'Applying filters';

  @override
  String get scanStageAdjustingContrast => 'Adjusting contrast';

  @override
  String get scanStageSharpening => 'Sharpening';

  @override
  String get scanStageRemovingShadows => 'Removing shadows';

  @override
  String get scanStageBinarizing => 'Binarizing';

  @override
  String get scanStageEncoding => 'Encoding';

  @override
  String get scanStageDone => 'Done';

  @override
  String scanPartialShare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shared files could not be read and were skipped.',
      one: '1 shared file could not be read and was skipped.',
    );
    return '$_temp0';
  }

  @override
  String scanUnreadableShare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Could not read the $count shared files. Try sharing them again from the app they came from.',
      one:
          'Could not read the shared file. Try sharing it again from the app it came from.',
    );
    return '$_temp0';
  }

  @override
  String get apiCertificate =>
      'The server\'s security certificate isn\'t trusted by this device. If your server uses a private CA, install its root certificate under Android Settings → Security → Install a certificate (CA certificate), then restart Paperless Go.';

  @override
  String get apiServerTooOld =>
      'This server is too old. Paperless Go needs Paperless-ngx 2.16 or newer.';

  @override
  String get apiAppTooOld =>
      'This server no longer supports this version of Paperless Go. Update the app.';

  @override
  String get apiVersionMismatch =>
      'The server refused the API version this app uses. Paperless Go needs Paperless-ngx 2.16 or newer. If your server is newer, update the app.';

  @override
  String get apiUnexpected => 'An unexpected error occurred.';

  @override
  String get apiSecureConnection =>
      'Could not establish a secure connection to the server.';

  @override
  String get apiTimeout =>
      'The server took too long to respond. Check your connection and try again.';

  @override
  String get apiUnreachable =>
      'Could not reach the server. Check your connection.';

  @override
  String get apiCancelled => 'The request was cancelled.';

  @override
  String get apiRejected => 'The server rejected the request.';

  @override
  String get apiExpired => 'Your session has expired. Please sign in again.';

  @override
  String get apiMissing => 'That item could not be found.';

  @override
  String get apiConflict =>
      'This conflicts with the current state — it may have changed.';

  @override
  String get apiTooLarge => 'The file is too large for the server.';

  @override
  String get apiRateLimit =>
      'Too many requests. Please wait a moment and try again.';

  @override
  String get apiServer => 'The server had a problem. Please try again.';

  @override
  String get chatServiceMissing =>
      'Paperless-AI URL not configured. Go to Settings to set it up.';

  @override
  String get chatGenerationFailed =>
      'Sorry, something went wrong while generating a response.';

  @override
  String get chatNoContent =>
      'Sorry, I couldn\'t find any content to answer your question.';

  @override
  String get uploadLocalMissing =>
      'The file is no longer available on this device.';

  @override
  String get uploadCannotQueue => 'Could not save the upload for later.';

  @override
  String get uploadTimeout =>
      'Processing timed out after 5 minutes. The document may still be processing on the server.';

  @override
  String get uploadProcessFailed => 'Upload processing failed';

  @override
  String get uploadPollAuth =>
      'Authentication error while checking status. Please re-login.';

  @override
  String get a11yRefresh => 'Refresh';

  @override
  String a11yTag(String name) {
    return '$name tag';
  }

  @override
  String a11yMoreTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more tags',
      one: '1 more tag',
    );
    return '$_temp0';
  }

  @override
  String a11yRemoveValue(String value) {
    return 'Remove $value';
  }

  @override
  String get loginShowPassword => 'Show password';

  @override
  String get loginHidePassword => 'Hide password';

  @override
  String get a11yShowOriginal => 'Show original page';

  @override
  String get a11yCropTopLeft => 'Top left crop corner';

  @override
  String get a11yCropTopRight => 'Top right crop corner';

  @override
  String get a11yCropBottomLeft => 'Bottom left crop corner';

  @override
  String get a11yCropBottomRight => 'Bottom right crop corner';

  @override
  String get a11yCropTop => 'Top crop edge';

  @override
  String get a11yCropBottom => 'Bottom crop edge';

  @override
  String get a11yCropLeft => 'Left crop edge';

  @override
  String get a11yCropRight => 'Right crop edge';

  @override
  String get a11yMoveUp => 'Move up';

  @override
  String get a11yMoveDown => 'Move down';
}
