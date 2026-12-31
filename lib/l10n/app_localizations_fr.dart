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
  String settingsProfileSwitchFailed(String profile, String reason) {
    return 'Impossible de passer à $profile. Vous restez connecté au serveur actuel. $reason';
  }

  @override
  String get settingsSaveProfile => 'Enregistrer ce serveur comme profil';

  @override
  String get settingsSaveProfileTitle => 'Enregistrer le profil serveur';

  @override
  String get settingsProfileNameLabel => 'Nom du profil';

  @override
  String get settingsProfileNameHint => 'ex. : Serveur maison';

  @override
  String get settingsAddServer => 'Ajouter un serveur';

  @override
  String get settingsSignOut => 'Se déconnecter';

  @override
  String get settingsSignOutConfirmTitle => 'Se déconnecter ?';

  @override
  String get settingsSignOutConfirmMessage =>
      'Tous les serveurs enregistrés seront supprimés de cet appareil. Vous devrez vous reconnecter.';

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
      one: '$count minute',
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
  String get loginInvalidCredentials =>
      'Nom d’utilisateur ou mot de passe incorrect';

  @override
  String get loginInvalidToken => 'Jeton d’API incorrect ou expiré';

  @override
  String get loginNoToken => 'Paperless n’a pas renvoyé de jeton d’API';

  @override
  String loginHttpStatus(String status) {
    return 'Le serveur a renvoyé le code HTTP $status';
  }

  @override
  String get loginConnectionFailed => 'Connexion au serveur impossible.';

  @override
  String get loginSsoFailed =>
      'La connexion avec le fournisseur d’identité a échoué. Vérifiez votre connexion et la configuration SSO dans docs/sso.md.';

  @override
  String get loginSsoTwoFactor =>
      'Ce compte utilise la connexion à deux facteurs, que l’authentification SSO de l’application ne prend pas encore en charge. Utilisez plutôt un jeton d’API.';

  @override
  String get loginSsoNotAllowed =>
      'Paperless n’a pas autorisé ce compte à se connecter. Contactez votre administrateur Paperless.';

  @override
  String get loginSsoClientMismatch =>
      'Le client du fournisseur d’identité ne correspond pas à celui de Paperless. Vérifiez la configuration SSO dans docs/sso.md.';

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

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get commonDelete => 'Supprimer';

  @override
  String get commonShare => 'Partager';

  @override
  String get commonSaveToFolder => 'Enregistrer dans un dossier';

  @override
  String get commonClear => 'Effacer';

  @override
  String get commonSearch => 'Rechercher';

  @override
  String get commonDetails => 'Détails';

  @override
  String get commonCorrespondent => 'Correspondant';

  @override
  String get commonDocumentType => 'Type de document';

  @override
  String get commonTags => 'Étiquettes';

  @override
  String get commonLockedDocument => 'Document verrouillé';

  @override
  String get commonSearchTags => 'Rechercher des étiquettes…';

  @override
  String commonFailedUpdate(String error) {
    return 'Échec de la mise à jour : $error';
  }

  @override
  String commonFailedDelete(String error) {
    return 'Échec de la suppression : $error';
  }

  @override
  String commonFailedSave(String error) {
    return 'Échec de l’enregistrement : $error';
  }

  @override
  String commonFailedDownload(String names) {
    return 'Échec du téléchargement : $names';
  }

  @override
  String commonFailedLoadMore(String error) {
    return 'Impossible de charger la suite : $error';
  }

  @override
  String commonSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnés',
      one: '$count sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get navNotFound => 'Page introuvable';

  @override
  String get navHome => 'Retour à l’accueil';

  @override
  String get navWorkflowId => 'Identifiant de processus invalide';

  @override
  String get navNoData => 'Aucune donnée';

  @override
  String get navInvalidId => 'Identifiant invalide';

  @override
  String get navNoImages => 'Aucune image fournie';

  @override
  String get navNoUpload => 'Aucune donnée à envoyer';

  @override
  String get navDocumentId => 'Identifiant de document invalide';

  @override
  String navDocument(int id) {
    return 'Document $id';
  }

  @override
  String get navOffline => 'Aucune connexion Internet';

  @override
  String get navLibrary => 'Bibliothèque';

  @override
  String get navInbox => 'Réception';

  @override
  String get navScan => 'Numériser';

  @override
  String get navChat => 'Chat';

  @override
  String get libraryExportReason =>
      'Authentifiez-vous pour exporter le document verrouillé';

  @override
  String get libraryMergeReason =>
      'Authentifiez-vous pour fusionner le document verrouillé';

  @override
  String get libraryExportRequired =>
      'Authentification requise pour exporter un document verrouillé';

  @override
  String get libraryMergeRequired =>
      'Authentification requise pour fusionner un document verrouillé';

  @override
  String libraryShareFailed(String error) {
    return 'Échec du partage : $error';
  }

  @override
  String get librarySelect => 'Sélectionner';

  @override
  String libraryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents',
      one: '1 document',
      zero: 'Aucun document',
    );
    return '$_temp0';
  }

  @override
  String get libraryCancelSelection => 'Annuler la sélection';

  @override
  String get libraryLoadFailed => 'Impossible de charger les documents';

  @override
  String get libraryLoadError => 'Impossible de charger les documents.';

  @override
  String get libraryShareTitle => 'Partager les documents ?';

  @override
  String libraryShareConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Les $count documents doivent tous être téléchargés avant le partage. Continuer ?',
      one: 'Ce document doit être téléchargé avant le partage. Continuer ?',
    );
    return '$_temp0';
  }

  @override
  String get librarySaveTitle => 'Enregistrer les documents ?';

  @override
  String librarySaveConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Les $count documents doivent tous être téléchargés avant l’enregistrement. Continuer ?',
      one:
          'Ce document doit être téléchargé avant l’enregistrement. Continuer ?',
    );
    return '$_temp0';
  }

  @override
  String get librarySearch => 'Rechercher';

  @override
  String get libraryFilter => 'Filtrer';

  @override
  String get libraryNoMatchesStamp => 'AUCUN RÉSULTAT';

  @override
  String get libraryEmptyStamp => 'VIDE';

  @override
  String get libraryNoMatches => 'Aucun document trouvé';

  @override
  String get libraryEmpty => 'La bibliothèque est vide';

  @override
  String get libraryAdjustFilters => 'Essayez de modifier vos filtres';

  @override
  String get libraryUploadFirst => 'Envoyez un document pour commencer';

  @override
  String get libraryClearFilters => 'Effacer les filtres';

  @override
  String get libraryUntitled => 'Document sans titre';

  @override
  String get libraryOpen => 'Ouvrir le document';

  @override
  String get libraryActions => 'Afficher les actions';

  @override
  String get filterNewest => 'Du plus récent au plus ancien';

  @override
  String get filterOldest => 'Du plus ancien au plus récent';

  @override
  String get filterAdded => 'Ajouts récents';

  @override
  String get filterTitleAsc => 'Titre de A à Z';

  @override
  String get filterTitleDesc => 'Titre de Z à A';

  @override
  String get filterAsn => 'Nº d’archive';

  @override
  String get filterTitle => 'Filtres';

  @override
  String get filterClear => 'Tout effacer';

  @override
  String get filterSort => 'Trier par';

  @override
  String get filterFailed => 'Échec du chargement';

  @override
  String get filterCreated => 'Date de création';

  @override
  String get filterFrom => 'Du';

  @override
  String get filterTo => 'Au';

  @override
  String get filterApply => 'Appliquer les filtres';

  @override
  String get filterDate => 'Choisir une date';

  @override
  String get filterAny => 'Tous';

  @override
  String get viewSave => 'Enregistrer comme vue';

  @override
  String get viewName => 'Nom de la vue';

  @override
  String get viewHint => 'Ex. : Factures 2024';

  @override
  String get viewSidebar => 'Afficher dans la barre latérale';

  @override
  String get viewDashboard => 'Afficher sur le tableau de bord';

  @override
  String viewSaved(String name) {
    return 'Vue « $name » enregistrée';
  }

  @override
  String viewSaveFailed(String error) {
    return 'Impossible d’enregistrer la vue : $error';
  }

  @override
  String get viewRename => 'Renommer';

  @override
  String get viewDelete => 'Supprimer la vue ?';

  @override
  String viewDeleteConfirm(String name) {
    return 'Supprimer « $name » ? Cette action est irréversible.';
  }

  @override
  String viewDeleted(String name) {
    return 'Vue « $name » supprimée';
  }

  @override
  String get viewRenameTitle => 'Renommer la vue';

  @override
  String get viewNewName => 'Nom';

  @override
  String viewRenamed(String name) {
    return 'Vue renommée « $name »';
  }

  @override
  String viewRenameFailed(String error) {
    return 'Impossible de renommer la vue : $error';
  }

  @override
  String get inboxTitle => 'Boîte de réception';

  @override
  String inboxCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count à classer',
      one: '1 à classer',
      zero: 'Tout est classé',
    );
    return '$_temp0';
  }

  @override
  String get inboxStartFresh => 'Repartir de zéro';

  @override
  String get inboxShowAll => 'Afficher tous les documents';

  @override
  String get inboxOfferTitle => 'Beaucoup à classer ?';

  @override
  String get inboxOfferBody =>
      'Repartez de zéro pour ne voir que les documents ajoutés à partir de maintenant. Rien ne change dans Paperless, et vous pouvez réafficher les autres à tout moment.';

  @override
  String get inboxStartedFresh =>
      'Seuls les documents ajoutés à partir de maintenant sont affichés';

  @override
  String get inboxShowingAll => 'Tous les documents sont affichés';

  @override
  String get inboxStartNotSaved => 'Ce choix n’a pas pu être enregistré';

  @override
  String get inboxServerChanged =>
      'Aucune modification : ce document est sur un autre serveur';

  @override
  String get inboxOlderHidden => 'Anciens documents masqués';

  @override
  String inboxOlderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anciens masqués',
      one: '1 ancien masqué',
    );
    return '$_temp0';
  }

  @override
  String get inboxLoadError => 'Impossible de charger la boîte de réception.';

  @override
  String get inboxUnlock =>
      'Authentifiez-vous pour ouvrir le document verrouillé';

  @override
  String get inboxUnlockRequired =>
      'Authentification requise pour les documents verrouillés';

  @override
  String inboxFiled(String title) {
    return '« $title » classé';
  }

  @override
  String get inboxUndo => 'Annuler';

  @override
  String inboxFileFailed(String error) {
    return 'Échec du classement : $error';
  }

  @override
  String get inboxEdit => 'Modifier';

  @override
  String get inboxAccept => 'Accepter';

  @override
  String get inboxReading => 'Lecture du document…';

  @override
  String get inboxNoSuggestions =>
      'Aucune suggestion. Accepter classe le document tel quel.';

  @override
  String get inboxRemove =>
      'Retirer de la boîte de réception sans modification';

  @override
  String get inboxUpdated => 'Document mis à jour';

  @override
  String inboxRemoveFailed(String error) {
    return 'Impossible de retirer le document : $error';
  }

  @override
  String get inboxStamp => 'TOUT EST CLASSÉ';

  @override
  String get inboxEmpty => 'Rien à classer';

  @override
  String get inboxHint => 'Les nouveaux documents arrivent ici.';

  @override
  String get inboxScan => 'Numériser un document';

  @override
  String get inboxLoadFailed => 'Impossible de charger la boîte de réception';

  @override
  String get searchHint => 'Rechercher des documents…';

  @override
  String searchEmpty(String query) {
    return 'Aucun résultat pour « $query »';
  }

  @override
  String get searchTryAgain =>
      'Vérifiez l’orthographe ou essayez d’autres mots-clés';

  @override
  String searchResults(int count, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count résultats',
      one: '$count résultat',
    );
    return '$_temp0 pour « $query »';
  }

  @override
  String searchFailed(String error) {
    return 'Échec de la recherche : $error';
  }

  @override
  String get searchTitle => 'Rechercher dans vos documents';

  @override
  String get searchDescription =>
      'Recherche en texte intégral dans tous les documents';

  @override
  String get searchSimilar => 'Documents similaires';

  @override
  String get searchSimilarFailed =>
      'Impossible de rechercher des documents similaires';

  @override
  String get searchSimilarEmpty => 'Aucun document similaire trouvé';

  @override
  String get searchSimilarHint =>
      'Aucun document de la bibliothèque ne ressemble encore à celui-ci.';

  @override
  String get trashDeleted => 'Supprimé';

  @override
  String trashDeletedOn(String date) {
    return 'Supprimé le $date';
  }

  @override
  String get trashRestoreSelected => 'Restaurer la sélection';

  @override
  String get trashPermanent => 'Supprimer définitivement';

  @override
  String get trashTitle => 'Corbeille';

  @override
  String get trashLoadFailed => 'Impossible de charger la corbeille';

  @override
  String get trashEmptyTitle => 'La corbeille est vide';

  @override
  String get trashEmptyHint => 'Les documents supprimés apparaîtront ici';

  @override
  String get trashRestore => 'Restaurer';

  @override
  String trashRestored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents restaurés',
      one: '$count document restauré',
    );
    return '$_temp0';
  }

  @override
  String trashRestoreFailed(String error) {
    return 'Échec de la restauration : $error';
  }

  @override
  String get trashConfirmTitle => 'Supprimer définitivement ?';

  @override
  String trashConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer définitivement $count documents ?',
      one: 'Supprimer définitivement $count document ?',
    );
    return '$_temp0 Cette action est irréversible.';
  }

  @override
  String trashRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents supprimés définitivement',
      one: '$count document supprimé définitivement',
    );
    return '$_temp0';
  }

  @override
  String trashFailed(String error) {
    return 'Échec de la suppression des documents : $error';
  }

  @override
  String get metadataNone => 'Aucun';

  @override
  String get metadataStorage => 'Chemin de stockage';

  @override
  String get metadataDate => 'Date';

  @override
  String get metadataAuto => 'Détection automatique';

  @override
  String get metadataTagsError => 'Impossible de charger les étiquettes';

  @override
  String get metadataSearchTags => 'Rechercher des étiquettes à ajouter…';

  @override
  String get metadataNoTags => 'Aucune étiquette sélectionnée';

  @override
  String get metadataSuggested => 'Suggestion';

  @override
  String get bulkClear => 'Effacer la sélection';

  @override
  String get bulkEdit => 'Modifier les métadonnées';

  @override
  String get bulkMore => 'Autres actions';

  @override
  String get bulkRemoveTags => 'Retirer des étiquettes';

  @override
  String get bulkSetStorage => 'Définir le chemin de stockage';

  @override
  String get bulkMerge => 'Fusionner';

  @override
  String get bulkRotate => 'Faire pivoter';

  @override
  String get bulkOcr => 'Relancer l’OCR';

  @override
  String bulkEditing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Modification de $count documents',
      one: 'Modification de $count document',
    );
    return '$_temp0';
  }

  @override
  String bulkCorrespondentError(String error) {
    return 'correspondant ($error)';
  }

  @override
  String bulkTypeError(String error) {
    return 'type de document ($error)';
  }

  @override
  String bulkTagError(String error) {
    return 'étiquettes ($error)';
  }

  @override
  String bulkUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents mis à jour',
      one: '$count document mis à jour',
    );
    return '$_temp0';
  }

  @override
  String get bulkTagsTitle => 'Retirer des étiquettes';

  @override
  String bulkRemove(int count) {
    return 'Retirer ($count)';
  }

  @override
  String bulkTagsRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Étiquettes retirées de $count documents',
      one: 'Étiquettes retirées de $count document',
    );
    return '$_temp0';
  }

  @override
  String bulkTagsFailed(String error) {
    return 'Impossible de retirer les étiquettes : $error';
  }

  @override
  String get bulkStorageTitle => 'Définir le chemin de stockage';

  @override
  String bulkStorageSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Chemin défini pour $count documents',
      one: 'Chemin défini pour $count document',
    );
    return '$_temp0';
  }

  @override
  String bulkStorageFailed(String error) {
    return 'Impossible de définir le chemin de stockage : $error';
  }

  @override
  String get bulkMergeTitle => 'Fusionner les documents ?';

  @override
  String bulkMergeQuestion(int count) {
    return 'Fusionner les $count documents en un seul ? Le premier document sélectionné sera le document principal.';
  }

  @override
  String bulkMerged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents fusionnés',
      one: '$count document fusionné',
    );
    return '$_temp0';
  }

  @override
  String bulkMergeFailed(String error) {
    return 'Échec de la fusion : $error';
  }

  @override
  String get bulkRotateTitle => 'Faire pivoter les documents';

  @override
  String get bulkRotate90 => '90° dans le sens horaire';

  @override
  String get bulkRotate180 => '180°';

  @override
  String get bulkRotate270 => '270° dans le sens horaire';

  @override
  String bulkRotated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents pivotés',
      one: '$count document pivoté',
    );
    return '$_temp0';
  }

  @override
  String bulkRotateFailed(String error) {
    return 'Échec de la rotation : $error';
  }

  @override
  String get bulkOcrTitle => 'Relancer l’OCR ?';

  @override
  String bulkOcrConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Relancer l’OCR sur $count documents ?',
      one: 'Relancer l’OCR sur $count document ?',
    );
    return '$_temp0 Cette opération peut prendre du temps.';
  }

  @override
  String bulkOcrStarted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'OCR relancé sur $count documents',
      one: 'OCR relancé sur $count document',
    );
    return '$_temp0';
  }

  @override
  String bulkOcrFailed(String error) {
    return 'Impossible de relancer l’OCR : $error';
  }

  @override
  String get bulkTrashTitle => 'Mettre à la corbeille ?';

  @override
  String bulkTrashConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mettre $count documents à la corbeille ?',
      one: 'Mettre $count document à la corbeille ?',
    );
    return '$_temp0';
  }

  @override
  String get bulkTrash => 'Mettre à la corbeille';

  @override
  String bulkTrashed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents mis à la corbeille',
      one: '$count document mis à la corbeille',
    );
    return '$_temp0';
  }

  @override
  String get bulkSearch => 'Rechercher…';

  @override
  String queueNotDelivered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count envois ne sont pas parvenus au serveur',
      one: '$count envoi n’est pas parvenu au serveur',
    );
    return '$_temp0';
  }

  @override
  String get queueView => 'Voir';

  @override
  String get queueReview => 'Vérifier';

  @override
  String get queueDismiss => 'Masquer';

  @override
  String queuePending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count envois en attente',
      one: '$count envoi en attente',
    );
    return '$_temp0';
  }

  @override
  String queueOpen(String label) {
    return '$label. Ouvrir la file d’envoi';
  }

  @override
  String get exportChoose => 'Choisir un dossier de téléchargement';

  @override
  String get exportUnavailable => 'Dossier de téléchargement indisponible';

  @override
  String get exportHint =>
      'Choisissez où enregistrer les fichiers. Ce dossier sera mémorisé.';

  @override
  String exportLost(String folder) {
    return 'Le dossier « $folder » a été supprimé ou son accès a été révoqué. Choisissez un autre dossier.';
  }

  @override
  String get exportShare => 'Partager plutôt';

  @override
  String get exportFolder => 'Choisir un dossier';

  @override
  String exportFailed(String folder, String error) {
    return 'Impossible d’enregistrer dans $folder : $error';
  }

  @override
  String exportSavedOne(String name, String folder) {
    return '$name enregistré dans $folder';
  }

  @override
  String exportSaved(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers enregistrés',
      one: '$count fichier enregistré',
    );
    return '$_temp0 dans $folder';
  }

  @override
  String exportPartial(int count, String folder, int failed) {
    String _temp0 = intl.Intl.pluralLogic(
      failed,
      locale: localeName,
      other: '$failed échecs',
      one: '$failed échec',
    );
    return '$count dans $folder, $_temp0';
  }

  @override
  String get chatDefaultDocument => 'Document';

  @override
  String get chatDocumentTitle => 'Discussion sur le document';

  @override
  String get chatAiTitle => 'Discussion avec l’IA';

  @override
  String get chatMore => 'Plus';

  @override
  String get chatClear => 'Effacer la discussion';

  @override
  String get chatNotConfigured => 'Discussion avec l’IA non configurée';

  @override
  String get chatConfigure =>
      'Activez l’IA sur votre serveur Paperless ou saisissez l’adresse de Paperless-AI dans les paramètres pour discuter de vos documents.';

  @override
  String get chatOpenSettings => 'Ouvrir les paramètres';

  @override
  String get chatDocumentHeading => 'Posez des questions sur ce document';

  @override
  String get chatLibraryHeading => 'Posez des questions sur vos documents';

  @override
  String get chatDocumentIntro =>
      'Demandez à l’IA de résumer ce document ou d’en expliquer le contenu.';

  @override
  String get chatLibraryIntro =>
      'Demandez à l’IA de rechercher, de résumer ou d’expliquer vos documents.';

  @override
  String get chatIndependent =>
      'Chaque question est traitée séparément. Précisez le contexte à chaque fois.';

  @override
  String get chatSummarizeDocument => 'Résume ce document';

  @override
  String get chatKeyPoints => 'Quels sont les points clés ?';

  @override
  String get chatDates => 'Relève les dates importantes';

  @override
  String get chatInvoices => 'Résume les factures récentes';

  @override
  String get chatTaxes => 'Quels documents fiscaux ai-je ?';

  @override
  String get chatContracts => 'Quels contrats expirent bientôt ?';

  @override
  String get chatThinking => 'Réflexion en cours…';

  @override
  String get chatDocumentHint => 'Question sur ce document…';

  @override
  String get chatLibraryHint => 'Question sur vos documents…';

  @override
  String get chatSend => 'Envoyer';

  @override
  String get chatStop => 'Arrêter';

  @override
  String get chatReferences => 'Documents cités :';

  @override
  String chatLimit(int limit) {
    return 'Les questions du chat natif sont limitées à $limit caractères.';
  }

  @override
  String get dashboardHeading => 'Tableau de bord';

  @override
  String get dashboardSearch => 'Rechercher';

  @override
  String get dashboardFailed => 'Impossible de charger les statistiques';

  @override
  String get dashboardDocuments => 'Documents';

  @override
  String get dashboardTags => 'Étiquettes';

  @override
  String get dashboardCorrespondents => 'Correspondants';

  @override
  String get dashboardTypes => 'Types de documents';

  @override
  String get dashboardPaths => 'Chemins de stockage';

  @override
  String get commonName => 'Nom';

  @override
  String get commonCreate => 'Créer';

  @override
  String commonLoadFailed(String error) {
    return 'Échec du chargement\n$error';
  }

  @override
  String get commonUnexpectedError => 'Une erreur inattendue s’est produite.';

  @override
  String get labelsTitle => 'Étiquettes';

  @override
  String get labelsCorrespondents => 'Correspondants';

  @override
  String get labelsTypes => 'Types de documents';

  @override
  String get labelsPaths => 'Chemins';

  @override
  String labelsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count documents',
      one: '1 document',
      zero: '0 document',
    );
    return '$_temp0';
  }

  @override
  String labelsPathSummary(String documents, String path) {
    return '$documents — $path';
  }

  @override
  String get labelsNoTags => 'Aucune étiquette';

  @override
  String get labelsTagsHint =>
      'Les étiquettes vous aident à classer et à retrouver rapidement vos documents.';

  @override
  String get labelsNoCorrespondents => 'Aucun correspondant';

  @override
  String get labelsCorrespondentsHint =>
      'Identifiez les expéditeurs et les destinataires de vos documents.';

  @override
  String get labelsNoTypes => 'Aucun type de document';

  @override
  String get labelsTypesHint =>
      'Classez les documents par type pour faciliter le filtrage.';

  @override
  String get labelsNoPaths => 'Aucun chemin de stockage';

  @override
  String get labelsPathsHint =>
      'Choisissez où stocker les documents sur le disque.';

  @override
  String get labelsCreateTag => 'Créer une étiquette';

  @override
  String get labelsEditTag => 'Modifier l’étiquette';

  @override
  String get labelsDeleteTag => 'Supprimer l’étiquette ?';

  @override
  String get labelsColor => 'Couleur (hex., ex. : #ff0000)';

  @override
  String get labelsCreateCorrespondent => 'Créer un correspondant';

  @override
  String get labelsEditCorrespondent => 'Modifier le correspondant';

  @override
  String get labelsDeleteCorrespondent => 'Supprimer le correspondant ?';

  @override
  String get labelsCreateType => 'Créer un type de document';

  @override
  String get labelsEditType => 'Modifier le type de document';

  @override
  String get labelsDeleteType => 'Supprimer le type de document ?';

  @override
  String get labelsCreatePath => 'Créer un chemin de stockage';

  @override
  String get labelsEditPath => 'Modifier le chemin de stockage';

  @override
  String get labelsDeletePath => 'Supprimer le chemin de stockage ?';

  @override
  String get labelsPath => 'Chemin';

  @override
  String labelsPathExample(String example) {
    return 'Ex. : $example';
  }

  @override
  String labelsDeleteConfirm(String name) {
    return 'Supprimer « $name » ? Cette action est irréversible.';
  }

  @override
  String labelsSaveFailed(String error) {
    return 'Échec de l’enregistrement : $error';
  }

  @override
  String labelsDeleteFailed(String error) {
    return 'Échec de la suppression : $error';
  }

  @override
  String get customFieldsEmpty => 'Aucun champ personnalisé';

  @override
  String get customFieldsHint => 'Appuyez sur + pour en créer un.';

  @override
  String get customFieldsDeleteTooltip => 'Supprimer le champ';

  @override
  String customFieldsOptionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count options',
      one: '1 option',
      zero: '0 option',
    );
    return 'Liste de choix · $_temp0';
  }

  @override
  String get customFieldsCreate => 'Créer un champ personnalisé';

  @override
  String get customFieldsType => 'Type';

  @override
  String get customFieldsOptions => 'Options séparées par des virgules';

  @override
  String get customFieldsExample => 'Ex. : Option A, Option B, Option C';

  @override
  String get customFieldsCreated => 'Champ personnalisé créé';

  @override
  String customFieldsCreateFailed(String error) {
    return 'Échec de la création : $error';
  }

  @override
  String get customFieldsRename => 'Renommer le champ';

  @override
  String get customFieldsRenamed => 'Champ renommé';

  @override
  String customFieldsRenameFailed(String error) {
    return 'Échec du renommage : $error';
  }

  @override
  String get customFieldsDelete => 'Supprimer le champ personnalisé ?';

  @override
  String customFieldsDeleteConfirm(String name) {
    return 'Supprimer « $name » ? Ce champ sera retiré de tous les documents. Cette action est irréversible.';
  }

  @override
  String get customFieldsDeleted => 'Champ personnalisé supprimé';

  @override
  String get customFieldsText => 'Texte';

  @override
  String get customFieldsUrl => 'URL';

  @override
  String get customFieldsDate => 'Date';

  @override
  String get customFieldsBoolean => 'Booléen';

  @override
  String get customFieldsInteger => 'Nombre entier';

  @override
  String get customFieldsFloat => 'Nombre décimal';

  @override
  String get customFieldsMonetary => 'Montant';

  @override
  String get customFieldsLink => 'Lien vers un document';

  @override
  String get customFieldsSelect => 'Liste de choix';

  @override
  String get templateNoTemplatesYet => 'Aucun modèle';

  @override
  String get templateEmptyHint =>
      'Appuyez sur + pour créer un modèle ou sur « Enregistrer comme modèle » lors d’un envoi.';

  @override
  String get templateCorrespondentSet => 'Correspondant défini';

  @override
  String get templateDocTypeSet => 'Type de document défini';

  @override
  String get templateStoragePathSet => 'Chemin de stockage défini';

  @override
  String get templateNoMetadata => 'Aucune métadonnée';

  @override
  String get templateCreateTitle => 'Créer un modèle';

  @override
  String get templateNameHint => 'Ex. Facture, relevé bancaire';

  @override
  String get templateCreated => 'Modèle créé';

  @override
  String get templateRenameTitle => 'Renommer le modèle';

  @override
  String get templateRenamed => 'Modèle renommé';

  @override
  String get templateDeleteTitle => 'Supprimer le modèle ?';

  @override
  String get templateDeleted => 'Modèle supprimé';

  @override
  String get workflowTitle => 'Workflow';

  @override
  String get workflowNotFound => 'Workflow introuvable';

  @override
  String get workflowStatus => 'État : ';

  @override
  String get workflowEnabled => 'Activé';

  @override
  String get workflowDisabled => 'Désactivé';

  @override
  String get workflowTriggers => 'Déclencheurs';

  @override
  String get workflowNoTriggers => 'Aucun déclencheur';

  @override
  String get workflowActions => 'Actions';

  @override
  String get workflowNoActions => 'Aucune action';

  @override
  String get workflowDeleteTitle => 'Supprimer le workflow ?';

  @override
  String get workflowDeleted => 'Workflow supprimé';

  @override
  String get workflowType => 'Type';

  @override
  String get workflowSources => 'Sources';

  @override
  String get workflowMatch => 'Correspondance';

  @override
  String get workflowAlgorithm => 'Algorithme';

  @override
  String get workflowCaseInsensitive => 'Ignorer la casse';

  @override
  String get workflowYes => 'Oui';

  @override
  String get workflowFilenameFilter => 'Filtre sur le nom de fichier';

  @override
  String get workflowPathFilter => 'Filtre sur le chemin';

  @override
  String get workflowFilterTags => 'Filtrer les étiquettes';

  @override
  String get workflowFilterCorrespondent => 'Filtrer le correspondant';

  @override
  String get workflowFilterDocType => 'Filtrer le type de document';

  @override
  String get workflowAssignTitle => 'Attribuer le titre';

  @override
  String get workflowAssignTags => 'Attribuer les étiquettes';

  @override
  String get workflowAssignCorrespondent => 'Attribuer le correspondant';

  @override
  String get workflowAssignDocType => 'Attribuer le type de document';

  @override
  String get workflowAssignStoragePath => 'Attribuer le chemin de stockage';

  @override
  String get workflowNoWorkflowsConfigured => 'Aucun workflow configuré';

  @override
  String get workflowEmptyHint =>
      'Créez vos workflows dans l’interface web de Paperless-ngx.';

  @override
  String get workflowConsumption => 'Importation';

  @override
  String get workflowDocumentAdded => 'Document ajouté';

  @override
  String get workflowDocumentUpdated => 'Document modifié';

  @override
  String get workflowRemoval => 'Suppression';

  @override
  String get workflowScheduled => 'Planifié';

  @override
  String get workflowUnknown => 'Inconnu';

  @override
  String get workflowAssignment => 'Attribution';

  @override
  String get workflowEmail => 'E-mail';

  @override
  String get workflowConsumeFolder => 'Dossier d’importation';

  @override
  String get workflowApiUpload => 'Envoi par API';

  @override
  String get workflowMailFetch => 'Récupération des e-mails';

  @override
  String get workflowNone => 'Aucun';

  @override
  String get workflowAnyWord => 'Au moins un mot';

  @override
  String get workflowAllWords => 'Tous les mots';

  @override
  String get workflowExactMatch => 'Correspondance exacte';

  @override
  String get workflowRegex => 'Expression régulière';

  @override
  String get workflowFuzzy => 'Approximatif';

  @override
  String get workflowAuto => 'Automatique';

  @override
  String workflowOrTemplateLoadError(String error) {
    return 'Échec du chargement\n$error';
  }

  @override
  String workflowOrTemplateConfirmDelete(String name) {
    return 'Supprimer « $name » ? Cette action est irréversible.';
  }

  @override
  String templateTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count étiquettes',
      one: '$count étiquette',
    );
    return '$_temp0';
  }

  @override
  String workflowTriggersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count déclencheurs',
      one: '$count déclencheur',
    );
    return '$_temp0';
  }

  @override
  String workflowActionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count actions',
      one: '$count action',
    );
    return '$_temp0';
  }

  @override
  String templateCreateError(String error) {
    return 'Échec de la création : $error';
  }

  @override
  String templateRenameError(String error) {
    return 'Échec de la modification du nom : $error';
  }

  @override
  String templateDeleteError(String error) {
    return 'Échec de la suppression : $error';
  }

  @override
  String workflowDeleteError(String error) {
    return 'Échec de la suppression du workflow : $error';
  }

  @override
  String workflowUpdateError(String error) {
    return 'Échec de la mise à jour du workflow : $error';
  }

  @override
  String get queueDeleteAll => 'Supprimer tous les envois en échec';

  @override
  String get queueReadError => 'Impossible de lire la file d’envoi';

  @override
  String get queueReopen => 'Rouvrez cet écran pour réessayer.';

  @override
  String get queueEmpty => 'Aucun envoi en attente';

  @override
  String get queueEmptyHint =>
      'Les documents partagés ou numérisés hors connexion restent ici jusqu’à leur réception par votre serveur.';

  @override
  String queueOtherWarning(int count, String servers) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count envois concernent un ou plusieurs autres serveurs',
      one: '$count envoi est destiné à un autre serveur',
    );
    return '$_temp0 ($servers).';
  }

  @override
  String queueLegacyWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count envois datent d’avant la création des profils de serveur. Leur destination est inconnue.',
      one:
          '$count envoi date d’avant la création des profils de serveur. Sa destination est inconnue.',
    );
    return '$_temp0';
  }

  @override
  String queueDeleteFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer $count envois en échec ?',
      one: 'Supprimer $count envoi en échec ?',
    );
    return '$_temp0';
  }

  @override
  String get queueBulkConsequence =>
      'Les fichiers seront supprimés de cet appareil. Si un document a uniquement été partagé avec Paperless Go, vous en supprimerez la dernière copie.';

  @override
  String queueDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count envois en échec supprimés.',
      one: '$count envoi en échec supprimé.',
    );
    return '$_temp0';
  }

  @override
  String queueStatusDate(String status, String date) {
    return '$status · mis en file le $date';
  }

  @override
  String get queueDestination => 'Destination';

  @override
  String get queueUnknownServer => 'serveur inconnu';

  @override
  String get queueNote => 'Note';

  @override
  String get queueOtherAccountNote =>
      'En attente pour un autre compte de ce serveur.';

  @override
  String get queueReassignTitle => 'Envoyer avec le compte actuel ?';

  @override
  String get queueReassignBody =>
      'Cet envoi était en attente pour un autre compte de ce serveur. Le document serait ajouté sous le compte auquel vous êtes connecté.';

  @override
  String get queueReassignConfirm => 'Envoyer';

  @override
  String get queueLegacyNote =>
      'Cet envoi est antérieur aux profils de serveur. Paperless Go ne peut pas déterminer sa destination. Supprimez cet envoi et partagez de nouveau le document.';

  @override
  String get queueAttempts => 'Tentatives';

  @override
  String get queueRetryStarted => 'Nouvelle tentative…';

  @override
  String get queueDeleteOne => 'Supprimer cet envoi ?';

  @override
  String get queueSingleConsequence =>
      'Le fichier sera supprimé de cet appareil. Si ce document a uniquement été partagé avec Paperless Go, vous en supprimerez la dernière copie.';

  @override
  String get queueWaiting => 'En attente';

  @override
  String get queueRetrying => 'Nouvelle tentative';

  @override
  String get queueFailed => 'Échec';

  @override
  String get queueOtherServer => 'En attente pour un autre serveur';

  @override
  String get queueNeedsAttention => 'À vérifier';

  @override
  String queueUnreadable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count éléments de la file sont endommagés et illisibles. Les fichiers restent sur cet appareil.',
      one:
          '$count élément de la file est endommagé et illisible. Le fichier reste sur cet appareil.',
    );
    return '$_temp0 Seul l’effacement des données de l’application permet de récupérer cet espace.';
  }

  @override
  String get queueRetention =>
      'Lorsque les tentatives d’envoi cessent, Paperless Go conserve les fichiers, car il peut s’agir de la seule copie des documents. Supprimez-les ici lorsque vous n’en avez plus besoin.';

  @override
  String get queueErrorReleased =>
      'Le délai de connexion au serveur a expiré. Les tentatives ont cessé et le fichier a été supprimé de cet appareil pour libérer de l’espace.';

  @override
  String get queueErrorAbandoned =>
      'Les tentatives ont cessé après une attente trop longue pour joindre le serveur.';

  @override
  String get queueErrorMissing => 'Le fichier n’est plus sur cet appareil.';

  @override
  String get queueErrorTags =>
      'Impossible de lire les étiquettes enregistrées pour ce document.';

  @override
  String get queueErrorUnreachable => 'Impossible de joindre le serveur.';

  @override
  String get queueErrorLookup => 'Impossible de trouver l’adresse du serveur.';

  @override
  String get queueErrorTimeout => 'Le serveur a mis trop de temps à répondre.';

  @override
  String get queueErrorSend => 'Le délai d’envoi a expiré.';

  @override
  String get queueErrorSignedOut => 'Vous n’étiez pas connecté.';

  @override
  String get queueErrorUnauthorized =>
      'Le serveur a refusé l’authentification pour cet envoi.';

  @override
  String get queueErrorForbidden =>
      'Votre compte ne permet pas d’envoyer ce document.';

  @override
  String get queueErrorTooLarge =>
      'Le serveur a refusé ce document, car il est trop volumineux.';

  @override
  String get queueErrorServer =>
      'Le serveur a rencontré un problème lors de la réception de ce document.';

  @override
  String get queueErrorGeneric => 'L’envoi n’a pas abouti.';

  @override
  String get annotateSaving => 'Enregistrement du PDF annoté…';

  @override
  String annotateShareFailed(String error) {
    return 'Échec du partage : $error';
  }

  @override
  String annotateSaveFailed(String error) {
    return 'Échec de l’enregistrement : $error';
  }

  @override
  String get annotateUndo => 'Annuler';

  @override
  String get annotateRedo => 'Rétablir';

  @override
  String get annotateLoadFailed => 'Impossible de charger le PDF';

  @override
  String get annotateNoPages => 'Aucune page trouvée';

  @override
  String annotatePage(int page, int total) {
    return 'Page $page sur $total';
  }

  @override
  String get annotatePen => 'Stylo';

  @override
  String get annotateHighlight => 'Surligner';

  @override
  String get annotateRedact => 'Masquer';

  @override
  String get annotateEraser => 'Gomme';

  @override
  String annotateColor(int index) {
    return 'Couleur $index';
  }

  @override
  String annotateWidth(int width) {
    return 'Épaisseur du trait : $width';
  }

  @override
  String get detailAuthReason =>
      'Authentifiez-vous pour afficher ce document verrouillé';

  @override
  String get detailLockedMessage => 'Ce document est verrouillé';

  @override
  String get detailAuthenticate => 'S’authentifier';

  @override
  String get detailLoadError => 'Impossible de charger le document';

  @override
  String get detailPreview => 'Afficher un aperçu du document';

  @override
  String get detailTitle => 'Titre';

  @override
  String get detailUseCreated => 'Utiliser comme date de création';

  @override
  String get detailAsn => 'Numéro de série d’archive';

  @override
  String get detailNotSet => 'Non renseigné';

  @override
  String get detailEditAsn => 'Modifier le numéro d’archive';

  @override
  String get detailAsnHint => 'Numéro de série d’archive';

  @override
  String get detailAsnClear => 'Laissez vide pour effacer';

  @override
  String get detailInvalidNumber => 'Nombre non valide';

  @override
  String get detailView => 'Afficher';

  @override
  String get detailPreviewPdf => 'Aperçu du PDF';

  @override
  String get detailChat => 'Discuter de ce document';

  @override
  String get detailSimilar => 'Documents similaires';

  @override
  String get detailSplitDocument => 'Scinder le document';

  @override
  String get detailAnnotate => 'Annoter';

  @override
  String get detailExport => 'Exporter';

  @override
  String get detailCompressShare => 'Compresser et partager';

  @override
  String get detailCompressSave => 'Compresser et enregistrer';

  @override
  String get detailProtectShare => 'Protéger par mot de passe et partager';

  @override
  String get detailProtectNotice =>
      'La copie partagée ne s’ouvre qu’avec ce mot de passe, et un mot de passe oublié est irrécupérable. Ses pages deviennent des images : le texte ne peut plus être sélectionné ni recherché et les liens ne fonctionnent plus.';

  @override
  String get detailProtectConfirm => 'Confirmer le mot de passe';

  @override
  String get detailProtectEmpty => 'Saisissez un mot de passe';

  @override
  String get detailProtectMismatch => 'Les mots de passe ne correspondent pas';

  @override
  String get detailProtectUnsupported =>
      'Utilisez uniquement des lettres latines, accentuées ou non, des chiffres et des symboles courants';

  @override
  String get detailProtectShow => 'Afficher le mot de passe';

  @override
  String get detailProtectHide => 'Masquer le mot de passe';

  @override
  String get detailProtecting => 'Protection…';

  @override
  String get detailProtectNotPdf =>
      'Ce document n’est pas un PDF et ne peut donc pas être protégé par mot de passe.';

  @override
  String detailProtectError(String error) {
    return 'Échec de la protection par mot de passe : $error';
  }

  @override
  String get detailManage => 'Gérer';

  @override
  String get detailRemoveLock => 'Retirer le verrouillage';

  @override
  String get detailLock => 'Verrouiller le document';

  @override
  String get detailRotateRight => 'Pivoter de 90° vers la droite';

  @override
  String get detailRotateHalf => 'Pivoter de 180°';

  @override
  String get detailRotateLeft => 'Pivoter de 90° vers la gauche';

  @override
  String get detailLocked => 'Document verrouillé';

  @override
  String get detailUnlockReason => 'Déverrouiller le document';

  @override
  String get detailUnlocked => 'Document déverrouillé';

  @override
  String get detailDownloading => 'Téléchargement…';

  @override
  String get detailPageRanges => 'Plages de pages';

  @override
  String get detailPageRangesHint => 'Ex. 1-3, 4-6';

  @override
  String get detailSplit => 'Scinder';

  @override
  String get detailSplitDone => 'Document scindé';

  @override
  String get detailQuality => 'Choisir la qualité de compression';

  @override
  String get detailCompressing => 'Compression…';

  @override
  String get detailTrashMessage =>
      'Le document sera placé dans la corbeille. Vous pourrez le restaurer plus tard.';

  @override
  String get detailCreated => 'Création';

  @override
  String get detailEditDetails => 'Modifier les détails';

  @override
  String get detailNoFields =>
      'Aucun champ personnalisé configuré sur ce serveur';

  @override
  String get detailNoValues =>
      'Aucune valeur. Appuyez sur + pour en ajouter une.';

  @override
  String get detailAllFields =>
      'Tous les champs personnalisés sont déjà attribués';

  @override
  String get detailAddField => 'Ajouter un champ personnalisé';

  @override
  String get detailNo => 'Non';

  @override
  String get detailNotes => 'Notes';

  @override
  String get detailNoNotes => 'Aucune note pour le moment';

  @override
  String get detailAddNote => 'Ajouter une note';

  @override
  String get detailNoteHint => 'Saisissez une note…';

  @override
  String get detailAdd => 'Ajouter';

  @override
  String get detailLinkCreated => 'Lien de partage créé';

  @override
  String get detailLinkDeleted => 'Lien de partage supprimé';

  @override
  String get detailShareSettingsError =>
      'Impossible de lire les paramètres des liens de partage.';

  @override
  String get detailLinks => 'Liens de partage';

  @override
  String get detailAddLink => 'Ajouter un lien de partage';

  @override
  String get detailLinkExpiry => 'Expiration';

  @override
  String detailLinkDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '1 jour',
    );
    return '$_temp0';
  }

  @override
  String get detailLinkNever => 'Jamais';

  @override
  String get detailLinkFileVersion => 'Version du fichier';

  @override
  String get detailLinkArchive => 'Archive';

  @override
  String get detailLinkOriginal => 'Original';

  @override
  String get detailLinkNoArchive =>
      'Ce document n’a pas de version archivée : le lien partage le fichier original.';

  @override
  String detailExpiredOn(String date) {
    return 'A expiré le $date';
  }

  @override
  String get detailExpiryUnknown => 'Date d’expiration inconnue';

  @override
  String get detailLinksIncomplete =>
      'Vous ne pouvez pas modifier ce document : les liens de partage créés par d’autres personnes peuvent ne pas être affichés.';

  @override
  String get detailLinksLoadError =>
      'Impossible de charger les liens de partage.';

  @override
  String get detailNoLinks => 'Aucun lien de partage';

  @override
  String get detailCheckUrl => 'Vérifiez l’URL publique dans les paramètres.';

  @override
  String get detailNoExpiration => 'Sans date d’expiration';

  @override
  String get detailDeleteLink => 'Supprimer le lien';

  @override
  String get detailCopied => 'Lien copié dans le presse-papiers';

  @override
  String get detailAiSuggested => 'Suggestions de l’IA';

  @override
  String get detailAiUpload => 'IA appliquée à l’envoi';

  @override
  String get detailAiEdits => 'Modifications par l’IA';

  @override
  String get detailCleared => 'Valeur effacée';

  @override
  String get detailRemoveHistory => 'Retirer de l’historique';

  @override
  String get detailContent => 'Contenu';

  @override
  String get detailContentFind => 'Rechercher dans le contenu';

  @override
  String get detailContentPreviousMatch => 'Occurrence précédente';

  @override
  String get detailContentNextMatch => 'Occurrence suivante';

  @override
  String get detailContentCloseFind => 'Fermer la recherche';

  @override
  String get detailContentNoMatches => 'Aucun résultat';

  @override
  String detailContentMatchCount(int current, int total) {
    return '$current sur $total';
  }

  @override
  String detailContentMatchCountLabel(int current, int total) {
    return 'Occurrence $current sur $total';
  }

  @override
  String get previewLoading => 'Chargement…';

  @override
  String get previewTitle => 'Aperçu';

  @override
  String get previewUnavailable => 'Aucun aperçu pour ce type de fichier';

  @override
  String get previewOtherApp =>
      'Ce document n’est pas un PDF. Partagez-le pour l’ouvrir dans une autre application.';

  @override
  String detailScanned(String date) {
    return 'Numérisé le $date';
  }

  @override
  String detailRotated(int degrees) {
    return 'Rotation de $degrees°';
  }

  @override
  String detailField(int id) {
    return 'Champ $id';
  }

  @override
  String detailExpires(String date) {
    return 'Expire le $date';
  }

  @override
  String detailEditField(String name) {
    return 'Modifier le champ « $name »';
  }

  @override
  String previewPages(int page, int total) {
    return 'Page $page sur $total';
  }

  @override
  String get previewSearch => 'Rechercher dans le document';

  @override
  String get previewSearchClose => 'Fermer la recherche';

  @override
  String get previewPreviousMatch => 'Occurrence précédente';

  @override
  String get previewNextMatch => 'Occurrence suivante';

  @override
  String get previewSearching => 'Recherche en cours…';

  @override
  String get previewNoMatches => 'Aucun résultat';

  @override
  String get previewNoText =>
      'Ce fichier ne contient pas de texte à rechercher';

  @override
  String get previewSearchFailed =>
      'Impossible d’effectuer la recherche dans ce fichier';

  @override
  String previewMatchCount(int current, int total) {
    return '$current sur $total';
  }

  @override
  String previewMatchCountLabel(int current, int total) {
    return 'Occurrence $current sur $total';
  }

  @override
  String previewMissingPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count pages n’ont pas pu être chargées. La recherche peut être incomplète.',
      one: '1 page n’a pas pu être chargée. La recherche peut être incomplète.',
    );
    return '$_temp0';
  }

  @override
  String previewFileType(String extension) {
    return 'Aucun aperçu pour les fichiers .$extension';
  }

  @override
  String detailTitleError(String error) {
    return 'Impossible de modifier le titre : $error';
  }

  @override
  String detailDateError(String error) {
    return 'Impossible de modifier la date : $error';
  }

  @override
  String detailAsnError(String error) {
    return 'Impossible de modifier le numéro d’archive : $error';
  }

  @override
  String detailMetadataError(String error) {
    return 'Impossible de modifier les détails : $error';
  }

  @override
  String detailDownloadError(String error) {
    return 'Échec du téléchargement : $error';
  }

  @override
  String detailSplitError(String error) {
    return 'Impossible de scinder le document : $error';
  }

  @override
  String detailOpenError(String error) {
    return 'Impossible de charger le document : $error';
  }

  @override
  String detailCompressError(String error) {
    return 'Échec de la compression : $error';
  }

  @override
  String detailUpdateFieldError(String error) {
    return 'Impossible de modifier le champ : $error';
  }

  @override
  String detailAddFieldError(String error) {
    return 'Impossible d’ajouter le champ : $error';
  }

  @override
  String detailNotesError(String error) {
    return 'Impossible de charger les notes : $error';
  }

  @override
  String detailDeleteNoteError(String error) {
    return 'Impossible de supprimer la note : $error';
  }

  @override
  String detailAddNoteError(String error) {
    return 'Impossible d’ajouter la note : $error';
  }

  @override
  String detailCreateLinkError(String error) {
    return 'Impossible de créer le lien : $error';
  }

  @override
  String detailDeleteLinkError(String error) {
    return 'Impossible de supprimer le lien : $error';
  }

  @override
  String get detailQualityLow => 'Faible (fichier le plus petit)';

  @override
  String get detailQualityMedium => 'Moyenne';

  @override
  String get detailQualityHigh => 'Élevée (meilleure qualité)';

  @override
  String get aiSuggest => 'Demander des suggestions à l’IA';

  @override
  String get aiSuggestDisclosure =>
      'Envoie le texte de ce document au fournisseur d’IA de votre serveur';

  @override
  String get aiErrorAiDisabled =>
      'L’IA est désactivée sur votre serveur Paperless.';

  @override
  String get aiErrorAiMisconfigured =>
      'Les paramètres d’IA de votre serveur Paperless sont invalides. Demandez à l’administrateur de les vérifier.';

  @override
  String get aiErrorCannotEdit =>
      'Vous ne pouvez pas modifier ce document. L’IA ne peut donc pas suggérer de modifications.';

  @override
  String get aiErrorDocumentGone => 'Ce document n’existe plus sur le serveur.';

  @override
  String get aiErrorServerError =>
      'Le serveur a rencontré une erreur. Son service d’IA est peut-être inaccessible.';

  @override
  String get aiErrorAiRejected =>
      'Le service d’IA a rejeté la demande. L’administrateur du serveur peut consulter les journaux de Paperless pour en savoir plus.';

  @override
  String get aiErrorAiTimedOut =>
      'Le délai d’attente du service d’IA a expiré. Réessayez plus tard.';

  @override
  String get aiErrorProxyTimeout =>
      'Le proxy de votre serveur a cessé d’attendre la réponse de l’IA. Réessayez dans une minute. Le serveur peut encore terminer la demande et conserver la réponse.';

  @override
  String get aiErrorTooSlow =>
      'L’IA a mis trop de temps à répondre. Réessayez plus tard.';

  @override
  String get aiErrorLibraryUnavailable =>
      'Impossible de charger vos étiquettes, correspondants ou types de documents. Vérifiez votre connexion et réessayez.';

  @override
  String get aiErrorLibraryForbidden =>
      'Impossible de charger vos étiquettes, correspondants ou types de documents. Votre compte ne vous permet pas de les consulter.';

  @override
  String get aiErrorFailed => 'Impossible d’obtenir des suggestions de l’IA.';

  @override
  String get aiNoChanges => 'Aucune modification suggérée';

  @override
  String get aiProgress =>
      'Demande de suggestions à l’IA… Cela peut prendre une ou deux minutes.\n\nAnnuler met fin à l’attente. Le serveur peut encore terminer la demande.';

  @override
  String get aiUseTitle => 'Utiliser ce titre';

  @override
  String get aiSuggestions => 'Suggestions de l’IA';

  @override
  String get aiNewNames => 'Absents de votre bibliothèque';

  @override
  String get aiCreateFirst =>
      'Créez-les d’abord dans Paperless pour pouvoir les utiliser.';

  @override
  String get aiNotLoaded =>
      'Éléments pas encore chargés dans l’application. Réessayez plus tard.';

  @override
  String get aiDocumentTypes => 'Types de documents';

  @override
  String get aiStoragePaths => 'Chemins de stockage';

  @override
  String get aiDateInfo =>
      'À titre indicatif uniquement. La date du document reste inchangée.';

  @override
  String aiDates(String value) {
    return 'Dates dans le document : $value';
  }

  @override
  String aiCorrespondent(String value) {
    return 'Correspondant suggéré par l’IA : $value';
  }

  @override
  String aiDocumentType(String value) {
    return 'Type de document suggéré par l’IA : $value';
  }

  @override
  String aiStoragePath(String value) {
    return 'Chemin de stockage suggéré par l’IA : $value';
  }

  @override
  String aiItems(String kind, String names) {
    return '$kind : $names';
  }

  @override
  String get scanAddDocument => 'Ajouter un document';

  @override
  String get scanSteps => 'Numérisez, vérifiez et envoyez';

  @override
  String get scanEnhancement => 'AMÉLIORATION';

  @override
  String get scanPresetSaveError =>
      'Impossible d’enregistrer ce réglage. Réessayez.';

  @override
  String get scanBatch => 'Par lot';

  @override
  String get scanUploadFile => 'Importer';

  @override
  String scanCameraError(String error) {
    return 'Erreur de numérisation : $error';
  }

  @override
  String scanPickerError(String error) {
    return 'Erreur de sélection du fichier : $error';
  }

  @override
  String get scanMixedFiles =>
      'Sélectionnez un seul PDF ou uniquement des images.';

  @override
  String get scanDocument => 'Numériser';

  @override
  String get scanCamera => 'Avec l’appareil photo';

  @override
  String scanCaptured(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages numérisées',
      one: '1 page numérisée',
      zero: '0 page numérisée',
    );
    return '$_temp0';
  }

  @override
  String get scanCrop => 'Recadrer';

  @override
  String get scanReset => 'Réinitialiser';

  @override
  String get scanApplyCrop => 'Appliquer le recadrage';

  @override
  String scanCropError(String error) {
    return 'Échec du recadrage : $error';
  }

  @override
  String scanPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
      zero: '0 page',
    );
    return '$_temp0';
  }

  @override
  String scanReview(String pages) {
    return 'Vérifier · $pages';
  }

  @override
  String get scanNoPages => 'Aucune page';

  @override
  String scanPage(int page) {
    return 'Page $page';
  }

  @override
  String get scanContinue => 'Continuer';

  @override
  String get scanAdjust => 'Régler l’image et la qualité';

  @override
  String scanPrepareError(String error) {
    return 'Impossible de préparer le document : $error';
  }

  @override
  String scanRotateError(String error) {
    return 'Échec de la rotation : $error';
  }

  @override
  String get scanLastPage => 'Impossible de supprimer la dernière page';

  @override
  String get scanRemovePage => 'Supprimer la page';

  @override
  String get scanRotateLeft => 'Tourner à gauche';

  @override
  String get scanRotateRight => 'Tourner à droite';

  @override
  String get scanMoveLeft => 'Déplacer vers la gauche';

  @override
  String get scanMoveRight => 'Déplacer vers la droite';

  @override
  String scanUnreadablePage(int page) {
    return 'La page $page est illisible et ne figurerait pas dans le PDF. Numérisez-la de nouveau, puis réessayez.';
  }

  @override
  String scanUnreadablePages(String pages) {
    return 'Les pages $pages sont illisibles et ne figureraient pas dans le PDF. Numérisez-les de nouveau, puis réessayez.';
  }

  @override
  String scanEnhance(int page, int total) {
    return 'Améliorer ($page/$total)';
  }

  @override
  String get scanOriginal => 'Original';

  @override
  String get scanShowOriginal => 'Appuyez longuement pour voir l’original';

  @override
  String scanStage(int page, String stage, int percent) {
    return 'Page $page : $stage  $percent %';
  }

  @override
  String scanProgress(int current, int total) {
    return 'Traitement en cours ($current/$total)…';
  }

  @override
  String scanPdfError(String error) {
    return 'Échec de la création du PDF : $error';
  }

  @override
  String get scanUpload => 'Envoyer';

  @override
  String get scanGenerating => 'Création du PDF…';

  @override
  String scanPdfReady(String size) {
    return 'PDF prêt — $size';
  }

  @override
  String get scanQuality => 'Qualité';

  @override
  String scanBytes(String size) {
    return '$size o';
  }

  @override
  String scanKilobytes(String size) {
    return '$size Ko';
  }

  @override
  String scanMegabytes(String size) {
    return '$size Mo';
  }

  @override
  String get scanUploadSuccess => 'Document envoyé !';

  @override
  String get scanUploadQueued => 'Hors connexion. Envoi mis en attente.';

  @override
  String get scanUploadScanTitle => 'Envoyer le scan';

  @override
  String get scanUploadFileTitle => 'Envoyer un fichier';

  @override
  String get scanUploadApplyTemplate => 'Appliquer un modèle';

  @override
  String get scanUploadTitle => 'Titre';

  @override
  String get scanUploadTitleHint =>
      'Laissez vide pour une détection automatique';

  @override
  String get scanUploadEdit => 'Modifier les détails';

  @override
  String get scanUploadSending => 'Envoi en cours…';

  @override
  String get scanUploadProcessing => 'Traitement du document…';

  @override
  String get scanUploadSaveTemplate => 'Enregistrer comme modèle';

  @override
  String get scanUploadNoMetadata =>
      'Aucune métadonnée. Ajoutez des détails ci-dessous.';

  @override
  String get scanUploadNoTemplates => 'Aucun modèle enregistré';

  @override
  String get scanUploadApplyHeading => 'Appliquer un modèle';

  @override
  String get scanUploadSaveHeading => 'Enregistrer comme modèle';

  @override
  String get scanUploadTemplateName => 'Nom du modèle';

  @override
  String get scanUploadTemplateExample => 'Ex. : facture, relevé bancaire';

  @override
  String scanUploadFailure(String error) {
    return 'Échec de l’envoi : $error';
  }

  @override
  String get scanUnknownError => 'Erreur inconnue';

  @override
  String scanPreviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages numérisées',
      one: '1 page numérisée',
      zero: '0 page numérisée',
    );
    return '$_temp0';
  }

  @override
  String scanAddValue(String value) {
    return 'Ajouter $value';
  }

  @override
  String scanTemplateAppliedWithout(String name, String items) {
    return 'Modèle « $name » appliqué. Omis, introuvable sur le serveur : $items';
  }

  @override
  String scanTemplateApplied(String name) {
    return 'Modèle « $name » appliqué';
  }

  @override
  String scanTemplateSaved(String name) {
    return 'Modèle « $name » enregistré';
  }

  @override
  String scanTemplateError(String error) {
    return 'Impossible d’enregistrer le modèle : $error';
  }

  @override
  String get scanPresetNoneLabel => 'Aucun';

  @override
  String get scanPresetAutoLabel => 'Auto';

  @override
  String get scanPresetReceiptLabel => 'Ticket';

  @override
  String get scanPresetBwTextLabel => 'Texte N&B';

  @override
  String get scanPresetColorDocumentLabel => 'Doc. couleur';

  @override
  String get scanPresetPhotoLabel => 'Photo';

  @override
  String get scanPresetNoneDescription => 'Aucun traitement';

  @override
  String get scanPresetAutoDescription => 'Redressement, contraste et netteté';

  @override
  String get scanPresetReceiptDescription =>
      'Redressement, contraste élevé et noir et blanc pour le papier thermique';

  @override
  String get scanPresetBwTextDescription =>
      'Redressement, contraste, netteté et passage en noir et blanc';

  @override
  String get scanPresetColorDocumentDescription =>
      'Redressement, contraste et netteté en conservant les couleurs';

  @override
  String get scanPresetPhotoDescription =>
      'Léger gain de netteté sans autre modification';

  @override
  String get scanStageReadingFile => 'Lecture du fichier';

  @override
  String get scanStageDetectingSkew => 'Détection de l’inclinaison';

  @override
  String get scanStageDecoding => 'Décodage';

  @override
  String get scanStageResizing => 'Redimensionnement';

  @override
  String get scanStageDeskewing => 'Redressement';

  @override
  String get scanStageApplyingFilters => 'Application des filtres';

  @override
  String get scanStageAdjustingContrast => 'Réglage du contraste';

  @override
  String get scanStageSharpening => 'Amélioration de la netteté';

  @override
  String get scanStageRemovingShadows => 'Suppression des ombres';

  @override
  String get scanStageBinarizing => 'Conversion en noir et blanc';

  @override
  String get scanStageEncoding => 'Encodage';

  @override
  String get scanStageDone => 'Terminé';

  @override
  String scanPartialShare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fichiers partagés illisibles ont été ignorés.',
      one: '1 fichier partagé illisible a été ignoré.',
    );
    return '$_temp0';
  }

  @override
  String scanUnreadableShare(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Impossible de lire les $count fichiers partagés. Partagez-les à nouveau depuis l’application d’origine.',
      one:
          'Impossible de lire le fichier partagé. Partagez-le à nouveau depuis l’application d’origine.',
    );
    return '$_temp0';
  }

  @override
  String get apiCertificate =>
      'Cet appareil ne reconnaît pas le certificat de sécurité du serveur. Si votre serveur utilise une autorité de certification privée, installez son certificat racine dans les paramètres Android → Sécurité → Installer un certificat (certificat CA), puis redémarrez Paperless Go.';

  @override
  String get apiServerTooOld =>
      'Ce serveur est trop ancien. Paperless Go nécessite Paperless-ngx 2.16 ou une version plus récente.';

  @override
  String get apiAppTooOld =>
      'Ce serveur ne prend plus en charge cette version de Paperless Go. Mettez l’application à jour.';

  @override
  String get apiVersionMismatch =>
      'Le serveur a refusé la version d’API utilisée par l’application. Paperless Go nécessite Paperless-ngx 2.16 ou une version plus récente. Si votre serveur est déjà plus récent, mettez l’application à jour.';

  @override
  String get apiUnexpected => 'Une erreur inattendue est survenue.';

  @override
  String get apiSecureConnection =>
      'Impossible d’établir une connexion sécurisée au serveur.';

  @override
  String get apiTimeout =>
      'Le serveur a mis trop de temps à répondre. Vérifiez votre connexion et réessayez.';

  @override
  String get apiUnreachable =>
      'Serveur inaccessible. Vérifiez votre connexion.';

  @override
  String get apiCancelled => 'La requête a été annulée.';

  @override
  String get apiRejected => 'Le serveur a refusé la requête.';

  @override
  String get apiExpired => 'Votre session a expiré. Veuillez vous reconnecter.';

  @override
  String get apiMissing => 'Élément introuvable.';

  @override
  String get apiConflict =>
      'Conflit avec l’état actuel. L’élément a peut-être été modifié.';

  @override
  String get apiTooLarge => 'Le fichier est trop volumineux pour le serveur.';

  @override
  String get apiRateLimit =>
      'Trop de requêtes. Patientez un instant et réessayez.';

  @override
  String get apiServer =>
      'Le serveur a rencontré un problème. Veuillez réessayer.';

  @override
  String get chatServiceMissing =>
      'Adresse de Paperless-AI manquante. Indiquez-la dans les paramètres.';

  @override
  String get chatGenerationFailed =>
      'Une erreur est survenue lors de la génération de la réponse.';

  @override
  String get chatNoContent =>
      'Je n’ai trouvé aucun contenu permettant de répondre à votre question.';

  @override
  String get uploadLocalMissing =>
      'Le fichier n’est plus disponible sur cet appareil.';

  @override
  String get uploadCannotQueue =>
      'Impossible de conserver le fichier pour un envoi ultérieur.';

  @override
  String get uploadTimeout =>
      'Le délai de 5 minutes a expiré. Le serveur traite peut-être encore le document.';

  @override
  String get uploadProcessFailed => 'Échec du traitement du fichier envoyé';

  @override
  String get uploadPollAuth =>
      'Erreur d’authentification lors de la vérification de l’état. Veuillez vous reconnecter.';

  @override
  String get a11yRefresh => 'Actualiser';

  @override
  String a11yTag(String name) {
    return 'Étiquette $name';
  }

  @override
  String a11yMoreTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres étiquettes',
      one: '1 autre étiquette',
    );
    return '$_temp0';
  }

  @override
  String a11yRemoveValue(String value) {
    return 'Retirer $value';
  }

  @override
  String get loginShowPassword => 'Afficher le mot de passe';

  @override
  String get loginHidePassword => 'Masquer le mot de passe';

  @override
  String get a11yShowOriginal => 'Afficher la page originale';

  @override
  String get a11yCropTopLeft => 'Coin supérieur gauche du recadrage';

  @override
  String get a11yCropTopRight => 'Coin supérieur droit du recadrage';

  @override
  String get a11yCropBottomLeft => 'Coin inférieur gauche du recadrage';

  @override
  String get a11yCropBottomRight => 'Coin inférieur droit du recadrage';

  @override
  String get a11yCropTop => 'Bord supérieur du recadrage';

  @override
  String get a11yCropBottom => 'Bord inférieur du recadrage';

  @override
  String get a11yCropLeft => 'Bord gauche du recadrage';

  @override
  String get a11yCropRight => 'Bord droit du recadrage';

  @override
  String get a11yMoveUp => 'Déplacer vers le haut';

  @override
  String get a11yMoveDown => 'Déplacer vers le bas';
}
