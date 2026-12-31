import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants.dart';

class SecureStorageService {
  final FlutterSecureStorage _storage;

  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  Future<void> saveServerUrl(String url) =>
      _storage.write(key: StorageKeys.serverUrl, value: url);

  Future<String?> getServerUrl() =>
      _storage.read(key: StorageKeys.serverUrl);

  Future<void> saveApiToken(String token) =>
      _storage.write(key: StorageKeys.apiToken, value: token);

  // The account the offline lists were fetched for.
  Future<void> saveCacheOwner(String account) =>
      _storage.write(key: StorageKeys.cacheOwner, value: account);

  Future<String?> getCacheOwner() =>
      _storage.read(key: StorageKeys.cacheOwner);

  Future<void> deleteApiToken() =>
      _storage.delete(key: StorageKeys.apiToken);

  Future<String?> getApiToken() =>
      _storage.read(key: StorageKeys.apiToken);

  Future<void> saveUsername(String username) =>
      _storage.write(key: StorageKeys.username, value: username);

  Future<String?> getUsername() =>
      _storage.read(key: StorageKeys.username);

  Future<void> saveAiChatBackend(String backend) =>
      _storage.write(key: StorageKeys.aiChatBackend, value: backend);

  Future<String?> getAiChatBackend() =>
      _storage.read(key: StorageKeys.aiChatBackend);

  // Paperless-AI settings, kept per [account]: one server's address and
  // password must never be used while signed in to another.
  static const _aiChatKeys = [
    StorageKeys.aiChatUrl,
    StorageKeys.aiChatUsername,
    StorageKeys.aiChatPassword,
  ];

  Future<void> saveAiChatUrl(String account, String url) =>
      _storage.write(key: '${StorageKeys.aiChatUrl}:$account', value: url);

  Future<String?> getAiChatUrl(String account) =>
      _storage.read(key: '${StorageKeys.aiChatUrl}:$account');

  Future<void> saveAiChatUsername(String account, String username) => _storage
      .write(key: '${StorageKeys.aiChatUsername}:$account', value: username);

  Future<String?> getAiChatUsername(String account) =>
      _storage.read(key: '${StorageKeys.aiChatUsername}:$account');

  Future<void> saveAiChatPassword(String account, String password) => _storage
      .write(key: '${StorageKeys.aiChatPassword}:$account', value: password);

  Future<String?> getAiChatPassword(String account) =>
      _storage.read(key: '${StorageKeys.aiChatPassword}:$account');

  /// Gives the settings saved before they were per account to [account], the
  /// one signed in at the upgrade.
  Future<void> claimAiChatSettings(String account) async {
    for (final key in _aiChatKeys) {
      final value = await _storage.read(key: key);
      if (value == null) continue;
      if (await _storage.read(key: '$key:$account') == null) {
        await _storage.write(key: '$key:$account', value: value);
      }
      await _storage.delete(key: key);
    }
  }

  Future<void> deleteAiChatSettings(String account) async {
    for (final key in _aiChatKeys) {
      await _storage.delete(key: '$key:$account');
    }
  }

  Future<void> saveThemeMode(String mode) =>
      _storage.write(key: StorageKeys.themeMode, value: mode);

  Future<String?> getThemeMode() =>
      _storage.read(key: StorageKeys.themeMode);

  Future<void> saveStartScreen(String name) =>
      _storage.write(key: StorageKeys.startScreen, value: name);

  Future<String?> getStartScreen() =>
      _storage.read(key: StorageKeys.startScreen);

  // Where the inbox starts, as a JSON map by server URL.
  Future<void> saveInboxStarts(String json) =>
      _storage.write(key: StorageKeys.inboxStarts, value: json);

  Future<String?> getInboxStarts() =>
      _storage.read(key: StorageKeys.inboxStarts);

  Future<void> saveScannerPreset(String name) =>
      _storage.write(key: StorageKeys.scannerPreset, value: name);

  Future<String?> getScannerPreset() =>
      _storage.read(key: StorageKeys.scannerPreset);

  Future<void> saveBiometricGrace(int minutes) =>
      _storage.write(key: StorageKeys.biometricGrace, value: minutes.toString());

  Future<String?> getBiometricGrace() =>
      _storage.read(key: StorageKeys.biometricGrace);

  Future<void> saveBiometricLock(bool enabled) =>
      _storage.write(key: StorageKeys.biometricLock, value: enabled.toString());

  Future<bool> getBiometricLock() async {
    final value = await _storage.read(key: StorageKeys.biometricLock);
    return value == 'true';
  }

  // Until the current login is saved as a named server profile.
  Future<String?> getStandaloneShareUrl() =>
      _storage.read(key: StorageKeys.standaloneShareUrl);

  Future<void> saveStandaloneShareUrl(String? url) =>
      _storage.write(key: StorageKeys.standaloneShareUrl, value: url);

  // Server profiles (JSON-encoded list)
  Future<void> saveServerProfiles(String json) =>
      _storage.write(key: StorageKeys.serverProfiles, value: json);

  Future<String?> getServerProfiles() =>
      _storage.read(key: StorageKeys.serverProfiles);

  Future<void> saveActiveProfileIndex(int index) =>
      _storage.write(key: StorageKeys.activeProfileIndex, value: index.toString());

  Future<int> getActiveProfileIndex() async {
    final value = await _storage.read(key: StorageKeys.activeProfileIndex);
    return int.tryParse(value ?? '') ?? 0;
  }

  // Downloads destination (SAF tree URI + its display name).
  Future<void> saveDownloadsUri(String uri) =>
      _storage.write(key: StorageKeys.downloadsUri, value: uri);

  Future<String?> getDownloadsUri() =>
      _storage.read(key: StorageKeys.downloadsUri);

  Future<void> saveDownloadsName(String name) =>
      _storage.write(key: StorageKeys.downloadsName, value: name);

  Future<String?> getDownloadsName() =>
      _storage.read(key: StorageKeys.downloadsName);

  Future<void> clearDownloadsDestination() async {
    await _storage.delete(key: StorageKeys.downloadsUri);
    await _storage.delete(key: StorageKeys.downloadsName);
  }

  Future<void> clearAll() => _storage.deleteAll();
}
