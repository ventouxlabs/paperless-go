// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonSave => 'Enregistrer';

  @override
  String get commonUsername => 'Nom d’utilisateur';

  @override
  String get commonPassword => 'Mot de passe';

  @override
  String get loginSubtitle => 'Connectez-vous à votre serveur Paperless-ngx';

  @override
  String get loginServerUrlLabel => 'URL du serveur';

  @override
  String get loginTestConnectionTooltip => 'Tester la connexion';

  @override
  String get loginServerUrlRequired => 'Saisissez l’URL de votre serveur';

  @override
  String get loginServerUrlSchemeRequired =>
      'L’URL doit commencer par https:// ou http://';

  @override
  String get loginServerUrlHttpBlocked =>
      'Cette application exige https:// — les connexions en http:// simple sont bloquées. Placez votre serveur derrière un reverse proxy ou Tailscale Serve pour obtenir une adresse HTTPS valide.';

  @override
  String get loginServerUrlInvalid => 'Saisissez une URL valide';

  @override
  String get loginHttpWarning =>
      'http:// est bloqué par cette application — utilisez https://';

  @override
  String get loginUseApiToken => 'Se connecter avec un jeton d’API';

  @override
  String get loginApiTokenLabel => 'Jeton d’API';

  @override
  String get loginApiTokenRequired => 'Saisissez votre jeton d’API';

  @override
  String get loginUsernameRequired => 'Saisissez votre nom d’utilisateur';

  @override
  String get loginPasswordRequired => 'Saisissez votre mot de passe';

  @override
  String get loginSubmit => 'Se connecter';

  @override
  String loginConnectionError(String message) {
    return 'Erreur de connexion : $message';
  }

  @override
  String get lockSubtitle => 'Authentifiez-vous pour continuer';

  @override
  String get lockUnlock => 'Déverrouiller';

  @override
  String get settingsTitle => 'Paramètres';

  @override
  String get settingsSectionAccount => 'Compte';

  @override
  String get settingsSectionAppearance => 'Apparence';

  @override
  String get settingsSectionSecurity => 'Sécurité';

  @override
  String get settingsSectionStorage => 'Stockage';

  @override
  String get settingsSectionAiChat => 'Chat IA';

  @override
  String get settingsSectionData => 'Données';

  @override
  String get settingsSectionAbout => 'À propos';

  @override
  String get settingsServer => 'Serveur';

  @override
  String get settingsServerNotConnected => 'Non connecté';

  @override
  String get settingsRemoveProfileTooltip => 'Supprimer le profil';

  @override
  String get settingsSaveProfile => 'Enregistrer ce serveur comme profil';

  @override
  String get settingsSaveProfileTitle => 'Enregistrer le profil serveur';

  @override
  String get settingsProfileNameLabel => 'Nom du profil';

  @override
  String get settingsProfileNameHint => 'ex. : Serveur maison';

  @override
  String get settingsSignOut => 'Se déconnecter';

  @override
  String get settingsSignOutConfirmTitle => 'Se déconnecter ?';

  @override
  String get settingsSignOutConfirmMessage => 'Vous devrez vous reconnecter.';

  @override
  String get settingsTheme => 'Thème';

  @override
  String get settingsThemeSystem => 'Système';

  @override
  String get settingsThemeLight => 'Clair';

  @override
  String get settingsThemeDark => 'Sombre';

  @override
  String get settingsStartScreen => 'Écran d’accueil';

  @override
  String get settingsStartScreenLibrary => 'Bibliothèque';

  @override
  String get settingsStartScreenInbox => 'Boîte de réception';

  @override
  String get settingsStartScreenSaveFailed =>
      'Impossible d’enregistrer l’écran d’accueil.';

  @override
  String get settingsBiometricLock => 'Verrouillage biométrique';

  @override
  String get settingsBiometricLockSubtitle =>
      'Exiger une authentification au lancement';

  @override
  String get settingsBiometricUnavailable =>
      'L’authentification biométrique n’est pas disponible sur cet appareil';

  @override
  String get settingsBiometricVerifyReason =>
      'Vérifiez votre identité pour activer le verrouillage biométrique';

  @override
  String get settingsDownloadFolder => 'Dossier de téléchargement';

  @override
  String get settingsDownloadFolderAskEachTime => 'Demander à chaque fois';

  @override
  String settingsDownloadFolderUnavailable(String folder) {
    return '$folder — n’est plus accessible, touchez pour en choisir un autre';
  }

  @override
  String get settingsDownloadFolderCheckFailed =>
      'Impossible de vérifier l’accès au dossier';

  @override
  String get settingsDownloadFolderChecking => 'Vérification…';

  @override
  String get settingsDownloadFolderChooseOther => 'Choisir un autre dossier';

  @override
  String get settingsDownloadFolderForget => 'Oublier ce dossier';

  @override
  String get settingsDownloadFolderForgetSubtitle =>
      '« Enregistrer dans un dossier » demandera à chaque fois';

  @override
  String get settingsAiUrl => 'URL de Paperless-AI';

  @override
  String get settingsAiUrlNotConfigured => 'Non configuré';

  @override
  String get settingsAiUrlDescription =>
      'Saisissez l’URL de votre instance Paperless-AI (ex. : http://your-server:8083)';

  @override
  String get settingsAiUrlFieldLabel => 'URL';

  @override
  String get settingsAiUrlRequired =>
      'Définissez d’abord l’URL de Paperless-AI.';

  @override
  String get settingsAiCredentials => 'Identifiants Paperless-AI';

  @override
  String settingsAiLoggedInAs(String username) {
    return 'Connecté en tant que $username';
  }

  @override
  String get settingsAiCredentialsNotConfigured =>
      'Non configurés (requis pour le chat)';

  @override
  String get settingsAiCredentialsDescription =>
      'Saisissez vos identifiants Paperless-AI. Requis pour le chat.';

  @override
  String get settingsAiCredentialsRequired =>
      'Définissez d’abord vos identifiants Paperless-AI.';

  @override
  String get settingsAiVerifyAndSave => 'Vérifier et enregistrer';

  @override
  String get settingsAiCredentialsVerified => 'Identifiants vérifiés';

  @override
  String get settingsAiVerify => 'Vérifier la connexion';

  @override
  String get settingsAiVerifySubtitle =>
      'Vérifier l’accès au serveur et les identifiants';

  @override
  String get settingsAiVerifying => 'Vérification…';

  @override
  String get settingsAiVerified => 'Connexion à Paperless-AI vérifiée';

  @override
  String get settingsManageLabels => 'Gérer les étiquettes';

  @override
  String get settingsManageLabelsSubtitle =>
      'Tags, correspondants, types de document';

  @override
  String get settingsWorkflows => 'Workflows';

  @override
  String get settingsWorkflowsSubtitle =>
      'Consulter et gérer les règles d’automatisation';

  @override
  String get settingsCustomFields => 'Champs personnalisés';

  @override
  String get settingsCustomFieldsSubtitle =>
      'Créer et gérer les définitions de champs';

  @override
  String get settingsUploadTemplates => 'Modèles d’envoi';

  @override
  String get settingsUploadTemplatesSubtitle =>
      'Enregistrer des préréglages de métadonnées pour envoyer plus vite';

  @override
  String get settingsUploadQueue => 'File d’envoi';

  @override
  String get settingsUploadQueueEmpty => 'Aucun envoi en attente';

  @override
  String settingsUploadQueueWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count en attente d’envoi',
      one: '$count en attente d’envoi',
    );
    return '$_temp0';
  }

  @override
  String settingsUploadQueueNeedsAttention(int waiting, int stuck) {
    return '$waiting en attente · $stuck à vérifier';
  }

  @override
  String get settingsTrash => 'Corbeille';

  @override
  String get settingsTrashSubtitle =>
      'Consulter et restaurer les documents supprimés';

  @override
  String get lockCannotAuthenticate =>
      'Cet appareil ne peut pas vérifier votre identité. Déconnectez-vous pour effacer la session enregistrée et vous reconnecter.';

  @override
  String get settingsChatBackend => 'Service de chat';

  @override
  String get settingsChatLoading => 'Chargement de la préférence…';

  @override
  String get settingsChatAuto =>
      'Automatique (priorité à l’IA intégrée à Paperless)';

  @override
  String get settingsChatNative => 'IA intégrée à Paperless uniquement';

  @override
  String get settingsChatPaperlessAi => 'Paperless-AI uniquement';

  @override
  String get settingsChatSaveFailed =>
      'Impossible d’enregistrer le service de chat choisi.';

  @override
  String get settingsNativeChatAvailable =>
      'Le chat IA de Paperless est disponible';

  @override
  String get settingsNativeChatDescription =>
      'Votre serveur Paperless propose un chat IA. L’URL de Paperless-AI est facultative.';

  @override
  String get settingsAiUrlFallback =>
      'URL de Paperless-AI (solution de secours facultative)';

  @override
  String get settingsUnlockAfter => 'Délai de verrouillage';

  @override
  String get settingsUnlockAfterHint =>
      'Durée passée hors de l’application. Un déverrouillage est toujours requis au démarrage.';

  @override
  String get settingsUnlockImmediately => 'Immédiatement';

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
  String get settingsUnlockSaveFailed =>
      'Impossible d’enregistrer le délai de verrouillage';

  @override
  String get settingsShareUrlTitle => 'URL publique des liens de partage';

  @override
  String get settingsShareUrlLoadFailed =>
      'Impossible de lire les paramètres de partage';

  @override
  String get settingsShareUrlLoading => 'Chargement…';

  @override
  String get settingsShareUrlDefault => 'Utiliser l’URL du serveur';

  @override
  String get settingsShareUrlHint =>
      'Indiquez une adresse publique de confiance pour ce serveur. Seuls les liens de partage l’utiliseront. Laissez ce champ vide pour utiliser l’URL de connexion.';

  @override
  String get settingsShareUrlLabel => 'URL publique';

  @override
  String get settingsShareUrlInvalid =>
      'Saisissez une URL HTTP ou HTTPS sans identifiants, paramètres ni fragment.';

  @override
  String get settingsShareUrlSaveFailed =>
      'Impossible d’enregistrer l’URL publique';

  @override
  String loginWithProvider(String provider) {
    return 'Se connecter avec $provider';
  }

  @override
  String get loginAdvanced => 'Options avancées';

  @override
  String get loginClientId => 'Identifiant client de l’application';

  @override
  String get loginClientIdHint =>
      'Uniquement pour une connexion entre clients Dex. Sinon, laissez ce champ vide.';

  @override
  String get uploadCompleteTitle => 'Document traité';

  @override
  String get uploadCompleteBody => 'Votre document a été ajouté à Paperless.';

  @override
  String get uploadFailedTitle => 'Échec du traitement du document';

  @override
  String get uploadFailedBody =>
      'Vérifiez votre bibliothèque avant de réessayer l’envoi.';

  @override
  String get uploadCompleteChannel => 'Envois terminés';

  @override
  String get uploadCompleteChannelDescription =>
      'Notifications de fin d’envoi des documents';

  @override
  String get uploadStatusChannel => 'État des envois';

  @override
  String get uploadStatusChannelDescription =>
      'Notifications sur l’état des envois de documents';
}
