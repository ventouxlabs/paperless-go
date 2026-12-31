import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// Button that dismisses a dialog without applying anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// Button that confirms and saves the value entered in a dialog.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// Label of a username text field.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get commonUsername;

  /// Label of a password text field.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get commonPassword;

  /// Subtitle under the app name on the login screen. Paperless-ngx is a product name.
  ///
  /// In en, this message translates to:
  /// **'Connect to your Paperless-ngx server'**
  String get loginSubtitle;

  /// Label of the login field where the user types the address of their Paperless-ngx server.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get loginServerUrlLabel;

  /// Tooltip of the button next to the server URL that checks the server can be reached.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get loginTestConnectionTooltip;

  /// Validation error when the server URL field is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter your server URL'**
  String get loginServerUrlRequired;

  /// Validation error when the server URL has no scheme. Keep https:// and http:// as is.
  ///
  /// In en, this message translates to:
  /// **'URL must start with https:// or http://'**
  String get loginServerUrlSchemeRequired;

  /// Validation error when the server URL uses plain http://. Tailscale Serve is a product name.
  ///
  /// In en, this message translates to:
  /// **'This app requires https:// — plain http:// connections are blocked. Put your server behind a reverse proxy or Tailscale Serve for a valid HTTPS address.'**
  String get loginServerUrlHttpBlocked;

  /// Validation error when the server URL cannot be parsed.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid URL'**
  String get loginServerUrlInvalid;

  /// Inline warning shown under the server URL as soon as it starts with http://.
  ///
  /// In en, this message translates to:
  /// **'http:// is blocked by this app — use https:// instead'**
  String get loginHttpWarning;

  /// Switch that replaces the username/password fields with an API token field.
  ///
  /// In en, this message translates to:
  /// **'Login with API token'**
  String get loginUseApiToken;

  /// Label of the field where the user pastes their Paperless-ngx API token.
  ///
  /// In en, this message translates to:
  /// **'API Token'**
  String get loginApiTokenLabel;

  /// Validation error when the API token field is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter your API token'**
  String get loginApiTokenRequired;

  /// Validation error when the username field is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter your username'**
  String get loginUsernameRequired;

  /// Validation error when the password field is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get loginPasswordRequired;

  /// Button that logs in to the server.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get loginSubmit;

  /// Snackbar shown when logging in fails for a reason other than bad credentials.
  ///
  /// In en, this message translates to:
  /// **'Connection error: {message}'**
  String loginConnectionError(String message);

  /// Text on the biometric lock screen shown when the app is opened.
  ///
  /// In en, this message translates to:
  /// **'Authenticate to continue'**
  String get lockSubtitle;

  /// Button on the lock screen that starts biometric authentication again.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get lockUnlock;

  /// Title of the settings screen.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Settings section heading: server, profiles and sign out.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsSectionAccount;

  /// Settings section heading: theme and start screen.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsSectionAppearance;

  /// Settings section heading: biometric lock.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSectionSecurity;

  /// Settings section heading: download folder.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get settingsSectionStorage;

  /// Settings section heading: Paperless-AI chat configuration.
  ///
  /// In en, this message translates to:
  /// **'AI Chat'**
  String get settingsSectionAiChat;

  /// Settings section heading: labels, workflows, custom fields, templates, upload queue and trash.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsSectionData;

  /// Settings section heading: app version.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsSectionAbout;

  /// Settings row showing the address of the server the user is logged in to.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get settingsServer;

  /// Shown in place of the server address when the user is not logged in.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get settingsServerNotConnected;

  /// Tooltip of the button that deletes a saved server profile.
  ///
  /// In en, this message translates to:
  /// **'Remove profile'**
  String get settingsRemoveProfileTooltip;

  /// Shown when switching to a saved server profile, or removing the active one, failed. {reason} is a full error message.
  ///
  /// In en, this message translates to:
  /// **'Could not switch to {profile}. You are still signed in to the current server. {reason}'**
  String settingsProfileSwitchFailed(String profile, String reason);

  /// Settings row that saves the current server so the user can switch back to it later.
  ///
  /// In en, this message translates to:
  /// **'Save current server as profile'**
  String get settingsSaveProfile;

  /// Title of the dialog that names a new server profile.
  ///
  /// In en, this message translates to:
  /// **'Save Server Profile'**
  String get settingsSaveProfileTitle;

  /// Label of the server profile name field.
  ///
  /// In en, this message translates to:
  /// **'Profile name'**
  String get settingsProfileNameLabel;

  /// Example value shown in the empty server profile name field.
  ///
  /// In en, this message translates to:
  /// **'e.g., Home Server'**
  String get settingsProfileNameHint;

  /// Settings row, screen title and submit button for adding another server while staying signed in.
  ///
  /// In en, this message translates to:
  /// **'Add server'**
  String get settingsAddServer;

  /// Settings row, and the confirm button of its dialog, that logs the user out.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get settingsSignOut;

  /// Title of the dialog asking the user to confirm signing out.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get settingsSignOutConfirmTitle;

  /// Body of the dialog asking the user to confirm signing out.
  ///
  /// In en, this message translates to:
  /// **'All saved servers are removed from this device. You will need to log in again.'**
  String get settingsSignOutConfirmMessage;

  /// Settings row choosing between system, light and dark theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// Theme option that follows the device's light/dark setting. Keep it short: it shares a row with two other options.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// Light theme option. Keep it short: it shares a row with two other options.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// Dark theme option. Keep it short: it shares a row with two other options.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// Settings row choosing which screen the app opens on.
  ///
  /// In en, this message translates to:
  /// **'Start screen'**
  String get settingsStartScreen;

  /// Start screen option: the list of all documents.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get settingsStartScreenLibrary;

  /// Start screen option: the inbox of documents waiting to be sorted.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get settingsStartScreenInbox;

  /// Snackbar shown when the chosen start screen could not be stored.
  ///
  /// In en, this message translates to:
  /// **'Could not save the start screen.'**
  String get settingsStartScreenSaveFailed;

  /// Switch that requires fingerprint or face unlock when the app is opened.
  ///
  /// In en, this message translates to:
  /// **'Biometric Lock'**
  String get settingsBiometricLock;

  /// Explanation under the biometric lock switch.
  ///
  /// In en, this message translates to:
  /// **'Require authentication on app launch'**
  String get settingsBiometricLockSubtitle;

  /// Snackbar shown when the user turns on the biometric lock on a device without biometrics.
  ///
  /// In en, this message translates to:
  /// **'Biometric authentication is not available on this device'**
  String get settingsBiometricUnavailable;

  /// Reason shown in the system biometric prompt when turning the lock on.
  ///
  /// In en, this message translates to:
  /// **'Verify to enable biometric lock'**
  String get settingsBiometricVerifyReason;

  /// Settings row choosing the folder where documents are saved.
  ///
  /// In en, this message translates to:
  /// **'Download folder'**
  String get settingsDownloadFolder;

  /// Shown under the download folder row when no folder is set.
  ///
  /// In en, this message translates to:
  /// **'Ask each time'**
  String get settingsDownloadFolderAskEachTime;

  /// Shown under the download folder row when Android revoked access to the chosen folder.
  ///
  /// In en, this message translates to:
  /// **'{folder} — no longer available, tap to choose again'**
  String settingsDownloadFolderUnavailable(String folder);

  /// Shown under the download folder row when its access could not be checked.
  ///
  /// In en, this message translates to:
  /// **'Could not check folder access'**
  String get settingsDownloadFolderCheckFailed;

  /// Shown under the download folder row while its access is being checked.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get settingsDownloadFolderChecking;

  /// Option in the download folder sheet that opens the folder picker.
  ///
  /// In en, this message translates to:
  /// **'Choose a different folder'**
  String get settingsDownloadFolderChooseOther;

  /// Option in the download folder sheet that clears the chosen folder.
  ///
  /// In en, this message translates to:
  /// **'Forget this folder'**
  String get settingsDownloadFolderForget;

  /// Explanation under the forget folder option. "Save to folder" is the name of a document action.
  ///
  /// In en, this message translates to:
  /// **'Save to folder will ask each time'**
  String get settingsDownloadFolderForgetSubtitle;

  /// Settings row, and title of its dialog, for the address of the Paperless-AI server. Paperless-AI is a product name.
  ///
  /// In en, this message translates to:
  /// **'Paperless-AI URL'**
  String get settingsAiUrl;

  /// Shown under the Paperless-AI URL row when no address is set.
  ///
  /// In en, this message translates to:
  /// **'Not configured'**
  String get settingsAiUrlNotConfigured;

  /// Explanation at the top of the Paperless-AI URL dialog. Keep the example address as is.
  ///
  /// In en, this message translates to:
  /// **'Enter the URL of your Paperless-AI instance (e.g., http://your-server:8083)'**
  String get settingsAiUrlDescription;

  /// Label of the address field in the Paperless-AI URL dialog.
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get settingsAiUrlFieldLabel;

  /// Error shown when verifying Paperless-AI before its address is set.
  ///
  /// In en, this message translates to:
  /// **'Set the Paperless-AI URL first.'**
  String get settingsAiUrlRequired;

  /// Settings row, and title of its dialog, for the Paperless-AI username and password.
  ///
  /// In en, this message translates to:
  /// **'Paperless-AI Credentials'**
  String get settingsAiCredentials;

  /// Shown under the Paperless-AI credentials row when credentials are saved.
  ///
  /// In en, this message translates to:
  /// **'Logged in as {username}'**
  String settingsAiLoggedInAs(String username);

  /// Shown under the Paperless-AI credentials row when none are saved.
  ///
  /// In en, this message translates to:
  /// **'Not configured (required for chat)'**
  String get settingsAiCredentialsNotConfigured;

  /// Explanation at the top of the Paperless-AI credentials dialog.
  ///
  /// In en, this message translates to:
  /// **'Enter your Paperless-AI login credentials. Required for chat.'**
  String get settingsAiCredentialsDescription;

  /// Snackbar shown when verifying Paperless-AI before credentials are saved.
  ///
  /// In en, this message translates to:
  /// **'Set your Paperless-AI credentials first.'**
  String get settingsAiCredentialsRequired;

  /// Button in the credentials dialog that checks them against Paperless-AI, then saves them.
  ///
  /// In en, this message translates to:
  /// **'Verify & save'**
  String get settingsAiVerifyAndSave;

  /// Snackbar shown after Paperless-AI credentials were checked and saved.
  ///
  /// In en, this message translates to:
  /// **'Credentials verified'**
  String get settingsAiCredentialsVerified;

  /// Settings row that checks Paperless-AI can be reached with the saved credentials.
  ///
  /// In en, this message translates to:
  /// **'Verify Connection'**
  String get settingsAiVerify;

  /// Explanation under the verify connection row.
  ///
  /// In en, this message translates to:
  /// **'Check server reachability and credentials'**
  String get settingsAiVerifySubtitle;

  /// Progress dialog shown while Paperless-AI is being checked.
  ///
  /// In en, this message translates to:
  /// **'Verifying...'**
  String get settingsAiVerifying;

  /// Snackbar shown when Paperless-AI was reached and the credentials were accepted.
  ///
  /// In en, this message translates to:
  /// **'Paperless-AI connection verified'**
  String get settingsAiVerified;

  /// Settings row opening the screen that manages tags, correspondents and document types.
  ///
  /// In en, this message translates to:
  /// **'Manage Labels'**
  String get settingsManageLabels;

  /// Explanation under the manage labels row. These are Paperless-ngx concepts.
  ///
  /// In en, this message translates to:
  /// **'Tags, correspondents, document types'**
  String get settingsManageLabelsSubtitle;

  /// Settings row opening the Paperless-ngx workflows screen.
  ///
  /// In en, this message translates to:
  /// **'Workflows'**
  String get settingsWorkflows;

  /// Explanation under the workflows row.
  ///
  /// In en, this message translates to:
  /// **'View and manage automation rules'**
  String get settingsWorkflowsSubtitle;

  /// Settings row opening the Paperless-ngx custom fields screen.
  ///
  /// In en, this message translates to:
  /// **'Custom Fields'**
  String get settingsCustomFields;

  /// Explanation under the custom fields row.
  ///
  /// In en, this message translates to:
  /// **'Create and manage field definitions'**
  String get settingsCustomFieldsSubtitle;

  /// Settings row opening the screen of saved metadata presets used when uploading.
  ///
  /// In en, this message translates to:
  /// **'Upload Templates'**
  String get settingsUploadTemplates;

  /// Explanation under the upload templates row.
  ///
  /// In en, this message translates to:
  /// **'Save metadata presets for quick upload'**
  String get settingsUploadTemplatesSubtitle;

  /// Settings row opening the list of uploads that have not reached the server yet.
  ///
  /// In en, this message translates to:
  /// **'Upload queue'**
  String get settingsUploadQueue;

  /// Shown under the upload queue row when the queue is empty.
  ///
  /// In en, this message translates to:
  /// **'Nothing waiting to upload'**
  String get settingsUploadQueueEmpty;

  /// Shown under the upload queue row: number of files waiting to upload.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} waiting to upload}}'**
  String settingsUploadQueueWaiting(int count);

  /// Shown under the upload queue row when some uploads stopped retrying and need the user.
  ///
  /// In en, this message translates to:
  /// **'{waiting} waiting · {stuck} need attention'**
  String settingsUploadQueueNeedsAttention(int waiting, int stuck);

  /// Settings row opening the trash (deleted documents).
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get settingsTrash;

  /// Explanation under the trash row.
  ///
  /// In en, this message translates to:
  /// **'View and restore deleted documents'**
  String get settingsTrashSubtitle;

  /// Recovery text when device authentication is unavailable.
  ///
  /// In en, this message translates to:
  /// **'This device cannot verify you. Signing out clears the saved session so you can log in again.'**
  String get lockCannotAuthenticate;

  /// Label for the chat service selector.
  ///
  /// In en, this message translates to:
  /// **'Chat backend'**
  String get settingsChatBackend;

  /// Placeholder while the chat preference loads.
  ///
  /// In en, this message translates to:
  /// **'Loading saved preference…'**
  String get settingsChatLoading;

  /// Chat choice that favors the built-in backend.
  ///
  /// In en, this message translates to:
  /// **'Auto (prefer Paperless native AI)'**
  String get settingsChatAuto;

  /// Chat choice restricted to the native backend.
  ///
  /// In en, this message translates to:
  /// **'Paperless native AI only'**
  String get settingsChatNative;

  /// Chat choice restricted to the separate Paperless-AI service.
  ///
  /// In en, this message translates to:
  /// **'Paperless-AI only'**
  String get settingsChatPaperlessAi;

  /// Error saving the chat choice.
  ///
  /// In en, this message translates to:
  /// **'Could not save chat backend preference.'**
  String get settingsChatSaveFailed;

  /// Status shown when the server offers native AI.
  ///
  /// In en, this message translates to:
  /// **'Paperless AI chat is available'**
  String get settingsNativeChatAvailable;

  /// Explanation for users who do not need a second server.
  ///
  /// In en, this message translates to:
  /// **'Your connected Paperless server provides AI chat. No Paperless-AI URL is required.'**
  String get settingsNativeChatDescription;

  /// Optional URL field for an alternative chat service.
  ///
  /// In en, this message translates to:
  /// **'Paperless-AI URL (optional fallback)'**
  String get settingsAiUrlFallback;

  /// Biometric grace period selector.
  ///
  /// In en, this message translates to:
  /// **'Require unlock after'**
  String get settingsUnlockAfter;

  /// Clarify that the delay does not apply to a new process.
  ///
  /// In en, this message translates to:
  /// **'Time away from the app. A fresh start always requires unlock.'**
  String get settingsUnlockAfterHint;

  /// Grace period option with no delay.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get settingsUnlockImmediately;

  /// Minutes before biometric unlock is required after leaving the app.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 minute} other{{count} minutes}}'**
  String settingsUnlockMinutes(int count);

  /// Error saving the biometric grace period.
  ///
  /// In en, this message translates to:
  /// **'Could not save unlock interval'**
  String get settingsUnlockSaveFailed;

  /// Profile-specific share address setting and dialog title.
  ///
  /// In en, this message translates to:
  /// **'Public URL for share links'**
  String get settingsShareUrlTitle;

  /// Error reading the share address.
  ///
  /// In en, this message translates to:
  /// **'Could not read share settings'**
  String get settingsShareUrlLoadFailed;

  /// Placeholder while loading the share address.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get settingsShareUrlLoading;

  /// Default when the share address is blank.
  ///
  /// In en, this message translates to:
  /// **'Use server URL'**
  String get settingsShareUrlDefault;

  /// Explain where the custom share base is used.
  ///
  /// In en, this message translates to:
  /// **'Use a trusted public address for this server. Only shared links use it. Leave blank to use the login URL.'**
  String get settingsShareUrlHint;

  /// Text field for the public base address.
  ///
  /// In en, this message translates to:
  /// **'Public URL'**
  String get settingsShareUrlLabel;

  /// Validation message for a malformed share address.
  ///
  /// In en, this message translates to:
  /// **'Enter an HTTP or HTTPS URL without credentials, query or fragment.'**
  String get settingsShareUrlInvalid;

  /// Error saving the share address.
  ///
  /// In en, this message translates to:
  /// **'Could not save public URL'**
  String get settingsShareUrlSaveFailed;

  /// Sign-in error: the server refused the username or password.
  ///
  /// In en, this message translates to:
  /// **'Invalid username or password'**
  String get loginInvalidCredentials;

  /// Sign-in error: the server refused the API token.
  ///
  /// In en, this message translates to:
  /// **'Invalid or expired token'**
  String get loginInvalidToken;

  /// Sign-in error: the server accepted the login but sent no token.
  ///
  /// In en, this message translates to:
  /// **'Paperless did not return an API token'**
  String get loginNoToken;

  /// Sign-in or connection test error with the HTTP status code.
  ///
  /// In en, this message translates to:
  /// **'Server returned HTTP {status}'**
  String loginHttpStatus(String status);

  /// Sign-in or connection test error with no known cause.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the server.'**
  String get loginConnectionFailed;

  /// SSO error. docs/sso.md is a file name; do not translate it.
  ///
  /// In en, this message translates to:
  /// **'Sign-in with the identity provider failed. Check your connection and the SSO setup in docs/sso.md.'**
  String get loginSsoFailed;

  /// SSO error for an account with two-factor login.
  ///
  /// In en, this message translates to:
  /// **'This account uses two-factor login, which SSO in the app does not support yet. Use an API token instead.'**
  String get loginSsoTwoFactor;

  /// SSO error: the account is refused or needs approval.
  ///
  /// In en, this message translates to:
  /// **'Paperless did not allow this account to sign in. Ask your Paperless admin.'**
  String get loginSsoNotAllowed;

  /// SSO error. docs/sso.md is a file name; do not translate it.
  ///
  /// In en, this message translates to:
  /// **'The identity provider client does not match Paperless. Check the SSO setup in docs/sso.md.'**
  String get loginSsoClientMismatch;

  /// Browser login button. Keep the provider name unchanged.
  ///
  /// In en, this message translates to:
  /// **'Sign in with {provider}'**
  String loginWithProvider(String provider);

  /// Disclosure for advanced browser sign-in options.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get loginAdvanced;

  /// OIDC public application identifier.
  ///
  /// In en, this message translates to:
  /// **'App client ID'**
  String get loginClientId;

  /// When to fill in the Dex application identifier.
  ///
  /// In en, this message translates to:
  /// **'Only for Dex cross-client setups. Leave empty otherwise.'**
  String get loginClientIdHint;

  /// Title of the successful upload notification.
  ///
  /// In en, this message translates to:
  /// **'Document processed'**
  String get uploadCompleteTitle;

  /// Successful upload notification body.
  ///
  /// In en, this message translates to:
  /// **'Your document has been added to Paperless.'**
  String get uploadCompleteBody;

  /// Title of the failed upload notification.
  ///
  /// In en, this message translates to:
  /// **'Document processing failed'**
  String get uploadFailedTitle;

  /// Generic notification that keeps server details inside the app.
  ///
  /// In en, this message translates to:
  /// **'Check your library before trying the upload again.'**
  String get uploadFailedBody;

  /// Android channel for successful uploads.
  ///
  /// In en, this message translates to:
  /// **'Upload Complete'**
  String get uploadCompleteChannel;

  /// Description in Android notification settings.
  ///
  /// In en, this message translates to:
  /// **'Notifications when document uploads complete'**
  String get uploadCompleteChannelDescription;

  /// Android channel for upload status.
  ///
  /// In en, this message translates to:
  /// **'Upload Status'**
  String get uploadStatusChannel;

  /// Description of the upload status channel in Android settings.
  ///
  /// In en, this message translates to:
  /// **'Notifications about document upload status'**
  String get uploadStatusChannelDescription;

  /// Button after a list fails to load.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// Delete the selected item.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// Open Android sharing options.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get commonShare;

  /// Save a file to Android storage.
  ///
  /// In en, this message translates to:
  /// **'Save to folder'**
  String get commonSaveToFolder;

  /// Clear active filters or search text.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// Open document search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get commonSearch;

  /// Document metadata heading or button.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get commonDetails;

  /// Document correspondent field.
  ///
  /// In en, this message translates to:
  /// **'Correspondent'**
  String get commonCorrespondent;

  /// Document classification field.
  ///
  /// In en, this message translates to:
  /// **'Document Type'**
  String get commonDocumentType;

  /// Document tags field.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get commonTags;

  /// Safe title replacing private document metadata.
  ///
  /// In en, this message translates to:
  /// **'Locked document'**
  String get commonLockedDocument;

  /// Tag filter placeholder.
  ///
  /// In en, this message translates to:
  /// **'Search tags...'**
  String get commonSearchTags;

  /// Update error with server message.
  ///
  /// In en, this message translates to:
  /// **'Failed to update: {error}'**
  String commonFailedUpdate(String error);

  /// Deletion error with server message.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete: {error}'**
  String commonFailedDelete(String error);

  /// Saving error with server message.
  ///
  /// In en, this message translates to:
  /// **'Failed to save: {error}'**
  String commonFailedSave(String error);

  /// List of files that failed to download.
  ///
  /// In en, this message translates to:
  /// **'Failed to download: {names}'**
  String commonFailedDownload(String names);

  /// Paginated list error.
  ///
  /// In en, this message translates to:
  /// **'Failed to load more: {error}'**
  String commonFailedLoadMore(String error);

  /// Count of selected documents.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 selected} other{{count} selected}}'**
  String commonSelected(int count);

  /// Unknown app route.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get navNotFound;

  /// Return to the default screen.
  ///
  /// In en, this message translates to:
  /// **'Go home'**
  String get navHome;

  /// Invalid workflow link.
  ///
  /// In en, this message translates to:
  /// **'Invalid workflow ID'**
  String get navWorkflowId;

  /// Missing annotation data.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get navNoData;

  /// Invalid similar-document link.
  ///
  /// In en, this message translates to:
  /// **'Invalid ID'**
  String get navInvalidId;

  /// Missing scan preview images.
  ///
  /// In en, this message translates to:
  /// **'No images provided'**
  String get navNoImages;

  /// Missing upload data.
  ///
  /// In en, this message translates to:
  /// **'No upload data provided'**
  String get navNoUpload;

  /// Invalid document link.
  ///
  /// In en, this message translates to:
  /// **'Invalid document ID'**
  String get navDocumentId;

  /// Fallback title in document chat.
  ///
  /// In en, this message translates to:
  /// **'Document {id}'**
  String navDocument(int id);

  /// Offline banner.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get navOffline;

  /// Document list tab and heading.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get navLibrary;

  /// Inbox navigation tab.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get navInbox;

  /// Accessibility label for the scan button.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get navScan;

  /// AI chat navigation tab.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get navChat;

  /// Biometric export prompt.
  ///
  /// In en, this message translates to:
  /// **'Authenticate to export locked document'**
  String get libraryExportReason;

  /// Biometric merge prompt.
  ///
  /// In en, this message translates to:
  /// **'Authenticate to merge locked document'**
  String get libraryMergeReason;

  /// Export denied.
  ///
  /// In en, this message translates to:
  /// **'Authentication required to export a locked document'**
  String get libraryExportRequired;

  /// Merge denied.
  ///
  /// In en, this message translates to:
  /// **'Authentication required to merge a locked document'**
  String get libraryMergeRequired;

  /// Sharing error.
  ///
  /// In en, this message translates to:
  /// **'Failed to share: {error}'**
  String libraryShareFailed(String error);

  /// Enter selection mode.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get librarySelect;

  /// Library document count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No documents} one{1 document} other{{count} documents}}'**
  String libraryCount(int count);

  /// Exit selection mode.
  ///
  /// In en, this message translates to:
  /// **'Cancel selection'**
  String get libraryCancelSelection;

  /// Document list error heading.
  ///
  /// In en, this message translates to:
  /// **'Failed to load documents'**
  String get libraryLoadFailed;

  /// Fallback server error detail.
  ///
  /// In en, this message translates to:
  /// **'Failed to load documents.'**
  String get libraryLoadError;

  /// Confirm bulk share.
  ///
  /// In en, this message translates to:
  /// **'Share documents?'**
  String get libraryShareTitle;

  /// Download before sharing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Sharing this document requires downloading it. Continue?} other{Sharing {count} documents requires downloading them all. Continue?}}'**
  String libraryShareConfirm(int count);

  /// Confirm bulk save.
  ///
  /// In en, this message translates to:
  /// **'Save documents?'**
  String get librarySaveTitle;

  /// Download before saving.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Saving this document requires downloading it. Continue?} other{Saving {count} documents requires downloading them all. Continue?}}'**
  String librarySaveConfirm(int count);

  /// Search entry in library.
  ///
  /// In en, this message translates to:
  /// **'Search documents'**
  String get librarySearch;

  /// Open filters.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get libraryFilter;

  /// Stamp on filtered empty list.
  ///
  /// In en, this message translates to:
  /// **'NO MATCHES'**
  String get libraryNoMatchesStamp;

  /// Stamp on empty library.
  ///
  /// In en, this message translates to:
  /// **'EMPTY'**
  String get libraryEmptyStamp;

  /// Filtered list heading.
  ///
  /// In en, this message translates to:
  /// **'No documents found'**
  String get libraryNoMatches;

  /// Empty library heading.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get libraryEmpty;

  /// Empty filtered list guidance.
  ///
  /// In en, this message translates to:
  /// **'Try adjusting your filters'**
  String get libraryAdjustFilters;

  /// Empty library guidance.
  ///
  /// In en, this message translates to:
  /// **'Upload a document to get started'**
  String get libraryUploadFirst;

  /// Reset document list.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get libraryClearFilters;

  /// Fallback spoken document title.
  ///
  /// In en, this message translates to:
  /// **'Untitled document'**
  String get libraryUntitled;

  /// Accessibility hint for a document card.
  ///
  /// In en, this message translates to:
  /// **'Open document'**
  String get libraryOpen;

  /// Accessibility hint for long press.
  ///
  /// In en, this message translates to:
  /// **'Show actions'**
  String get libraryActions;

  /// Document creation sort.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get filterNewest;

  /// Document creation sort.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get filterOldest;

  /// Sort by date added.
  ///
  /// In en, this message translates to:
  /// **'Recently added'**
  String get filterAdded;

  /// Sort by ascending title.
  ///
  /// In en, this message translates to:
  /// **'Title A-Z'**
  String get filterTitleAsc;

  /// Sort by descending title.
  ///
  /// In en, this message translates to:
  /// **'Title Z-A'**
  String get filterTitleDesc;

  /// Sort by archive serial number.
  ///
  /// In en, this message translates to:
  /// **'ASN'**
  String get filterAsn;

  /// Document filter sheet heading.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filterTitle;

  /// Remove all filters.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get filterClear;

  /// Sort order selector.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get filterSort;

  /// Could not load filter choices.
  ///
  /// In en, this message translates to:
  /// **'Failed to load'**
  String get filterFailed;

  /// Creation date range.
  ///
  /// In en, this message translates to:
  /// **'Created Date'**
  String get filterCreated;

  /// Start of date range.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get filterFrom;

  /// End of date range.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get filterTo;

  /// Confirm filter changes.
  ///
  /// In en, this message translates to:
  /// **'Apply Filters'**
  String get filterApply;

  /// Date chooser accessibility label.
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get filterDate;

  /// Unrestricted date boundary.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get filterAny;

  /// Create a saved filter.
  ///
  /// In en, this message translates to:
  /// **'Save as view'**
  String get viewSave;

  /// Saved view name field.
  ///
  /// In en, this message translates to:
  /// **'View name'**
  String get viewName;

  /// Example saved view name.
  ///
  /// In en, this message translates to:
  /// **'e.g. Invoices 2024'**
  String get viewHint;

  /// Saved view visibility.
  ///
  /// In en, this message translates to:
  /// **'Show in sidebar'**
  String get viewSidebar;

  /// Saved view visibility.
  ///
  /// In en, this message translates to:
  /// **'Show on dashboard'**
  String get viewDashboard;

  /// Saved view confirmation.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" saved'**
  String viewSaved(String name);

  /// Saved view error.
  ///
  /// In en, this message translates to:
  /// **'Failed to save view: {error}'**
  String viewSaveFailed(String error);

  /// Rename a saved view.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get viewRename;

  /// Delete saved view title.
  ///
  /// In en, this message translates to:
  /// **'Delete view?'**
  String get viewDelete;

  /// Delete saved view warning.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This cannot be undone.'**
  String viewDeleteConfirm(String name);

  /// Deleted saved view confirmation.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" deleted'**
  String viewDeleted(String name);

  /// Saved view rename dialog.
  ///
  /// In en, this message translates to:
  /// **'Rename view'**
  String get viewRenameTitle;

  /// Field for new view name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get viewNewName;

  /// Renamed saved view confirmation.
  ///
  /// In en, this message translates to:
  /// **'Renamed to \"{name}\"'**
  String viewRenamed(String name);

  /// Saved view rename error.
  ///
  /// In en, this message translates to:
  /// **'Failed to rename: {error}'**
  String viewRenameFailed(String error);

  /// Inbox screen title.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get inboxTitle;

  /// Unfiled document count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{All caught up} one{1 to sort} other{{count} to sort}}'**
  String inboxCount(int count);

  /// Hides the documents now in the inbox and shows only new ones.
  ///
  /// In en, this message translates to:
  /// **'Start fresh'**
  String get inboxStartFresh;

  /// Brings back the documents hidden by Start fresh.
  ///
  /// In en, this message translates to:
  /// **'Show all documents'**
  String get inboxShowAll;

  /// Title of the offer to start fresh, shown when the inbox is very full.
  ///
  /// In en, this message translates to:
  /// **'A lot to sort?'**
  String get inboxOfferTitle;

  /// Explains the offer to start fresh.
  ///
  /// In en, this message translates to:
  /// **'Start fresh to see only documents added from now on. Nothing changes in Paperless, and you can bring the others back at any time.'**
  String get inboxOfferBody;

  /// Confirms Start fresh.
  ///
  /// In en, this message translates to:
  /// **'Showing only documents added from now on'**
  String get inboxStartedFresh;

  /// Confirms Show all documents.
  ///
  /// In en, this message translates to:
  /// **'Showing all documents'**
  String get inboxShowingAll;

  /// Start fresh or Show all documents failed.
  ///
  /// In en, this message translates to:
  /// **'This choice could not be saved'**
  String get inboxStartNotSaved;

  /// Undo or Save was pressed after switching to another server or signing out.
  ///
  /// In en, this message translates to:
  /// **'Not changed: this document is on another server'**
  String get inboxServerChanged;

  /// Shown under the inbox title when the number of hidden documents is not known.
  ///
  /// In en, this message translates to:
  /// **'Older documents hidden'**
  String get inboxOlderHidden;

  /// Shown under the inbox title: how many documents Start fresh hides.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 older document hidden} other{{count} older documents hidden}}'**
  String inboxOlderCount(int count);

  /// Fallback inbox error.
  ///
  /// In en, this message translates to:
  /// **'Failed to load inbox.'**
  String get inboxLoadError;

  /// Biometric opening prompt.
  ///
  /// In en, this message translates to:
  /// **'Authenticate to open locked document'**
  String get inboxUnlock;

  /// Cannot open locked document.
  ///
  /// In en, this message translates to:
  /// **'Authentication required for locked documents'**
  String get inboxUnlockRequired;

  /// Filed document confirmation with masked title when locked.
  ///
  /// In en, this message translates to:
  /// **'Filed \"{title}\"'**
  String inboxFiled(String title);

  /// Undo filing.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get inboxUndo;

  /// Filing error.
  ///
  /// In en, this message translates to:
  /// **'Failed to file: {error}'**
  String inboxFileFailed(String error);

  /// Edit document metadata.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get inboxEdit;

  /// Accept suggestions and file.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get inboxAccept;

  /// Loading document suggestions.
  ///
  /// In en, this message translates to:
  /// **'Reading document…'**
  String get inboxReading;

  /// Accept files the document unchanged.
  ///
  /// In en, this message translates to:
  /// **'No suggestions — accept just files it'**
  String get inboxNoSuggestions;

  /// File without applying edits.
  ///
  /// In en, this message translates to:
  /// **'Remove from inbox without changes'**
  String get inboxRemove;

  /// Metadata updated.
  ///
  /// In en, this message translates to:
  /// **'Document updated'**
  String get inboxUpdated;

  /// Could not remove from inbox.
  ///
  /// In en, this message translates to:
  /// **'Failed to remove: {error}'**
  String inboxRemoveFailed(String error);

  /// Empty inbox stamp.
  ///
  /// In en, this message translates to:
  /// **'ALL CAUGHT UP'**
  String get inboxStamp;

  /// Empty inbox heading.
  ///
  /// In en, this message translates to:
  /// **'Nothing to sort'**
  String get inboxEmpty;

  /// Empty inbox hint.
  ///
  /// In en, this message translates to:
  /// **'New documents land here first.'**
  String get inboxHint;

  /// Start scanning.
  ///
  /// In en, this message translates to:
  /// **'Scan something'**
  String get inboxScan;

  /// Inbox error heading.
  ///
  /// In en, this message translates to:
  /// **'Failed to load inbox'**
  String get inboxLoadFailed;

  /// Full text search field.
  ///
  /// In en, this message translates to:
  /// **'Search documents…'**
  String get searchHint;

  /// Empty search results.
  ///
  /// In en, this message translates to:
  /// **'No results for \"{query}\"'**
  String searchEmpty(String query);

  /// Empty search guidance.
  ///
  /// In en, this message translates to:
  /// **'Check your spelling or try different keywords'**
  String get searchTryAgain;

  /// Search result count for the typed query.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 result} other{{count} results}} for \"{query}\"'**
  String searchResults(int count, String query);

  /// Search request error.
  ///
  /// In en, this message translates to:
  /// **'Search failed: {error}'**
  String searchFailed(String error);

  /// Idle search heading.
  ///
  /// In en, this message translates to:
  /// **'Search your documents'**
  String get searchTitle;

  /// Idle search guidance.
  ///
  /// In en, this message translates to:
  /// **'Full-text search across all documents'**
  String get searchDescription;

  /// Similar results title.
  ///
  /// In en, this message translates to:
  /// **'Similar Documents'**
  String get searchSimilar;

  /// Similarity search error.
  ///
  /// In en, this message translates to:
  /// **'Failed to find similar documents'**
  String get searchSimilarFailed;

  /// No similar documents available.
  ///
  /// In en, this message translates to:
  /// **'No similar documents found'**
  String get searchSimilarEmpty;

  /// Empty similarity results hint.
  ///
  /// In en, this message translates to:
  /// **'Nothing in your library resembles this document yet.'**
  String get searchSimilarHint;

  /// Deletion date unavailable.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get trashDeleted;

  /// Deletion date in local time.
  ///
  /// In en, this message translates to:
  /// **'Deleted {date}'**
  String trashDeletedOn(String date);

  /// Restore toolbar action.
  ///
  /// In en, this message translates to:
  /// **'Restore selected'**
  String get trashRestoreSelected;

  /// Irreversible deletion action.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get trashPermanent;

  /// Trash screen heading.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trashTitle;

  /// Trash error heading.
  ///
  /// In en, this message translates to:
  /// **'Failed to load trash'**
  String get trashLoadFailed;

  /// Empty trash heading.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty'**
  String get trashEmptyTitle;

  /// Empty trash hint.
  ///
  /// In en, this message translates to:
  /// **'Deleted documents will appear here'**
  String get trashEmptyHint;

  /// Restore a document.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get trashRestore;

  /// Restored document count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 document restored} other{{count} documents restored}}'**
  String trashRestored(int count);

  /// Trash restore error.
  ///
  /// In en, this message translates to:
  /// **'Failed to restore documents: {error}'**
  String trashRestoreFailed(String error);

  /// Irreversible delete dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently?'**
  String get trashConfirmTitle;

  /// Permanent deletion warning.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Permanently delete 1 document?} other{Permanently delete {count} documents?}} This cannot be undone.'**
  String trashConfirm(int count);

  /// Permanent deletion confirmation.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 document permanently deleted} other{{count} documents permanently deleted}}'**
  String trashRemoved(int count);

  /// Permanent deletion error.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete documents: {error}'**
  String trashFailed(String error);

  /// Unset optional metadata field.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get metadataNone;

  /// Document storage path field.
  ///
  /// In en, this message translates to:
  /// **'Storage Path'**
  String get metadataStorage;

  /// Document date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get metadataDate;

  /// Date inferred by the server.
  ///
  /// In en, this message translates to:
  /// **'Auto-detect'**
  String get metadataAuto;

  /// Error loading available tags.
  ///
  /// In en, this message translates to:
  /// **'Failed to load tags'**
  String get metadataTagsError;

  /// Filter available tags.
  ///
  /// In en, this message translates to:
  /// **'Search tags to add…'**
  String get metadataSearchTags;

  /// No assigned tags.
  ///
  /// In en, this message translates to:
  /// **'No tags selected'**
  String get metadataNoTags;

  /// Suggested metadata indicator.
  ///
  /// In en, this message translates to:
  /// **'Suggested'**
  String get metadataSuggested;

  /// Exit bulk action mode.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get bulkClear;

  /// Edit selection.
  ///
  /// In en, this message translates to:
  /// **'Edit metadata'**
  String get bulkEdit;

  /// Bulk menu.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get bulkMore;

  /// Remove tags from selection.
  ///
  /// In en, this message translates to:
  /// **'Remove tags'**
  String get bulkRemoveTags;

  /// Set storage for selection.
  ///
  /// In en, this message translates to:
  /// **'Set storage path'**
  String get bulkSetStorage;

  /// Merge selected documents.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get bulkMerge;

  /// Rotate selected documents.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get bulkRotate;

  /// Repeat text recognition.
  ///
  /// In en, this message translates to:
  /// **'Re-run OCR'**
  String get bulkOcr;

  /// Selection metadata heading.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Editing 1 document} other{Editing {count} documents}}'**
  String bulkEditing(int count);

  /// Failed field within a list of errors.
  ///
  /// In en, this message translates to:
  /// **'correspondent ({error})'**
  String bulkCorrespondentError(String error);

  /// Failed field within a list of errors.
  ///
  /// In en, this message translates to:
  /// **'document type ({error})'**
  String bulkTypeError(String error);

  /// Failed field within a list of errors.
  ///
  /// In en, this message translates to:
  /// **'tags ({error})'**
  String bulkTagError(String error);

  /// Updated selection count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 document updated} other{{count} documents updated}}'**
  String bulkUpdated(int count);

  /// Bulk tag removal title.
  ///
  /// In en, this message translates to:
  /// **'Remove Tags'**
  String get bulkTagsTitle;

  /// Button with selected tag count.
  ///
  /// In en, this message translates to:
  /// **'Remove ({count})'**
  String bulkRemove(int count);

  /// Tag removal result.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Tags removed from 1 document} other{Tags removed from {count} documents}}'**
  String bulkTagsRemoved(int count);

  /// Tag removal failure.
  ///
  /// In en, this message translates to:
  /// **'Failed to remove tags: {error}'**
  String bulkTagsFailed(String error);

  /// Bulk storage picker heading.
  ///
  /// In en, this message translates to:
  /// **'Set Storage Path'**
  String get bulkStorageTitle;

  /// Storage update result.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Storage path set on 1 document} other{Storage path set on {count} documents}}'**
  String bulkStorageSet(int count);

  /// Storage update error.
  ///
  /// In en, this message translates to:
  /// **'Failed to set storage path: {error}'**
  String bulkStorageFailed(String error);

  /// Merge warning title.
  ///
  /// In en, this message translates to:
  /// **'Merge documents?'**
  String get bulkMergeTitle;

  /// Merge warning for at least two documents.
  ///
  /// In en, this message translates to:
  /// **'Merge {count} documents into one? The first selected document will be the primary.'**
  String bulkMergeQuestion(int count);

  /// Merge completion.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 document merged} other{{count} documents merged}}'**
  String bulkMerged(int count);

  /// Merge failure.
  ///
  /// In en, this message translates to:
  /// **'Failed to merge: {error}'**
  String bulkMergeFailed(String error);

  /// Choose a rotation.
  ///
  /// In en, this message translates to:
  /// **'Rotate documents'**
  String get bulkRotateTitle;

  /// Clockwise rotation option.
  ///
  /// In en, this message translates to:
  /// **'90 degrees clockwise'**
  String get bulkRotate90;

  /// Half turn option.
  ///
  /// In en, this message translates to:
  /// **'180 degrees'**
  String get bulkRotate180;

  /// Clockwise rotation option.
  ///
  /// In en, this message translates to:
  /// **'270 degrees clockwise'**
  String get bulkRotate270;

  /// Rotation completion.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 document rotated} other{{count} documents rotated}}'**
  String bulkRotated(int count);

  /// Rotation failure.
  ///
  /// In en, this message translates to:
  /// **'Failed to rotate: {error}'**
  String bulkRotateFailed(String error);

  /// Text recognition warning.
  ///
  /// In en, this message translates to:
  /// **'Re-run OCR?'**
  String get bulkOcrTitle;

  /// Confirm repeating OCR.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Re-run OCR on 1 document?} other{Re-run OCR on {count} documents?}} This may take a while.'**
  String bulkOcrConfirm(int count);

  /// Text recognition queued.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{OCR re-run started for 1 document} other{OCR re-run started for {count} documents}}'**
  String bulkOcrStarted(int count);

  /// Text recognition failure.
  ///
  /// In en, this message translates to:
  /// **'Failed to re-run OCR: {error}'**
  String bulkOcrFailed(String error);

  /// Confirm soft deletion.
  ///
  /// In en, this message translates to:
  /// **'Move to trash?'**
  String get bulkTrashTitle;

  /// Soft delete warning.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Move 1 document to trash?} other{Move {count} documents to trash?}}'**
  String bulkTrashConfirm(int count);

  /// Soft delete action.
  ///
  /// In en, this message translates to:
  /// **'Move to trash'**
  String get bulkTrash;

  /// Soft delete completion.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 document moved to trash} other{{count} documents moved to trash}}'**
  String bulkTrashed(int count);

  /// Search storage paths.
  ///
  /// In en, this message translates to:
  /// **'Search...'**
  String get bulkSearch;

  /// Failed upload banner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 upload never reached your server} other{{count} uploads never reached your server}}'**
  String queueNotDelivered(int count);

  /// Open the list of pending uploads.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get queueView;

  /// Open failed uploads.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get queueReview;

  /// Dismiss upload warning.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get queueDismiss;

  /// Pending upload banner.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 upload not sent yet} other{{count} uploads not sent yet}}'**
  String queuePending(int count);

  /// Accessibility hint after pending count.
  ///
  /// In en, this message translates to:
  /// **'{label}. View upload queue'**
  String queueOpen(String label);

  /// First export dialog.
  ///
  /// In en, this message translates to:
  /// **'Choose a download folder'**
  String get exportChoose;

  /// Folder access lost.
  ///
  /// In en, this message translates to:
  /// **'Download folder unavailable'**
  String get exportUnavailable;

  /// Explain remembered export destination.
  ///
  /// In en, this message translates to:
  /// **'Pick a folder to save files into. It will be remembered for next time.'**
  String get exportHint;

  /// Folder access recovery.
  ///
  /// In en, this message translates to:
  /// **'Access to \"{folder}\" was revoked or the folder was removed. Pick a folder again.'**
  String exportLost(String folder);

  /// Fallback to sharing.
  ///
  /// In en, this message translates to:
  /// **'Share instead'**
  String get exportShare;

  /// Show system folder picker.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get exportFolder;

  /// Export failure.
  ///
  /// In en, this message translates to:
  /// **'Could not save to {folder}: {error}'**
  String exportFailed(String folder, String error);

  /// Single file saved.
  ///
  /// In en, this message translates to:
  /// **'Saved {name} to {folder}'**
  String exportSavedOne(String name, String folder);

  /// Files saved to folder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 file saved} other{Saved {count} files}} to {folder}'**
  String exportSaved(int count, String folder);

  /// Partial batch result.
  ///
  /// In en, this message translates to:
  /// **'Saved {count} to {folder}, {failed} failed'**
  String exportPartial(int count, String folder, int failed);

  /// AI chat screen. Document
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get chatDefaultDocument;

  /// AI chat screen. Document Chat
  ///
  /// In en, this message translates to:
  /// **'Document Chat'**
  String get chatDocumentTitle;

  /// AI chat screen. AI Chat
  ///
  /// In en, this message translates to:
  /// **'AI Chat'**
  String get chatAiTitle;

  /// AI chat screen. More
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get chatMore;

  /// AI chat screen. Clear chat
  ///
  /// In en, this message translates to:
  /// **'Clear chat'**
  String get chatClear;

  /// AI chat screen. AI Chat not configured
  ///
  /// In en, this message translates to:
  /// **'AI Chat not configured'**
  String get chatNotConfigured;

  /// AI chat screen. Enable AI on your Paperless server, or set up a Paperless-AI URL in settings to start chatting about your documents.
  ///
  /// In en, this message translates to:
  /// **'Enable AI on your Paperless server, or set up a Paperless-AI URL in settings to start chatting about your documents.'**
  String get chatConfigure;

  /// AI chat screen. Open Settings
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get chatOpenSettings;

  /// AI chat screen. Ask questions about this document
  ///
  /// In en, this message translates to:
  /// **'Ask questions about this document'**
  String get chatDocumentHeading;

  /// AI chat screen. Ask about your documents
  ///
  /// In en, this message translates to:
  /// **'Ask about your documents'**
  String get chatLibraryHeading;

  /// AI chat screen. Chat with AI to understand, summarize, and explore this document.
  ///
  /// In en, this message translates to:
  /// **'Chat with AI to understand, summarize, and explore this document.'**
  String get chatDocumentIntro;

  /// AI chat screen. Chat with AI to search, summarize, and understand your documents.
  ///
  /// In en, this message translates to:
  /// **'Chat with AI to search, summarize, and understand your documents.'**
  String get chatLibraryIntro;

  /// AI chat screen. Each question is answered independently, so include any context you need.
  ///
  /// In en, this message translates to:
  /// **'Each question is answered independently, so include any context you need.'**
  String get chatIndependent;

  /// AI chat screen. Summarize this document
  ///
  /// In en, this message translates to:
  /// **'Summarize this document'**
  String get chatSummarizeDocument;

  /// AI chat screen. What are the key points?
  ///
  /// In en, this message translates to:
  /// **'What are the key points?'**
  String get chatKeyPoints;

  /// AI chat screen. Extract important dates
  ///
  /// In en, this message translates to:
  /// **'Extract important dates'**
  String get chatDates;

  /// AI chat screen. Summarize recent invoices
  ///
  /// In en, this message translates to:
  /// **'Summarize recent invoices'**
  String get chatInvoices;

  /// AI chat screen. What tax documents do I have?
  ///
  /// In en, this message translates to:
  /// **'What tax documents do I have?'**
  String get chatTaxes;

  /// AI chat screen. Find contracts expiring soon
  ///
  /// In en, this message translates to:
  /// **'Find contracts expiring soon'**
  String get chatContracts;

  /// AI chat screen. Thinking...
  ///
  /// In en, this message translates to:
  /// **'Thinking...'**
  String get chatThinking;

  /// AI chat screen. Ask about this document...
  ///
  /// In en, this message translates to:
  /// **'Ask about this document...'**
  String get chatDocumentHint;

  /// AI chat screen. Ask about your documents...
  ///
  /// In en, this message translates to:
  /// **'Ask about your documents...'**
  String get chatLibraryHint;

  /// AI chat screen. Send
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// AI chat screen. Stop
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get chatStop;

  /// AI chat screen. Referenced documents:
  ///
  /// In en, this message translates to:
  /// **'Referenced documents:'**
  String get chatReferences;

  /// Maximum question length for the native Paperless chat service.
  ///
  /// In en, this message translates to:
  /// **'Native chat questions can be at most {limit} characters.'**
  String chatLimit(int limit);

  /// Dashboard screen. Dashboard
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboardHeading;

  /// Dashboard screen. Search
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get dashboardSearch;

  /// Dashboard screen. Failed to load statistics
  ///
  /// In en, this message translates to:
  /// **'Failed to load statistics'**
  String get dashboardFailed;

  /// Dashboard screen. Documents
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get dashboardDocuments;

  /// Dashboard screen. Tags
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get dashboardTags;

  /// Dashboard screen. Correspondents
  ///
  /// In en, this message translates to:
  /// **'Correspondents'**
  String get dashboardCorrespondents;

  /// Dashboard screen. Document Types
  ///
  /// In en, this message translates to:
  /// **'Document Types'**
  String get dashboardTypes;

  /// Dashboard screen. Storage Paths
  ///
  /// In en, this message translates to:
  /// **'Storage Paths'**
  String get dashboardPaths;

  /// Name field for a label or custom field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get commonName;

  /// Confirm creating a label or custom field.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get commonCreate;

  /// List loading failure followed by a server error on its own line.
  ///
  /// In en, this message translates to:
  /// **'Failed to load\n{error}'**
  String commonLoadFailed(String error);

  /// Fallback when the server error has no specific message.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred.'**
  String get commonUnexpectedError;

  /// Title of the label management screen.
  ///
  /// In en, this message translates to:
  /// **'Labels'**
  String get labelsTitle;

  /// Correspondent management tab.
  ///
  /// In en, this message translates to:
  /// **'Correspondents'**
  String get labelsCorrespondents;

  /// Document type management tab.
  ///
  /// In en, this message translates to:
  /// **'Doc Types'**
  String get labelsTypes;

  /// Storage path management tab.
  ///
  /// In en, this message translates to:
  /// **'Paths'**
  String get labelsPaths;

  /// Number of documents assigned to a label.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0 documents} one{1 document} other{{count} documents}}'**
  String labelsCount(int count);

  /// Localized document count followed by the server storage path.
  ///
  /// In en, this message translates to:
  /// **'{documents} — {path}'**
  String labelsPathSummary(String documents, String path);

  /// Empty tag list heading.
  ///
  /// In en, this message translates to:
  /// **'No tags'**
  String get labelsNoTags;

  /// Empty tag list guidance.
  ///
  /// In en, this message translates to:
  /// **'Tags help you organize and find documents quickly'**
  String get labelsTagsHint;

  /// Empty correspondent list heading.
  ///
  /// In en, this message translates to:
  /// **'No correspondents'**
  String get labelsNoCorrespondents;

  /// Empty correspondent list guidance.
  ///
  /// In en, this message translates to:
  /// **'Track who sent or received your documents'**
  String get labelsCorrespondentsHint;

  /// Empty document type list heading.
  ///
  /// In en, this message translates to:
  /// **'No document types'**
  String get labelsNoTypes;

  /// Empty document type list guidance.
  ///
  /// In en, this message translates to:
  /// **'Categorize documents by type for easier filtering'**
  String get labelsTypesHint;

  /// Empty storage path list heading.
  ///
  /// In en, this message translates to:
  /// **'No storage paths'**
  String get labelsNoPaths;

  /// Empty storage path list guidance.
  ///
  /// In en, this message translates to:
  /// **'Control where documents are stored on disk'**
  String get labelsPathsHint;

  /// New tag dialog title.
  ///
  /// In en, this message translates to:
  /// **'Create Tag'**
  String get labelsCreateTag;

  /// Edit tag dialog title.
  ///
  /// In en, this message translates to:
  /// **'Edit Tag'**
  String get labelsEditTag;

  /// Delete tag dialog title.
  ///
  /// In en, this message translates to:
  /// **'Delete Tag?'**
  String get labelsDeleteTag;

  /// Tag color field with a hexadecimal example.
  ///
  /// In en, this message translates to:
  /// **'Color (hex, e.g. #ff0000)'**
  String get labelsColor;

  /// New correspondent dialog title.
  ///
  /// In en, this message translates to:
  /// **'Create Correspondent'**
  String get labelsCreateCorrespondent;

  /// Edit correspondent dialog title.
  ///
  /// In en, this message translates to:
  /// **'Edit Correspondent'**
  String get labelsEditCorrespondent;

  /// Delete correspondent dialog title.
  ///
  /// In en, this message translates to:
  /// **'Delete Correspondent?'**
  String get labelsDeleteCorrespondent;

  /// New document type dialog title.
  ///
  /// In en, this message translates to:
  /// **'Create Document Type'**
  String get labelsCreateType;

  /// Edit document type dialog title.
  ///
  /// In en, this message translates to:
  /// **'Edit Document Type'**
  String get labelsEditType;

  /// Delete document type dialog title.
  ///
  /// In en, this message translates to:
  /// **'Delete Document Type?'**
  String get labelsDeleteType;

  /// New storage path dialog title.
  ///
  /// In en, this message translates to:
  /// **'Create Storage Path'**
  String get labelsCreatePath;

  /// Edit storage path dialog title.
  ///
  /// In en, this message translates to:
  /// **'Edit Storage Path'**
  String get labelsEditPath;

  /// Delete storage path dialog title.
  ///
  /// In en, this message translates to:
  /// **'Delete Storage Path?'**
  String get labelsDeletePath;

  /// Storage path template input.
  ///
  /// In en, this message translates to:
  /// **'Path'**
  String get labelsPath;

  /// Example with Paperless path tokens that must stay unchanged.
  ///
  /// In en, this message translates to:
  /// **'e.g. {example}'**
  String labelsPathExample(String example);

  /// Irreversible removal of a named tag, correspondent, document type or path.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This cannot be undone.'**
  String labelsDeleteConfirm(String name);

  /// Label creation or edit error.
  ///
  /// In en, this message translates to:
  /// **'Failed: {error}'**
  String labelsSaveFailed(String error);

  /// Label deletion error.
  ///
  /// In en, this message translates to:
  /// **'Delete failed: {error}'**
  String labelsDeleteFailed(String error);

  /// Empty custom field list heading.
  ///
  /// In en, this message translates to:
  /// **'No custom fields defined'**
  String get customFieldsEmpty;

  /// Empty custom field list guidance.
  ///
  /// In en, this message translates to:
  /// **'Tap + to create one'**
  String get customFieldsHint;

  /// Delete button on a custom field row.
  ///
  /// In en, this message translates to:
  /// **'Delete field'**
  String get customFieldsDeleteTooltip;

  /// Number of choices available for a select field.
  ///
  /// In en, this message translates to:
  /// **'Select · {count, plural, =0{0 options} one{1 option} other{{count} options}}'**
  String customFieldsOptionsCount(int count);

  /// New field dialog title.
  ///
  /// In en, this message translates to:
  /// **'Create Custom Field'**
  String get customFieldsCreate;

  /// Custom field type picker.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get customFieldsType;

  /// Input for the choices in a select field.
  ///
  /// In en, this message translates to:
  /// **'Options (comma-separated)'**
  String get customFieldsOptions;

  /// Example of comma-separated choices.
  ///
  /// In en, this message translates to:
  /// **'e.g. Option A, Option B, Option C'**
  String get customFieldsExample;

  /// Creation confirmation.
  ///
  /// In en, this message translates to:
  /// **'Custom field created'**
  String get customFieldsCreated;

  /// Custom field creation error.
  ///
  /// In en, this message translates to:
  /// **'Failed to create: {error}'**
  String customFieldsCreateFailed(String error);

  /// Custom field rename dialog title.
  ///
  /// In en, this message translates to:
  /// **'Rename Field'**
  String get customFieldsRename;

  /// Rename confirmation.
  ///
  /// In en, this message translates to:
  /// **'Field renamed'**
  String get customFieldsRenamed;

  /// Custom field rename error.
  ///
  /// In en, this message translates to:
  /// **'Failed to rename: {error}'**
  String customFieldsRenameFailed(String error);

  /// Custom field deletion dialog title.
  ///
  /// In en, this message translates to:
  /// **'Delete Custom Field?'**
  String get customFieldsDelete;

  /// Permanent deletion warning for a named field.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This will remove the field from all documents and cannot be undone.'**
  String customFieldsDeleteConfirm(String name);

  /// Deletion confirmation.
  ///
  /// In en, this message translates to:
  /// **'Custom field deleted'**
  String get customFieldsDeleted;

  /// Free text field type.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get customFieldsText;

  /// Web address field type.
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get customFieldsUrl;

  /// Date field type.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get customFieldsDate;

  /// True or false field type.
  ///
  /// In en, this message translates to:
  /// **'Boolean'**
  String get customFieldsBoolean;

  /// Integer field type.
  ///
  /// In en, this message translates to:
  /// **'Integer'**
  String get customFieldsInteger;

  /// Floating-point field type.
  ///
  /// In en, this message translates to:
  /// **'Float'**
  String get customFieldsFloat;

  /// Currency amount field type.
  ///
  /// In en, this message translates to:
  /// **'Monetary'**
  String get customFieldsMonetary;

  /// Link to a document in Paperless.
  ///
  /// In en, this message translates to:
  /// **'Document Link'**
  String get customFieldsLink;

  /// Field with predefined options.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get customFieldsSelect;

  /// Upload template management. No templates yet
  ///
  /// In en, this message translates to:
  /// **'No templates yet'**
  String get templateNoTemplatesYet;

  /// Upload template management. Tap + to create one, or use "Save as template" on the upload screen
  ///
  /// In en, this message translates to:
  /// **'Tap + to create one, or use \"Save as template\" on the upload screen'**
  String get templateEmptyHint;

  /// Upload template management. Correspondent set
  ///
  /// In en, this message translates to:
  /// **'Correspondent set'**
  String get templateCorrespondentSet;

  /// Upload template management. Doc type set
  ///
  /// In en, this message translates to:
  /// **'Doc type set'**
  String get templateDocTypeSet;

  /// Upload template management. Storage path set
  ///
  /// In en, this message translates to:
  /// **'Storage path set'**
  String get templateStoragePathSet;

  /// Upload template management. No metadata
  ///
  /// In en, this message translates to:
  /// **'No metadata'**
  String get templateNoMetadata;

  /// Upload template management. Create Template
  ///
  /// In en, this message translates to:
  /// **'Create Template'**
  String get templateCreateTitle;

  /// Upload template management. e.g. Invoice, Bank Statement
  ///
  /// In en, this message translates to:
  /// **'e.g. Invoice, Bank Statement'**
  String get templateNameHint;

  /// Upload template management. Template created
  ///
  /// In en, this message translates to:
  /// **'Template created'**
  String get templateCreated;

  /// Upload template management. Rename Template
  ///
  /// In en, this message translates to:
  /// **'Rename Template'**
  String get templateRenameTitle;

  /// Upload template management. Template renamed
  ///
  /// In en, this message translates to:
  /// **'Template renamed'**
  String get templateRenamed;

  /// Upload template management. Delete Template?
  ///
  /// In en, this message translates to:
  /// **'Delete Template?'**
  String get templateDeleteTitle;

  /// Upload template management. Template deleted
  ///
  /// In en, this message translates to:
  /// **'Template deleted'**
  String get templateDeleted;

  /// Workflow management. Workflow
  ///
  /// In en, this message translates to:
  /// **'Workflow'**
  String get workflowTitle;

  /// Workflow management. Workflow not found
  ///
  /// In en, this message translates to:
  /// **'Workflow not found'**
  String get workflowNotFound;

  /// Workflow management. Status:
  ///
  /// In en, this message translates to:
  /// **'Status: '**
  String get workflowStatus;

  /// Workflow management. Enabled
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get workflowEnabled;

  /// Workflow management. Disabled
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get workflowDisabled;

  /// Workflow management. Triggers
  ///
  /// In en, this message translates to:
  /// **'Triggers'**
  String get workflowTriggers;

  /// Workflow management. No triggers
  ///
  /// In en, this message translates to:
  /// **'No triggers'**
  String get workflowNoTriggers;

  /// Workflow management. Actions
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get workflowActions;

  /// Workflow management. No actions
  ///
  /// In en, this message translates to:
  /// **'No actions'**
  String get workflowNoActions;

  /// Workflow management. Delete Workflow?
  ///
  /// In en, this message translates to:
  /// **'Delete Workflow?'**
  String get workflowDeleteTitle;

  /// Workflow management. Workflow deleted
  ///
  /// In en, this message translates to:
  /// **'Workflow deleted'**
  String get workflowDeleted;

  /// Workflow management. Type
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get workflowType;

  /// Workflow management. Sources
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get workflowSources;

  /// Workflow management. Match
  ///
  /// In en, this message translates to:
  /// **'Match'**
  String get workflowMatch;

  /// Workflow management. Algorithm
  ///
  /// In en, this message translates to:
  /// **'Algorithm'**
  String get workflowAlgorithm;

  /// Workflow management. Case insensitive
  ///
  /// In en, this message translates to:
  /// **'Case insensitive'**
  String get workflowCaseInsensitive;

  /// Workflow management. Yes
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get workflowYes;

  /// Workflow management. Filename filter
  ///
  /// In en, this message translates to:
  /// **'Filename filter'**
  String get workflowFilenameFilter;

  /// Workflow management. Path filter
  ///
  /// In en, this message translates to:
  /// **'Path filter'**
  String get workflowPathFilter;

  /// Workflow management. Filter tags
  ///
  /// In en, this message translates to:
  /// **'Filter tags'**
  String get workflowFilterTags;

  /// Workflow management. Filter correspondent
  ///
  /// In en, this message translates to:
  /// **'Filter correspondent'**
  String get workflowFilterCorrespondent;

  /// Workflow management. Filter doc type
  ///
  /// In en, this message translates to:
  /// **'Filter doc type'**
  String get workflowFilterDocType;

  /// Workflow management. Assign title
  ///
  /// In en, this message translates to:
  /// **'Assign title'**
  String get workflowAssignTitle;

  /// Workflow management. Assign tags
  ///
  /// In en, this message translates to:
  /// **'Assign tags'**
  String get workflowAssignTags;

  /// Workflow management. Assign correspondent
  ///
  /// In en, this message translates to:
  /// **'Assign correspondent'**
  String get workflowAssignCorrespondent;

  /// Workflow management. Assign doc type
  ///
  /// In en, this message translates to:
  /// **'Assign doc type'**
  String get workflowAssignDocType;

  /// Workflow management. Assign storage path
  ///
  /// In en, this message translates to:
  /// **'Assign storage path'**
  String get workflowAssignStoragePath;

  /// Workflow management. No workflows configured
  ///
  /// In en, this message translates to:
  /// **'No workflows configured'**
  String get workflowNoWorkflowsConfigured;

  /// Workflow management. Workflows are created in the Paperless-ngx web UI
  ///
  /// In en, this message translates to:
  /// **'Workflows are created in the Paperless-ngx web UI'**
  String get workflowEmptyHint;

  /// Workflow management. Consumption
  ///
  /// In en, this message translates to:
  /// **'Consumption'**
  String get workflowConsumption;

  /// Workflow management. Document Added
  ///
  /// In en, this message translates to:
  /// **'Document Added'**
  String get workflowDocumentAdded;

  /// Workflow management. Document Updated
  ///
  /// In en, this message translates to:
  /// **'Document Updated'**
  String get workflowDocumentUpdated;

  /// Workflow management. Removal
  ///
  /// In en, this message translates to:
  /// **'Removal'**
  String get workflowRemoval;

  /// Workflow management. Scheduled
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get workflowScheduled;

  /// Workflow management. Unknown
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get workflowUnknown;

  /// Workflow management. Assignment
  ///
  /// In en, this message translates to:
  /// **'Assignment'**
  String get workflowAssignment;

  /// Workflow management. Email
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get workflowEmail;

  /// Workflow management. Consume Folder
  ///
  /// In en, this message translates to:
  /// **'Consume Folder'**
  String get workflowConsumeFolder;

  /// Workflow management. API Upload
  ///
  /// In en, this message translates to:
  /// **'API Upload'**
  String get workflowApiUpload;

  /// Workflow management. Mail Fetch
  ///
  /// In en, this message translates to:
  /// **'Mail Fetch'**
  String get workflowMailFetch;

  /// Workflow management. None
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get workflowNone;

  /// Workflow management. Any word
  ///
  /// In en, this message translates to:
  /// **'Any word'**
  String get workflowAnyWord;

  /// Workflow management. All words
  ///
  /// In en, this message translates to:
  /// **'All words'**
  String get workflowAllWords;

  /// Workflow management. Exact match
  ///
  /// In en, this message translates to:
  /// **'Exact match'**
  String get workflowExactMatch;

  /// Workflow management. RegEx
  ///
  /// In en, this message translates to:
  /// **'RegEx'**
  String get workflowRegex;

  /// Workflow management. Fuzzy
  ///
  /// In en, this message translates to:
  /// **'Fuzzy'**
  String get workflowFuzzy;

  /// Workflow management. Auto
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get workflowAuto;

  /// Workflow management. Failed to load
  /// {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to load\n{error}'**
  String workflowOrTemplateLoadError(String error);

  /// Workflow management. Delete "{name}"? This cannot be undone.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This cannot be undone.'**
  String workflowOrTemplateConfirmDelete(String name);

  /// Upload template management. {count, plural, =1{1 tag} other{{count} tags}}
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tag} other{{count} tags}}'**
  String templateTags(int count);

  /// Workflow management. {count, plural, =1{1 trigger} other{{count} triggers}}
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 trigger} other{{count} triggers}}'**
  String workflowTriggersCount(int count);

  /// Workflow management. {count, plural, =1{1 action} other{{count} actions}}
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 action} other{{count} actions}}'**
  String workflowActionsCount(int count);

  /// Upload template management. Failed to create: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to create: {error}'**
  String templateCreateError(String error);

  /// Upload template management. Failed to rename: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to rename: {error}'**
  String templateRenameError(String error);

  /// Upload template management. Failed to delete: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to delete: {error}'**
  String templateDeleteError(String error);

  /// Workflow management. Failed to delete workflow: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to delete workflow: {error}'**
  String workflowDeleteError(String error);

  /// Workflow management. Failed to update workflow: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to update workflow: {error}'**
  String workflowUpdateError(String error);

  /// Toolbar action affecting failed uploads across all profiles.
  ///
  /// In en, this message translates to:
  /// **'Delete all failed'**
  String get queueDeleteAll;

  /// Error loading the local upload queue.
  ///
  /// In en, this message translates to:
  /// **'Could not read the queue'**
  String get queueReadError;

  /// How to retry reading the queue.
  ///
  /// In en, this message translates to:
  /// **'Reopen this screen to try again.'**
  String get queueReopen;

  /// Empty upload queue heading.
  ///
  /// In en, this message translates to:
  /// **'Nothing waiting'**
  String get queueEmpty;

  /// Empty queue guidance.
  ///
  /// In en, this message translates to:
  /// **'Documents you share or scan while offline will appear here until they reach your server.'**
  String get queueEmptyHint;

  /// Cross-profile deletion warning with the affected server addresses.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} of them was queued for a different server} other{{count} of them were queued for a different server}} ({servers}).'**
  String queueOtherWarning(int count, String servers);

  /// Warn that failed rows created before server profiles have an unknown destination.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} was queued before server profiles existed, so there is no record of where it belongs.} other{{count} were queued before server profiles existed, so there is no record of where they belong.}}'**
  String queueLegacyWarning(int count);

  /// Bulk deletion dialog heading.
  ///
  /// In en, this message translates to:
  /// **'Delete {count, plural, one{{count} failed upload} other{{count} failed uploads}}?'**
  String queueDeleteFailed(int count);

  /// Explain potential loss of the last copy before bulk deletion.
  ///
  /// In en, this message translates to:
  /// **'Their files are deleted from this device. If a document was only ever shared into Paperless Go, this is the last copy of it.'**
  String get queueBulkConsequence;

  /// Actual failed uploads removed after confirmation.
  ///
  /// In en, this message translates to:
  /// **'Deleted {count, plural, one{{count} failed upload} other{{count} failed uploads}}.'**
  String queueDeleted(int count);

  /// Current upload status and the localized date it entered the queue.
  ///
  /// In en, this message translates to:
  /// **'{status} · queued {date}'**
  String queueStatusDate(String status, String date);

  /// Original server for an upload belonging to another profile.
  ///
  /// In en, this message translates to:
  /// **'Queued for'**
  String get queueDestination;

  /// Fallback for a missing destination.
  ///
  /// In en, this message translates to:
  /// **'an unknown server'**
  String get queueUnknownServer;

  /// Explanation on a legacy upload.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get queueNote;

  /// Explains why a queued upload waits, and what the Retry button does for it.
  ///
  /// In en, this message translates to:
  /// **'Queued for another account on this server.'**
  String get queueOtherAccountNote;

  /// Title of the dialog before retrying a queued upload of another account.
  ///
  /// In en, this message translates to:
  /// **'Send with the current account?'**
  String get queueReassignTitle;

  /// Explains what sending another account's queued upload does.
  ///
  /// In en, this message translates to:
  /// **'This upload was queued for another account on this server. It would be added under the account you are signed in to now.'**
  String get queueReassignBody;

  /// Button that sends another account's queued upload with the current account.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get queueReassignConfirm;

  /// Recovery instructions for an upload without a known destination.
  ///
  /// In en, this message translates to:
  /// **'This upload predates server profiles, so Paperless Go will not guess which server it belongs to. Delete it and share the document again.'**
  String get queueLegacyNote;

  /// Number of attempts for one upload.
  ///
  /// In en, this message translates to:
  /// **'Attempts'**
  String get queueAttempts;

  /// Confirmation after asking to retry.
  ///
  /// In en, this message translates to:
  /// **'Retrying…'**
  String get queueRetryStarted;

  /// Single upload deletion dialog title.
  ///
  /// In en, this message translates to:
  /// **'Delete this upload?'**
  String get queueDeleteOne;

  /// Warn that deleting this upload may remove the last copy.
  ///
  /// In en, this message translates to:
  /// **'The file is deleted from this device. If this document was only ever shared into Paperless Go, this is the last copy of it.'**
  String get queueSingleConsequence;

  /// Upload waiting for its first attempt.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get queueWaiting;

  /// Upload with retries remaining.
  ///
  /// In en, this message translates to:
  /// **'Retrying'**
  String get queueRetrying;

  /// Upload with no automatic retries remaining.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get queueFailed;

  /// Upload waiting for a different server profile.
  ///
  /// In en, this message translates to:
  /// **'Queued for another server'**
  String get queueOtherServer;

  /// Legacy upload without a server profile.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get queueNeedsAttention;

  /// Explain why storage is still used by unreadable queue rows.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} queued item is damaged and cannot be read. Its file is still on this device. Clearing the app\'s storage is the only way to reclaim it.} other{{count} queued items are damaged and cannot be read. Their files are still on this device. Clearing the app\'s storage is the only way to reclaim them.}}'**
  String queueUnreadable(int count);

  /// Explain why abandoned uploads are retained on the device.
  ///
  /// In en, this message translates to:
  /// **'Paperless Go keeps the file for an upload it has given up on, rather than deleting it — it may be the only copy of that document. Delete them here once you no longer need them.'**
  String get queueRetention;

  /// Historical retention event where the file was removed.
  ///
  /// In en, this message translates to:
  /// **'Stopped trying after waiting too long to reach it, and the file was deleted from this device to free up storage.'**
  String get queueErrorReleased;

  /// Retention timeout without a file deletion.
  ///
  /// In en, this message translates to:
  /// **'Stopped trying after waiting too long to reach it.'**
  String get queueErrorAbandoned;

  /// Missing queued file.
  ///
  /// In en, this message translates to:
  /// **'The file is no longer on this device.'**
  String get queueErrorMissing;

  /// Unreadable tags.
  ///
  /// In en, this message translates to:
  /// **'The saved tags for this document could not be read.'**
  String get queueErrorTags;

  /// Network failure reaching the server.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server.'**
  String get queueErrorUnreachable;

  /// Host lookup failed.
  ///
  /// In en, this message translates to:
  /// **'Could not find that server address.'**
  String get queueErrorLookup;

  /// Connection or response timeout.
  ///
  /// In en, this message translates to:
  /// **'The server took too long to respond.'**
  String get queueErrorTimeout;

  /// Upload send timeout.
  ///
  /// In en, this message translates to:
  /// **'The upload timed out.'**
  String get queueErrorSend;

  /// Missing session during upload.
  ///
  /// In en, this message translates to:
  /// **'You were not signed in.'**
  String get queueErrorSignedOut;

  /// Upload returned HTTP 401.
  ///
  /// In en, this message translates to:
  /// **'Your server rejected the sign-in for this upload.'**
  String get queueErrorUnauthorized;

  /// Upload returned HTTP 403.
  ///
  /// In en, this message translates to:
  /// **'Your account is not allowed to upload this document.'**
  String get queueErrorForbidden;

  /// Upload returned HTTP 413.
  ///
  /// In en, this message translates to:
  /// **'The server rejected this document as too large.'**
  String get queueErrorTooLarge;

  /// Upload returned HTTP 500.
  ///
  /// In en, this message translates to:
  /// **'The server had a problem accepting this document.'**
  String get queueErrorServer;

  /// Fallback summary without raw diagnostic details.
  ///
  /// In en, this message translates to:
  /// **'The upload did not complete.'**
  String get queueErrorGeneric;

  /// PDF export progress message.
  ///
  /// In en, this message translates to:
  /// **'Saving annotated PDF...'**
  String get annotateSaving;

  /// Could not share the annotated PDF.
  ///
  /// In en, this message translates to:
  /// **'Share failed: {error}'**
  String annotateShareFailed(String error);

  /// Could not save the annotated PDF.
  ///
  /// In en, this message translates to:
  /// **'Save failed: {error}'**
  String annotateSaveFailed(String error);

  /// Undo the last annotation.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get annotateUndo;

  /// Redo the last undone annotation.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get annotateRedo;

  /// PDF rendering failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load PDF'**
  String get annotateLoadFailed;

  /// No pages to annotate.
  ///
  /// In en, this message translates to:
  /// **'No pages found'**
  String get annotateNoPages;

  /// Current page number and total PDF pages.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {total}'**
  String annotatePage(int page, int total);

  /// Freehand drawing tool.
  ///
  /// In en, this message translates to:
  /// **'Pen'**
  String get annotatePen;

  /// Highlight tool.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get annotateHighlight;

  /// Cover part of the page with a black mark.
  ///
  /// In en, this message translates to:
  /// **'Redact'**
  String get annotateRedact;

  /// Remove a drawn annotation.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get annotateEraser;

  /// Accessible color swatch number starting at one.
  ///
  /// In en, this message translates to:
  /// **'Color {index}'**
  String annotateColor(int index);

  /// Accessible stroke width choice.
  ///
  /// In en, this message translates to:
  /// **'Stroke width {width}'**
  String annotateWidth(int width);

  /// Document details. Authenticate to view locked document
  ///
  /// In en, this message translates to:
  /// **'Authenticate to view locked document'**
  String get detailAuthReason;

  /// Document details. This document is locked
  ///
  /// In en, this message translates to:
  /// **'This document is locked'**
  String get detailLockedMessage;

  /// Document details. Authenticate
  ///
  /// In en, this message translates to:
  /// **'Authenticate'**
  String get detailAuthenticate;

  /// Document details. Failed to load document
  ///
  /// In en, this message translates to:
  /// **'Failed to load document'**
  String get detailLoadError;

  /// Document details. Preview document
  ///
  /// In en, this message translates to:
  /// **'Preview document'**
  String get detailPreview;

  /// Document details. Title
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get detailTitle;

  /// Document details. Use as created
  ///
  /// In en, this message translates to:
  /// **'Use as created'**
  String get detailUseCreated;

  /// Document details. Archive Serial Number
  ///
  /// In en, this message translates to:
  /// **'Archive Serial Number'**
  String get detailAsn;

  /// Document details. Not set
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get detailNotSet;

  /// Document details. Edit ASN
  ///
  /// In en, this message translates to:
  /// **'Edit ASN'**
  String get detailEditAsn;

  /// Document details. Archive serial number
  ///
  /// In en, this message translates to:
  /// **'Archive serial number'**
  String get detailAsnHint;

  /// Document details. Leave empty to clear
  ///
  /// In en, this message translates to:
  /// **'Leave empty to clear'**
  String get detailAsnClear;

  /// Document details. Invalid number
  ///
  /// In en, this message translates to:
  /// **'Invalid number'**
  String get detailInvalidNumber;

  /// Document details. View
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get detailView;

  /// Document details. Preview PDF
  ///
  /// In en, this message translates to:
  /// **'Preview PDF'**
  String get detailPreviewPdf;

  /// Document details. Chat about document
  ///
  /// In en, this message translates to:
  /// **'Chat about document'**
  String get detailChat;

  /// Document details. More like this
  ///
  /// In en, this message translates to:
  /// **'More like this'**
  String get detailSimilar;

  /// Document details. Split document
  ///
  /// In en, this message translates to:
  /// **'Split document'**
  String get detailSplitDocument;

  /// Document details. Annotate
  ///
  /// In en, this message translates to:
  /// **'Annotate'**
  String get detailAnnotate;

  /// Document details. Export
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get detailExport;

  /// Document details. Compress & Share
  ///
  /// In en, this message translates to:
  /// **'Compress & Share'**
  String get detailCompressShare;

  /// Document details. Compress & Save
  ///
  /// In en, this message translates to:
  /// **'Compress & Save'**
  String get detailCompressSave;

  /// Actions sheet entry and dialog title. Shares a copy of the PDF that needs a password to open.
  ///
  /// In en, this message translates to:
  /// **'Password Protect & Share'**
  String get detailProtectShare;

  /// Explanation in the Password Protect & Share dialog.
  ///
  /// In en, this message translates to:
  /// **'The shared copy only opens with this password, and a forgotten password cannot be recovered. Its pages become images, so text can no longer be selected or searched and links stop working.'**
  String get detailProtectNotice;

  /// Label of the second password field in the Password Protect & Share dialog.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get detailProtectConfirm;

  /// Validation error in the Password Protect & Share dialog when the password is empty.
  ///
  /// In en, this message translates to:
  /// **'Enter a password'**
  String get detailProtectEmpty;

  /// Validation error in the Password Protect & Share dialog when the two fields differ.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match'**
  String get detailProtectMismatch;

  /// Validation error in the Password Protect & Share dialog for characters that PDF viewers handle differently, such as emoji or Cyrillic.
  ///
  /// In en, this message translates to:
  /// **'Use only Latin letters, digits and common symbols'**
  String get detailProtectUnsupported;

  /// Tooltip of the button that reveals the password.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get detailProtectShow;

  /// Tooltip of the button that obscures the password.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get detailProtectHide;

  /// Progress message while the encrypted copy is made.
  ///
  /// In en, this message translates to:
  /// **'Protecting...'**
  String get detailProtecting;

  /// Error when the server sent a file that is not a PDF.
  ///
  /// In en, this message translates to:
  /// **'This document isn\'t a PDF, so it can\'t be password protected.'**
  String get detailProtectNotPdf;

  /// Error when the encrypted copy could not be made or shared.
  ///
  /// In en, this message translates to:
  /// **'Password protection failed: {error}'**
  String detailProtectError(String error);

  /// Document details. Manage
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get detailManage;

  /// Document details. Remove Lock
  ///
  /// In en, this message translates to:
  /// **'Remove Lock'**
  String get detailRemoveLock;

  /// Document details. Lock Document
  ///
  /// In en, this message translates to:
  /// **'Lock Document'**
  String get detailLock;

  /// Document details. Rotate 90° CW
  ///
  /// In en, this message translates to:
  /// **'Rotate 90° CW'**
  String get detailRotateRight;

  /// Document details. Rotate 180°
  ///
  /// In en, this message translates to:
  /// **'Rotate 180°'**
  String get detailRotateHalf;

  /// Document details. Rotate 90° CCW
  ///
  /// In en, this message translates to:
  /// **'Rotate 90° CCW'**
  String get detailRotateLeft;

  /// Document details. Document locked
  ///
  /// In en, this message translates to:
  /// **'Document locked'**
  String get detailLocked;

  /// Document details. Unlock document
  ///
  /// In en, this message translates to:
  /// **'Unlock document'**
  String get detailUnlockReason;

  /// Document details. Document unlocked
  ///
  /// In en, this message translates to:
  /// **'Document unlocked'**
  String get detailUnlocked;

  /// Document details. Downloading...
  ///
  /// In en, this message translates to:
  /// **'Downloading...'**
  String get detailDownloading;

  /// Document details. Page ranges
  ///
  /// In en, this message translates to:
  /// **'Page ranges'**
  String get detailPageRanges;

  /// Document details. e.g. 1-3, 4-6
  ///
  /// In en, this message translates to:
  /// **'e.g. 1-3, 4-6'**
  String get detailPageRangesHint;

  /// Document details. Split
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get detailSplit;

  /// Document details. Document split successfully
  ///
  /// In en, this message translates to:
  /// **'Document split successfully'**
  String get detailSplitDone;

  /// Document details. Select compression quality
  ///
  /// In en, this message translates to:
  /// **'Select compression quality'**
  String get detailQuality;

  /// Document details. Compressing...
  ///
  /// In en, this message translates to:
  /// **'Compressing...'**
  String get detailCompressing;

  /// Document details. The document will be moved to the trash. You can restore it later.
  ///
  /// In en, this message translates to:
  /// **'The document will be moved to the trash. You can restore it later.'**
  String get detailTrashMessage;

  /// Document details. Created
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get detailCreated;

  /// Document details. Edit details
  ///
  /// In en, this message translates to:
  /// **'Edit details'**
  String get detailEditDetails;

  /// Document details. No custom fields configured on this server
  ///
  /// In en, this message translates to:
  /// **'No custom fields configured on this server'**
  String get detailNoFields;

  /// Document details. No values set — tap + to add
  ///
  /// In en, this message translates to:
  /// **'No values set — tap + to add'**
  String get detailNoValues;

  /// Document details. All custom fields already assigned
  ///
  /// In en, this message translates to:
  /// **'All custom fields already assigned'**
  String get detailAllFields;

  /// Document details. Add Custom Field
  ///
  /// In en, this message translates to:
  /// **'Add Custom Field'**
  String get detailAddField;

  /// Document details. No
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get detailNo;

  /// Document details. Notes
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get detailNotes;

  /// Document details. No notes yet
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get detailNoNotes;

  /// Document details. Add Note
  ///
  /// In en, this message translates to:
  /// **'Add Note'**
  String get detailAddNote;

  /// Document details. Enter note...
  ///
  /// In en, this message translates to:
  /// **'Enter note...'**
  String get detailNoteHint;

  /// Document details. Add
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get detailAdd;

  /// Document details. Share link created
  ///
  /// In en, this message translates to:
  /// **'Share link created'**
  String get detailLinkCreated;

  /// Document details. Share link deleted
  ///
  /// In en, this message translates to:
  /// **'Share link deleted'**
  String get detailLinkDeleted;

  /// Document details. Could not read share link settings.
  ///
  /// In en, this message translates to:
  /// **'Could not read share link settings.'**
  String get detailShareSettingsError;

  /// Document details. Share Links
  ///
  /// In en, this message translates to:
  /// **'Share Links'**
  String get detailLinks;

  /// Document details. Add share link
  ///
  /// In en, this message translates to:
  /// **'Add share link'**
  String get detailAddLink;

  /// Share link dialog. Label of the lifetime choice
  ///
  /// In en, this message translates to:
  /// **'Expires'**
  String get detailLinkExpiry;

  /// Share link dialog. Lifetime choice in days
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String detailLinkDays(int count);

  /// Share link dialog. The link does not expire
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get detailLinkNever;

  /// Share link dialog. Label of the choice between archive and original file
  ///
  /// In en, this message translates to:
  /// **'File version'**
  String get detailLinkFileVersion;

  /// Share link dialog. The archived (processed) file of the document
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get detailLinkArchive;

  /// Share link dialog. The originally uploaded file of the document
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get detailLinkOriginal;

  /// Share link dialog. Why Archive cannot be chosen
  ///
  /// In en, this message translates to:
  /// **'This document has no archived version, so the link shares the original file.'**
  String get detailLinkNoArchive;

  /// Document details. A share link whose expiry has passed
  ///
  /// In en, this message translates to:
  /// **'Expired on {date}'**
  String detailExpiredOn(String date);

  /// Document details. The server sent a share link expiry that cannot be read
  ///
  /// In en, this message translates to:
  /// **'Expiry date unknown'**
  String get detailExpiryUnknown;

  /// Shown above the share links when the server only lists the user's own (documents/document_detail_screen.dart).
  ///
  /// In en, this message translates to:
  /// **'You can\'t edit this document, so share links created by others may not be listed.'**
  String get detailLinksIncomplete;

  /// Shown instead of the share links when loading them fails (documents/document_detail_screen.dart).
  ///
  /// In en, this message translates to:
  /// **'Could not load share links.'**
  String get detailLinksLoadError;

  /// Document details. No share links
  ///
  /// In en, this message translates to:
  /// **'No share links'**
  String get detailNoLinks;

  /// Document details. Check the public URL in Settings.
  ///
  /// In en, this message translates to:
  /// **'Check the public URL in Settings.'**
  String get detailCheckUrl;

  /// Document details. No expiration
  ///
  /// In en, this message translates to:
  /// **'No expiration'**
  String get detailNoExpiration;

  /// Document details. Delete link
  ///
  /// In en, this message translates to:
  /// **'Delete link'**
  String get detailDeleteLink;

  /// Document details. Link copied to clipboard
  ///
  /// In en, this message translates to:
  /// **'Link copied to clipboard'**
  String get detailCopied;

  /// Document details. AI Suggested
  ///
  /// In en, this message translates to:
  /// **'AI Suggested'**
  String get detailAiSuggested;

  /// Document details. AI Applied at Upload
  ///
  /// In en, this message translates to:
  /// **'AI Applied at Upload'**
  String get detailAiUpload;

  /// Document details. AI Edits
  ///
  /// In en, this message translates to:
  /// **'AI Edits'**
  String get detailAiEdits;

  /// Document details. Cleared
  ///
  /// In en, this message translates to:
  /// **'Cleared'**
  String get detailCleared;

  /// Document details. Remove from history
  ///
  /// In en, this message translates to:
  /// **'Remove from history'**
  String get detailRemoveHistory;

  /// Document details. Content
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get detailContent;

  /// Document details. Tooltip of the button that opens the search in the document's text, and hint of its text field.
  ///
  /// In en, this message translates to:
  /// **'Find in content'**
  String get detailContentFind;

  /// Document details. Tooltip of the button that goes to the previous match in the document's text.
  ///
  /// In en, this message translates to:
  /// **'Previous match'**
  String get detailContentPreviousMatch;

  /// Document details. Tooltip of the button that goes to the next match in the document's text.
  ///
  /// In en, this message translates to:
  /// **'Next match'**
  String get detailContentNextMatch;

  /// Document details. Tooltip of the button that closes the search in the document's text.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get detailContentCloseFind;

  /// Document details. Shown when the document's text does not contain the search term.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get detailContentNoMatches;

  /// Document details. Position of the current match among all matches in the document's text, such as 3 of 12.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String detailContentMatchCount(int current, int total);

  /// Document details. Position of the current match, as spoken by a screen reader.
  ///
  /// In en, this message translates to:
  /// **'Match {current} of {total}'**
  String detailContentMatchCountLabel(int current, int total);

  /// Document preview. Loading...
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get previewLoading;

  /// Document preview. Preview
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get previewTitle;

  /// Document preview. No preview for this file type
  ///
  /// In en, this message translates to:
  /// **'No preview for this file type'**
  String get previewUnavailable;

  /// Document preview. This document isn't a PDF. Share it to open it in another app.
  ///
  /// In en, this message translates to:
  /// **'This document isn\'t a PDF. Share it to open it in another app.'**
  String get previewOtherApp;

  /// Document details. Scanned {date}
  ///
  /// In en, this message translates to:
  /// **'Scanned {date}'**
  String detailScanned(String date);

  /// Document details. Rotated {degrees}°
  ///
  /// In en, this message translates to:
  /// **'Rotated {degrees}°'**
  String detailRotated(int degrees);

  /// Document details. Field {id}
  ///
  /// In en, this message translates to:
  /// **'Field {id}'**
  String detailField(int id);

  /// Document details. Expires: {date}
  ///
  /// In en, this message translates to:
  /// **'Expires: {date}'**
  String detailExpires(String date);

  /// Document details. Edit {name}
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String detailEditField(String name);

  /// Document preview. Page {page} of {total}
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {total}'**
  String previewPages(int page, int total);

  /// Document preview. Tooltip of the button that opens the search in the PDF, and hint of its text field.
  ///
  /// In en, this message translates to:
  /// **'Search in document'**
  String get previewSearch;

  /// Document preview. Tooltip of the button that closes the search in the PDF.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get previewSearchClose;

  /// Document preview. Tooltip of the button that goes to the previous match in the PDF.
  ///
  /// In en, this message translates to:
  /// **'Previous match'**
  String get previewPreviousMatch;

  /// Document preview. Tooltip of the button that goes to the next match in the PDF.
  ///
  /// In en, this message translates to:
  /// **'Next match'**
  String get previewNextMatch;

  /// Document preview. Shown while the pages of the PDF are searched and nothing was found yet.
  ///
  /// In en, this message translates to:
  /// **'Searching…'**
  String get previewSearching;

  /// Document preview. Shown when the PDF does not contain the search term.
  ///
  /// In en, this message translates to:
  /// **'No matches'**
  String get previewNoMatches;

  /// Document preview. Shown on search when the PDF has no text, such as a scan without text recognition.
  ///
  /// In en, this message translates to:
  /// **'No searchable text in this file'**
  String get previewNoText;

  /// Document preview. Shown when reading the text of the PDF failed.
  ///
  /// In en, this message translates to:
  /// **'Could not search this file'**
  String get previewSearchFailed;

  /// Document preview. Position of the current match among all matches in the PDF, such as 3 of 12.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String previewMatchCount(int current, int total);

  /// Document preview. Position of the current match, as spoken by a screen reader.
  ///
  /// In en, this message translates to:
  /// **'Match {current} of {total}'**
  String previewMatchCountLabel(int current, int total);

  /// Document preview. Shown above the PDF when some of its pages are damaged. The other pages are shown.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 page could not be loaded. Search may be incomplete.} other{{count} pages could not be loaded. Search may be incomplete.}}'**
  String previewMissingPages(int count);

  /// Document preview. No preview for .{extension} files
  ///
  /// In en, this message translates to:
  /// **'No preview for .{extension} files'**
  String previewFileType(String extension);

  /// Document details. Failed to update title: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to update title: {error}'**
  String detailTitleError(String error);

  /// Document details. Failed to update date: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to update date: {error}'**
  String detailDateError(String error);

  /// Document details. Failed to update ASN: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to update ASN: {error}'**
  String detailAsnError(String error);

  /// Document details. Failed to update details: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to update details: {error}'**
  String detailMetadataError(String error);

  /// Document details. Download failed: {error}
  ///
  /// In en, this message translates to:
  /// **'Download failed: {error}'**
  String detailDownloadError(String error);

  /// Document details. Failed to split: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to split: {error}'**
  String detailSplitError(String error);

  /// Document details. Failed to load document: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to load document: {error}'**
  String detailOpenError(String error);

  /// Document details. Compress failed: {error}
  ///
  /// In en, this message translates to:
  /// **'Compress failed: {error}'**
  String detailCompressError(String error);

  /// Document details. Failed to update field: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to update field: {error}'**
  String detailUpdateFieldError(String error);

  /// Document details. Failed to add field: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to add field: {error}'**
  String detailAddFieldError(String error);

  /// Document details. Failed to load notes: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to load notes: {error}'**
  String detailNotesError(String error);

  /// Document details. Failed to delete note: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to delete note: {error}'**
  String detailDeleteNoteError(String error);

  /// Document details. Failed to add note: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to add note: {error}'**
  String detailAddNoteError(String error);

  /// Document details. Failed to create link: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to create link: {error}'**
  String detailCreateLinkError(String error);

  /// Document details. Failed to delete link: {error}
  ///
  /// In en, this message translates to:
  /// **'Failed to delete link: {error}'**
  String detailDeleteLinkError(String error);

  /// Document details. Low (smallest file)
  ///
  /// In en, this message translates to:
  /// **'Low (smallest file)'**
  String get detailQualityLow;

  /// Document details. Medium
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get detailQualityMedium;

  /// Document details. High (best quality)
  ///
  /// In en, this message translates to:
  /// **'High (best quality)'**
  String get detailQualityHigh;

  /// Document AI suggestions. Suggest with AI
  ///
  /// In en, this message translates to:
  /// **'Suggest with AI'**
  String get aiSuggest;

  /// Document AI suggestions. Sends this document's text to your server's AI provider
  ///
  /// In en, this message translates to:
  /// **'Sends this document\'s text to your server\'s AI provider'**
  String get aiSuggestDisclosure;

  /// Document AI suggestions. AI is turned off on your Paperless server.
  ///
  /// In en, this message translates to:
  /// **'AI is turned off on your Paperless server.'**
  String get aiErrorAiDisabled;

  /// Document AI suggestions. Your Paperless server's AI settings are invalid. Ask your server admin to check them.
  ///
  /// In en, this message translates to:
  /// **'Your Paperless server\'s AI settings are invalid. Ask your server admin to check them.'**
  String get aiErrorAiMisconfigured;

  /// Document AI suggestions. You can't edit this document, so AI can't suggest changes to it.
  ///
  /// In en, this message translates to:
  /// **'You can\'t edit this document, so AI can\'t suggest changes to it.'**
  String get aiErrorCannotEdit;

  /// Document AI suggestions. This document no longer exists on the server.
  ///
  /// In en, this message translates to:
  /// **'This document no longer exists on the server.'**
  String get aiErrorDocumentGone;

  /// Document AI suggestions. The server hit an error. Its AI service may be unreachable.
  ///
  /// In en, this message translates to:
  /// **'The server hit an error. Its AI service may be unreachable.'**
  String get aiErrorServerError;

  /// Document AI suggestions. The AI service rejected the request. Your server admin can find details in the Paperless logs.
  ///
  /// In en, this message translates to:
  /// **'The AI service rejected the request. Your server admin can find details in the Paperless logs.'**
  String get aiErrorAiRejected;

  /// Document AI suggestions. The AI service timed out. Try again later.
  ///
  /// In en, this message translates to:
  /// **'The AI service timed out. Try again later.'**
  String get aiErrorAiTimedOut;

  /// Document AI suggestions. Your server's proxy stopped waiting for the AI. Try again in a minute: the server may still finish and keep the answer.
  ///
  /// In en, this message translates to:
  /// **'Your server\'s proxy stopped waiting for the AI. Try again in a minute: the server may still finish and keep the answer.'**
  String get aiErrorProxyTimeout;

  /// Document AI suggestions. The AI took too long to answer. Try again later.
  ///
  /// In en, this message translates to:
  /// **'The AI took too long to answer. Try again later.'**
  String get aiErrorTooSlow;

  /// Document AI suggestions. Couldn't load your tags, correspondents or document types. Check your connection and try again.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your tags, correspondents or document types. Check your connection and try again.'**
  String get aiErrorLibraryUnavailable;

  /// Document AI suggestions. Couldn't load your tags, correspondents or document types: your account isn't allowed to view them.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your tags, correspondents or document types: your account isn\'t allowed to view them.'**
  String get aiErrorLibraryForbidden;

  /// Document AI suggestions. Could not get AI suggestions.
  ///
  /// In en, this message translates to:
  /// **'Could not get AI suggestions.'**
  String get aiErrorFailed;

  /// Document AI suggestions. No changes suggested
  ///
  /// In en, this message translates to:
  /// **'No changes suggested'**
  String get aiNoChanges;

  /// Document AI suggestions. Asking AI for suggestions… This can take a minute or two.
  ///
  /// Cancel stops waiting; the server may still finish the request.
  ///
  /// In en, this message translates to:
  /// **'Asking AI for suggestions… This can take a minute or two.\n\nCancel stops waiting; the server may still finish the request.'**
  String get aiProgress;

  /// Document AI suggestions. Use this title
  ///
  /// In en, this message translates to:
  /// **'Use this title'**
  String get aiUseTitle;

  /// Document AI suggestions. AI suggestions
  ///
  /// In en, this message translates to:
  /// **'AI suggestions'**
  String get aiSuggestions;

  /// Document AI suggestions. Not in your library
  ///
  /// In en, this message translates to:
  /// **'Not in your library'**
  String get aiNewNames;

  /// Document AI suggestions. Create them in Paperless first to use them.
  ///
  /// In en, this message translates to:
  /// **'Create them in Paperless first to use them.'**
  String get aiCreateFirst;

  /// Document AI suggestions. Not loaded in the app yet — try again later
  ///
  /// In en, this message translates to:
  /// **'Not loaded in the app yet — try again later'**
  String get aiNotLoaded;

  /// Document AI suggestions. Document types
  ///
  /// In en, this message translates to:
  /// **'Document types'**
  String get aiDocumentTypes;

  /// Document AI suggestions. Storage paths
  ///
  /// In en, this message translates to:
  /// **'Storage paths'**
  String get aiStoragePaths;

  /// Document AI suggestions. Info only: the document date isn't changed.
  ///
  /// In en, this message translates to:
  /// **'Info only: the document date isn\'t changed.'**
  String get aiDateInfo;

  /// Document AI suggestions. Dates in the document: {value}
  ///
  /// In en, this message translates to:
  /// **'Dates in the document: {value}'**
  String aiDates(String value);

  /// Document AI suggestions. AI suggests correspondent: {value}
  ///
  /// In en, this message translates to:
  /// **'AI suggests correspondent: {value}'**
  String aiCorrespondent(String value);

  /// Document AI suggestions. AI suggests document type: {value}
  ///
  /// In en, this message translates to:
  /// **'AI suggests document type: {value}'**
  String aiDocumentType(String value);

  /// Document AI suggestions. AI suggests storage path: {value}
  ///
  /// In en, this message translates to:
  /// **'AI suggests storage path: {value}'**
  String aiStoragePath(String value);

  /// Document AI suggestions. {kind}: {names}
  ///
  /// In en, this message translates to:
  /// **'{kind}: {names}'**
  String aiItems(String kind, String names);

  /// Title of the scanner home screen.
  ///
  /// In en, this message translates to:
  /// **'Add a document'**
  String get scanAddDocument;

  /// Summary of the three steps to upload a scan.
  ///
  /// In en, this message translates to:
  /// **'Capture, confirm, upload'**
  String get scanSteps;

  /// Heading above the image enhancement choices.
  ///
  /// In en, this message translates to:
  /// **'ENHANCEMENT'**
  String get scanEnhancement;

  /// Failure to save the default scan enhancement.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save that enhancement preset. Please try again.'**
  String get scanPresetSaveError;

  /// Button for scanning several pages together.
  ///
  /// In en, this message translates to:
  /// **'Batch scan'**
  String get scanBatch;

  /// Button to pick an existing file for upload.
  ///
  /// In en, this message translates to:
  /// **'Upload file'**
  String get scanUploadFile;

  /// Camera scanner failure.
  ///
  /// In en, this message translates to:
  /// **'Scanner error: {error}'**
  String scanCameraError(String error);

  /// File picker failure.
  ///
  /// In en, this message translates to:
  /// **'File picker error: {error}'**
  String scanPickerError(String error);

  /// Warning when multiple PDFs or mixed file types are selected.
  ///
  /// In en, this message translates to:
  /// **'Select one PDF or only image files at a time.'**
  String get scanMixedFiles;

  /// Main camera scan button and accessibility label.
  ///
  /// In en, this message translates to:
  /// **'Scan document'**
  String get scanDocument;

  /// Subtitle under the primary scanning action.
  ///
  /// In en, this message translates to:
  /// **'Camera scan'**
  String get scanCamera;

  /// Confirmation after a batch scan.
  ///
  /// In en, this message translates to:
  /// **'Scanned {count, plural, =0{0 pages} one{1 page} other{{count} pages}}'**
  String scanCaptured(int count);

  /// Crop screen heading and page action.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get scanCrop;

  /// Reset the crop rectangle.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get scanReset;

  /// Confirm a new crop boundary.
  ///
  /// In en, this message translates to:
  /// **'Apply crop'**
  String get scanApplyCrop;

  /// Unable to crop the current page.
  ///
  /// In en, this message translates to:
  /// **'Crop failed: {error}'**
  String scanCropError(String error);

  /// Number of pages in the scan.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0 pages} one{1 page} other{{count} pages}}'**
  String scanPages(int count);

  /// Scan review heading with localized page count.
  ///
  /// In en, this message translates to:
  /// **'Review · {pages}'**
  String scanReview(String pages);

  /// Empty review when there are no pages.
  ///
  /// In en, this message translates to:
  /// **'No pages'**
  String get scanNoPages;

  /// Accessible label for a page thumbnail.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String scanPage(int page);

  /// Continue from scan review or enhancement.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get scanContinue;

  /// Optional scan enhancement and PDF quality controls.
  ///
  /// In en, this message translates to:
  /// **'Adjust enhancement & quality'**
  String get scanAdjust;

  /// Cannot prepare the reviewed document for upload.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare document: {error}'**
  String scanPrepareError(String error);

  /// Unable to rotate a scanned page.
  ///
  /// In en, this message translates to:
  /// **'Rotate failed: {error}'**
  String scanRotateError(String error);

  /// Shown when only one page remains in a scan.
  ///
  /// In en, this message translates to:
  /// **'Cannot remove the last page'**
  String get scanLastPage;

  /// Page toolbar action. Remove page.
  ///
  /// In en, this message translates to:
  /// **'Remove page'**
  String get scanRemovePage;

  /// Page toolbar action. Rotate left.
  ///
  /// In en, this message translates to:
  /// **'Rotate left'**
  String get scanRotateLeft;

  /// Page toolbar action. Rotate right.
  ///
  /// In en, this message translates to:
  /// **'Rotate right'**
  String get scanRotateRight;

  /// Page toolbar action. Move left.
  ///
  /// In en, this message translates to:
  /// **'Move left'**
  String get scanMoveLeft;

  /// Page toolbar action. Move right.
  ///
  /// In en, this message translates to:
  /// **'Move right'**
  String get scanMoveRight;

  /// One unreadable scan. Preserve the page number.
  ///
  /// In en, this message translates to:
  /// **'Page {page} could not be read, so it would be missing from the PDF. Re-scan that page and try again.'**
  String scanUnreadablePage(int page);

  /// Several unreadable scans. Preserve the page numbers.
  ///
  /// In en, this message translates to:
  /// **'Pages {pages} could not be read, so they would be missing from the PDF. Re-scan those pages and try again.'**
  String scanUnreadablePages(String pages);

  /// Enhancement screen title with current and total pages.
  ///
  /// In en, this message translates to:
  /// **'Enhance ({page}/{total})'**
  String scanEnhance(int page, int total);

  /// Original image shown before enhancement.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get scanOriginal;

  /// Touch gesture to compare the original and enhanced image.
  ///
  /// In en, this message translates to:
  /// **'Long press to see original'**
  String get scanShowOriginal;

  /// Current processing step and percentage for a scanned page.
  ///
  /// In en, this message translates to:
  /// **'Page {page}: {stage}  {percent}%'**
  String scanStage(int page, String stage, int percent);

  /// Number of pages processed so far and total.
  ///
  /// In en, this message translates to:
  /// **'Processing {current}/{total} pages...'**
  String scanProgress(int current, int total);

  /// Failed to generate the PDF for preview.
  ///
  /// In en, this message translates to:
  /// **'PDF generation failed: {error}'**
  String scanPdfError(String error);

  /// Submit a file to Paperless.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get scanUpload;

  /// PDF preview progress.
  ///
  /// In en, this message translates to:
  /// **'Generating PDF...'**
  String get scanGenerating;

  /// Generated PDF with localized file size.
  ///
  /// In en, this message translates to:
  /// **'PDF ready — {size}'**
  String scanPdfReady(String size);

  /// PDF image quality slider.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get scanQuality;

  /// Formatted PDF size in bytes.
  ///
  /// In en, this message translates to:
  /// **'{size} B'**
  String scanBytes(String size);

  /// Formatted PDF size in kilobytes.
  ///
  /// In en, this message translates to:
  /// **'{size} KB'**
  String scanKilobytes(String size);

  /// Formatted PDF size in megabytes.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String scanMegabytes(String size);

  /// Successful upload confirmation.
  ///
  /// In en, this message translates to:
  /// **'Document uploaded successfully!'**
  String get scanUploadSuccess;

  /// Upload queued while offline.
  ///
  /// In en, this message translates to:
  /// **'No connection — upload queued for later'**
  String get scanUploadQueued;

  /// Screen title for uploading scanned pages.
  ///
  /// In en, this message translates to:
  /// **'Upload Scan'**
  String get scanUploadScanTitle;

  /// Screen title for uploading a file.
  ///
  /// In en, this message translates to:
  /// **'Upload File'**
  String get scanUploadFileTitle;

  /// Tooltip for choosing an upload template.
  ///
  /// In en, this message translates to:
  /// **'Apply template'**
  String get scanUploadApplyTemplate;

  /// Document title field.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get scanUploadTitle;

  /// Optional document title field.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for auto-detection'**
  String get scanUploadTitleHint;

  /// Open the metadata sheet.
  ///
  /// In en, this message translates to:
  /// **'Edit details'**
  String get scanUploadEdit;

  /// Document transfer in progress.
  ///
  /// In en, this message translates to:
  /// **'Uploading...'**
  String get scanUploadSending;

  /// Waiting for processing after upload.
  ///
  /// In en, this message translates to:
  /// **'Processing document...'**
  String get scanUploadProcessing;

  /// Button to save the upload defaults.
  ///
  /// In en, this message translates to:
  /// **'Save as template'**
  String get scanUploadSaveTemplate;

  /// Hint on an upload with no metadata.
  ///
  /// In en, this message translates to:
  /// **'No metadata yet — add details below'**
  String get scanUploadNoMetadata;

  /// No upload templates available.
  ///
  /// In en, this message translates to:
  /// **'No templates saved yet'**
  String get scanUploadNoTemplates;

  /// Template picker title.
  ///
  /// In en, this message translates to:
  /// **'Apply Template'**
  String get scanUploadApplyHeading;

  /// Save template dialog title.
  ///
  /// In en, this message translates to:
  /// **'Save as Template'**
  String get scanUploadSaveHeading;

  /// Name for a new upload template.
  ///
  /// In en, this message translates to:
  /// **'Template name'**
  String get scanUploadTemplateName;

  /// Example template names.
  ///
  /// In en, this message translates to:
  /// **'e.g. Invoice, Bank Statement'**
  String get scanUploadTemplateExample;

  /// Upload failure with the original server message.
  ///
  /// In en, this message translates to:
  /// **'Upload failed: {error}'**
  String scanUploadFailure(String error);

  /// Fallback if an upload fails without a message.
  ///
  /// In en, this message translates to:
  /// **'Unknown error'**
  String get scanUnknownError;

  /// Number of scanned pages in the upload preview.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0 scanned pages} one{1 scanned page} other{{count} scanned pages}}'**
  String scanPreviewCount(int count);

  /// Restore a suggested correspondent, document type or formatted date.
  ///
  /// In en, this message translates to:
  /// **'Add {value}'**
  String scanAddValue(String value);

  /// The named template has been applied, but some of its details no longer exist on the server and were not used. items is a comma-separated list.
  ///
  /// In en, this message translates to:
  /// **'Applied template \"{name}\". Left out, not found on the server: {items}'**
  String scanTemplateAppliedWithout(String name, String items);

  /// The named template has been applied.
  ///
  /// In en, this message translates to:
  /// **'Applied template \"{name}\"'**
  String scanTemplateApplied(String name);

  /// Confirmation of the new template name.
  ///
  /// In en, this message translates to:
  /// **'Saved template \"{name}\"'**
  String scanTemplateSaved(String name);

  /// Unable to save the current upload as a template.
  ///
  /// In en, this message translates to:
  /// **'Failed to save template: {error}'**
  String scanTemplateError(String error);

  /// Scan enhancement label for the None preset.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get scanPresetNoneLabel;

  /// Scan enhancement label for the Auto preset.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get scanPresetAutoLabel;

  /// Scan enhancement label for the Receipt preset.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get scanPresetReceiptLabel;

  /// Scan enhancement label for the B&W Text preset.
  ///
  /// In en, this message translates to:
  /// **'B&W Text'**
  String get scanPresetBwTextLabel;

  /// Scan enhancement label for the Color Doc preset.
  ///
  /// In en, this message translates to:
  /// **'Color Doc'**
  String get scanPresetColorDocumentLabel;

  /// Scan enhancement label for the Photo preset.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get scanPresetPhotoLabel;

  /// Scan enhancement description for the None preset.
  ///
  /// In en, this message translates to:
  /// **'No processing applied'**
  String get scanPresetNoneDescription;

  /// Scan enhancement description for the Auto preset.
  ///
  /// In en, this message translates to:
  /// **'Deskew + contrast + sharpen'**
  String get scanPresetAutoDescription;

  /// Scan enhancement description for the Receipt preset.
  ///
  /// In en, this message translates to:
  /// **'Deskew + high contrast + binarize for thermal paper'**
  String get scanPresetReceiptDescription;

  /// Scan enhancement description for the B&W Text preset.
  ///
  /// In en, this message translates to:
  /// **'Deskew + contrast + sharpen + binarize'**
  String get scanPresetBwTextDescription;

  /// Scan enhancement description for the Color Doc preset.
  ///
  /// In en, this message translates to:
  /// **'Deskew + contrast + sharpen, preserves color'**
  String get scanPresetColorDocumentDescription;

  /// Scan enhancement description for the Photo preset.
  ///
  /// In en, this message translates to:
  /// **'Light sharpen, preserves everything'**
  String get scanPresetPhotoDescription;

  /// Image processing progress. Reading file.
  ///
  /// In en, this message translates to:
  /// **'Reading file'**
  String get scanStageReadingFile;

  /// Image processing progress. Detecting skew.
  ///
  /// In en, this message translates to:
  /// **'Detecting skew'**
  String get scanStageDetectingSkew;

  /// Image processing progress. Decoding.
  ///
  /// In en, this message translates to:
  /// **'Decoding'**
  String get scanStageDecoding;

  /// Image processing progress. Resizing.
  ///
  /// In en, this message translates to:
  /// **'Resizing'**
  String get scanStageResizing;

  /// Image processing progress. Deskewing.
  ///
  /// In en, this message translates to:
  /// **'Deskewing'**
  String get scanStageDeskewing;

  /// Image processing progress. Applying filters.
  ///
  /// In en, this message translates to:
  /// **'Applying filters'**
  String get scanStageApplyingFilters;

  /// Image processing progress. Adjusting contrast.
  ///
  /// In en, this message translates to:
  /// **'Adjusting contrast'**
  String get scanStageAdjustingContrast;

  /// Image processing progress. Sharpening.
  ///
  /// In en, this message translates to:
  /// **'Sharpening'**
  String get scanStageSharpening;

  /// Image processing progress. Removing shadows.
  ///
  /// In en, this message translates to:
  /// **'Removing shadows'**
  String get scanStageRemovingShadows;

  /// Image processing progress. Binarizing.
  ///
  /// In en, this message translates to:
  /// **'Binarizing'**
  String get scanStageBinarizing;

  /// Image processing progress. Encoding.
  ///
  /// In en, this message translates to:
  /// **'Encoding'**
  String get scanStageEncoding;

  /// Image processing progress. Done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get scanStageDone;

  /// Some shared files were unreadable. Count only the skipped files.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 shared file could not be read and was skipped.} other{{count} shared files could not be read and were skipped.}}'**
  String scanPartialShare(int count);

  /// No files from the source app could be read. Count all files shared.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Could not read the shared file. Try sharing it again from the app it came from.} other{Could not read the {count} shared files. Try sharing them again from the app they came from.}}'**
  String scanUnreadableShare(int count);

  /// User-facing API error. The server's security certificate isn't trusted by this device. If your server uses a private CA, install its root certificate under Android Settings → Security → Install a certificate (CA certificate), then restart Paperless Go.
  ///
  /// In en, this message translates to:
  /// **'The server\'s security certificate isn\'t trusted by this device. If your server uses a private CA, install its root certificate under Android Settings → Security → Install a certificate (CA certificate), then restart Paperless Go.'**
  String get apiCertificate;

  /// Shown when signing in to, testing or using a Paperless-ngx server older than 2.16.
  ///
  /// In en, this message translates to:
  /// **'This server is too old. Paperless Go needs Paperless-ngx 2.16 or newer.'**
  String get apiServerTooOld;

  /// Shown when a Paperless-ngx server is newer than this app supports.
  ///
  /// In en, this message translates to:
  /// **'This server no longer supports this version of Paperless Go. Update the app.'**
  String get apiAppTooOld;

  /// Shown when server and app do not match and it is not known which one is too old.
  ///
  /// In en, this message translates to:
  /// **'The server refused the API version this app uses. Paperless Go needs Paperless-ngx 2.16 or newer. If your server is newer, update the app.'**
  String get apiVersionMismatch;

  /// User-facing API error. An unexpected error occurred.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred.'**
  String get apiUnexpected;

  /// User-facing API error. Could not establish a secure connection to the server.
  ///
  /// In en, this message translates to:
  /// **'Could not establish a secure connection to the server.'**
  String get apiSecureConnection;

  /// User-facing API error. The server took too long to respond. Check your connection and try again.
  ///
  /// In en, this message translates to:
  /// **'The server took too long to respond. Check your connection and try again.'**
  String get apiTimeout;

  /// User-facing API error. Could not reach the server. Check your connection.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check your connection.'**
  String get apiUnreachable;

  /// User-facing API error. The request was cancelled.
  ///
  /// In en, this message translates to:
  /// **'The request was cancelled.'**
  String get apiCancelled;

  /// User-facing API error. The server rejected the request.
  ///
  /// In en, this message translates to:
  /// **'The server rejected the request.'**
  String get apiRejected;

  /// User-facing API error. Your session has expired. Please sign in again.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get apiExpired;

  /// User-facing API error. That item could not be found.
  ///
  /// In en, this message translates to:
  /// **'That item could not be found.'**
  String get apiMissing;

  /// User-facing API error. This conflicts with the current state — it may have changed.
  ///
  /// In en, this message translates to:
  /// **'This conflicts with the current state — it may have changed.'**
  String get apiConflict;

  /// User-facing API error. The file is too large for the server.
  ///
  /// In en, this message translates to:
  /// **'The file is too large for the server.'**
  String get apiTooLarge;

  /// User-facing API error. Too many requests. Please wait a moment and try again.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Please wait a moment and try again.'**
  String get apiRateLimit;

  /// User-facing API error. The server had a problem. Please try again.
  ///
  /// In en, this message translates to:
  /// **'The server had a problem. Please try again.'**
  String get apiServer;

  /// Error displayed during chat. Paperless-AI URL not configured. Go to Settings to set it up.
  ///
  /// In en, this message translates to:
  /// **'Paperless-AI URL not configured. Go to Settings to set it up.'**
  String get chatServiceMissing;

  /// Error displayed during chat. Sorry, something went wrong while generating a response.
  ///
  /// In en, this message translates to:
  /// **'Sorry, something went wrong while generating a response.'**
  String get chatGenerationFailed;

  /// Error displayed during chat. Sorry, I couldn't find any content to answer your question.
  ///
  /// In en, this message translates to:
  /// **'Sorry, I couldn\'t find any content to answer your question.'**
  String get chatNoContent;

  /// Error displayed during upload. The file is no longer available on this device.
  ///
  /// In en, this message translates to:
  /// **'The file is no longer available on this device.'**
  String get uploadLocalMissing;

  /// Error displayed during upload. Could not save the upload for later.
  ///
  /// In en, this message translates to:
  /// **'Could not save the upload for later.'**
  String get uploadCannotQueue;

  /// Error displayed during upload. Processing timed out after 5 minutes. The document may still be processing on the server.
  ///
  /// In en, this message translates to:
  /// **'Processing timed out after 5 minutes. The document may still be processing on the server.'**
  String get uploadTimeout;

  /// Error displayed during upload. Upload processing failed
  ///
  /// In en, this message translates to:
  /// **'Upload processing failed'**
  String get uploadProcessFailed;

  /// Error displayed during upload. Authentication error while checking status. Please re-login.
  ///
  /// In en, this message translates to:
  /// **'Authentication error while checking status. Please re-login.'**
  String get uploadPollAuth;

  /// Screen reader action that reloads the list, in place of pulling down.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get a11yRefresh;

  /// Screen reader label of a tag chip.
  ///
  /// In en, this message translates to:
  /// **'{name} tag'**
  String a11yTag(String name);

  /// Screen reader label of the chip that counts hidden tags.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more tag} other{{count} more tags}}'**
  String a11yMoreTags(int count);

  /// Screen reader label of a chip that is removed when activated.
  ///
  /// In en, this message translates to:
  /// **'Remove {value}'**
  String a11yRemoveValue(String value);

  /// Sign-in password field button.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get loginShowPassword;

  /// Sign-in password field button.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get loginHidePassword;

  /// Screen reader switch on the enhancement preview.
  ///
  /// In en, this message translates to:
  /// **'Show original page'**
  String get a11yShowOriginal;

  /// Screen reader label of a crop handle.
  ///
  /// In en, this message translates to:
  /// **'Top left crop corner'**
  String get a11yCropTopLeft;

  /// Screen reader label of a crop handle.
  ///
  /// In en, this message translates to:
  /// **'Top right crop corner'**
  String get a11yCropTopRight;

  /// Screen reader label of a crop handle.
  ///
  /// In en, this message translates to:
  /// **'Bottom left crop corner'**
  String get a11yCropBottomLeft;

  /// Screen reader label of a crop handle.
  ///
  /// In en, this message translates to:
  /// **'Bottom right crop corner'**
  String get a11yCropBottomRight;

  /// Screen reader label of a crop handle.
  ///
  /// In en, this message translates to:
  /// **'Top crop edge'**
  String get a11yCropTop;

  /// Screen reader label of a crop handle.
  ///
  /// In en, this message translates to:
  /// **'Bottom crop edge'**
  String get a11yCropBottom;

  /// Screen reader label of a crop handle.
  ///
  /// In en, this message translates to:
  /// **'Left crop edge'**
  String get a11yCropLeft;

  /// Screen reader label of a crop handle.
  ///
  /// In en, this message translates to:
  /// **'Right crop edge'**
  String get a11yCropRight;

  /// Screen reader action on a crop handle.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get a11yMoveUp;

  /// Screen reader action on a crop handle.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get a11yMoveDown;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
