import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../api/dio_client.dart';
import '../database/cache_provider.dart';
// Cyclic with export_destination_providers.dart (it needs secureStorageProvider,
// logout() needs exportDestinationServiceProvider). Both sides are lazy
// top-level finals, so there is no init-order hazard; constructing the
// service inline here instead would make logout untestable with a fake SAF.
import '../services/export_destination_providers.dart';
import '../settings/biometric_grace.dart';
import 'auth_service.dart';
import 'secure_storage.dart';

part 'auth_provider.g.dart';

@riverpod
SecureStorageService secureStorage(Ref ref) => SecureStorageService();

@riverpod
AuthService authService(Ref ref) =>
    AuthService(storage: ref.watch(secureStorageProvider));

@riverpod
class AuthState extends _$AuthState {
  @override
  Future<AuthStatus> build() async {
    final authService = ref.watch(authServiceProvider);
    final credentials = await authService.getSavedCredentials();
    if (credentials != null) {
      return AuthStatus.authenticated(
        serverUrl: credentials.serverUrl,
        token: credentials.token,
      );
    }
    return const AuthStatus.unauthenticated();
  }

  Future<void> loginWithCredentials(String serverUrl, String username, String password) async {
    state = const AsyncLoading();
    try {
      final authService = ref.read(authServiceProvider);
      final token = await authService.loginWithCredentials(serverUrl, username, password);
      state = AsyncData(AuthStatus.authenticated(serverUrl: serverUrl, token: token));
    } catch (e) {
      state = const AsyncData(AuthStatus.unauthenticated());
      rethrow;
    }
  }

  Future<void> loginWithToken(String serverUrl, String token) async {
    state = const AsyncLoading();
    try {
      final authService = ref.read(authServiceProvider);
      await authService.loginWithToken(serverUrl, token);
      state = AsyncData(AuthStatus.authenticated(serverUrl: serverUrl, token: token));
    } catch (e) {
      state = const AsyncData(AuthStatus.unauthenticated());
      rethrow;
    }
  }

  /// Moves the session to a server that [AuthService.verifyToken] has already
  /// accepted, so a refused or unreachable server never ends this session.
  ///
  /// Throws if the new session cannot be saved. The current one then goes on,
  /// and [undo] puts back what the caller stored for the switch.
  Future<void> switchSession(
    String serverUrl,
    String token, {
    required Future<void> Function() undo,
  }) async {
    final before = state.valueOrNull ?? const AuthStatus.unauthenticated();
    // Loading in between is what makes the upload queue drain for the new
    // server.
    state = const AsyncLoading();
    final switching = state;
    final authService = ref.read(authServiceProvider);
    try {
      await authService.saveSession(serverUrl, token);
    } catch (_) {
      // Signed out meanwhile: there is no session to put back.
      if (!identical(state, switching)) return;
      try {
        await undo();
        // The new address may be stored next to the old token.
        if (before is Authenticated) {
          await authService.saveSession(before.serverUrl, before.token);
        }
      } catch (e) {
        debugPrint('Could not restore the session: ${e.runtimeType}');
      }
      if (!identical(state, switching)) return;
      state = AsyncData(before);
      rethrow;
    }
    // The offline fallbacks must never answer with the other server's data.
    // Pending uploads stay: they are tagged with their own server.
    await _clearServerCache();
    // Signed out meanwhile.
    if (!identical(state, switching)) return;
    state = AsyncData(AuthStatus.authenticated(serverUrl: serverUrl, token: token));
  }

  Future<void> _clearServerCache() async {
    try {
      await ref.read(cacheRepositoryProvider).clearServerCache();
    } catch (_) {
      // Cache may not be initialized yet
    }
  }

  Future<void> loginWithSso(
    String serverUrl,
    SsoProvider provider, {
    String? appClientId,
  }) async {
    state = const AsyncLoading();
    try {
      final authService = ref.read(authServiceProvider);
      final token = await authService.loginWithSso(
        serverUrl,
        provider,
        appClientId: appClientId,
      );
      state = AsyncData(
        token == null
            ? const AuthStatus.unauthenticated()
            : AuthStatus.authenticated(serverUrl: serverUrl, token: token),
      );
    } catch (e) {
      state = const AsyncData(AuthStatus.unauthenticated());
      rethrow;
    }
  }

  Future<void> logout() async {
    final authService = ref.read(authServiceProvider);
    await _clearServerCache();
    // Release the OS write grant on the downloads folder before the stored
    // URI it is keyed by is wiped below; afterwards nothing could revoke it.
    // Best effort only: a broken plugin channel must never keep the user
    // signed in.
    try {
      await ref.read(exportDestinationServiceProvider).forget();
    } on Exception catch (e) {
      debugPrint('Could not release the downloads folder on logout: $e');
    }
    await authService.logout();
    // clearAll removed these settings. Keep the next session in sync even
    // when it starts in this same process.
    ref.read(biometricLockProvider.notifier).resetAfterLogout();
    ref.invalidate(biometricGraceProvider);
    state = const AsyncData(AuthStatus.unauthenticated());
  }
}

/// Thrown when something needs an authenticated client and there is no session
/// — no server configured yet, or the user is signed out.
///
/// A named type rather than a bare [StateError] because callers branch on it:
/// the upload queue treats it as "park this document and retry after login".
/// Matching `StateError` there would also swallow every unrelated bad-state bug
/// into a silent retry loop, and would break on a Riverpod upgrade that wraps
/// provider build errors rather than rethrowing the original object.
class NotAuthenticatedException implements Exception {
  const NotAuthenticatedException();

  @override
  String toString() => 'Not authenticated';
}

/// Provides an authenticated Dio instance. Throws if not authenticated.
/// Closes the previous instance when auth state changes.
@Riverpod(keepAlive: true)
Dio dio(Ref ref) {
  final authStatus = ref.watch(authStateProvider).valueOrNull;
  if (authStatus == null || !authStatus.isAuthenticated) {
    throw const NotAuthenticatedException();
  }
  final dio = DioClient.create(authStatus.serverUrl!, authStatus.token!);
  ref.onDispose(() => dio.close());
  return dio;
}

sealed class AuthStatus {
  const AuthStatus();
  const factory AuthStatus.authenticated({
    required String serverUrl,
    required String token,
  }) = Authenticated;
  const factory AuthStatus.unauthenticated() = Unauthenticated;

  bool get isAuthenticated => this is Authenticated;
  String? get serverUrl => switch (this) {
    Authenticated(:final serverUrl) => serverUrl,
    _ => null,
  };
  String? get token => switch (this) {
    Authenticated(:final token) => token,
    _ => null,
  };
}

class Authenticated extends AuthStatus {
  @override
  final String serverUrl;
  @override
  final String token;
  const Authenticated({required this.serverUrl, required this.token});
}

class Unauthenticated extends AuthStatus {
  const Unauthenticated();
}

@Riverpod(keepAlive: true)
class AiChatUrl extends _$AiChatUrl {
  bool _userChanged = false;

  @override
  String? build() {
    _userChanged = false;
    _loadUrl();
    return null;
  }

  Future<void> _loadUrl() async {
    final storage = ref.read(secureStorageProvider);
    final url = await storage.getAiChatUrl();
    if (!_userChanged && url != null && url.isNotEmpty) {
      state = url;
    }
  }

  Future<void> setUrl(String url) async {
    _userChanged = true;
    final storage = ref.read(secureStorageProvider);
    await storage.saveAiChatUrl(url);
    state = url.isEmpty ? null : url;
  }
}

@Riverpod(keepAlive: true)
class AiChatUsername extends _$AiChatUsername {
  bool _userChanged = false;

  @override
  String? build() {
    _userChanged = false;
    _load();
    return null;
  }

  Future<void> _load() async {
    final storage = ref.read(secureStorageProvider);
    final value = await storage.getAiChatUsername();
    if (!_userChanged && value != null && value.isNotEmpty) {
      state = value;
    }
  }

  Future<void> set(String value) async {
    _userChanged = true;
    final storage = ref.read(secureStorageProvider);
    await storage.saveAiChatUsername(value);
    state = value.isEmpty ? null : value;
  }
}

@Riverpod(keepAlive: true)
class AiChatPassword extends _$AiChatPassword {
  bool _userChanged = false;

  @override
  String? build() {
    _userChanged = false;
    _load();
    return null;
  }

  Future<void> _load() async {
    final storage = ref.read(secureStorageProvider);
    final value = await storage.getAiChatPassword();
    if (!_userChanged && value != null && value.isNotEmpty) {
      state = value;
    }
  }

  Future<void> set(String value) async {
    _userChanged = true;
    final storage = ref.read(secureStorageProvider);
    await storage.saveAiChatPassword(value);
    state = value.isEmpty ? null : value;
  }
}

@Riverpod(keepAlive: true)
class ThemeModeNotifier extends _$ThemeModeNotifier {
  bool _userChanged = false;

  @override
  ThemeMode build() {
    _userChanged = false;
    _loadThemeMode();
    return ThemeMode.system;
  }

  Future<void> _loadThemeMode() async {
    final storage = ref.read(secureStorageProvider);
    final mode = await storage.getThemeMode();
    if (!_userChanged && mode != null) {
      state = ThemeMode.values.firstWhere(
        (m) => m.name == mode,
        orElse: () => ThemeMode.system,
      );
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _userChanged = true;
    final storage = ref.read(secureStorageProvider);
    await storage.saveThemeMode(mode.name);
    state = mode;
  }
}

@Riverpod(keepAlive: true)
class BiometricLock extends _$BiometricLock {
  bool _loading = false;

  @override
  bool build() {
    _loading = true;
    _loadSetting();
    return false;
  }

  // The first frame already has a keystore verdict. Use it until the
  // notifier catches up, including fail-closed startup on a read error.
  bool enabledForPause({required bool startsLocked}) =>
      _loading ? startsLocked : state;

  Future<void> _loadSetting() async {
    final storage = ref.read(secureStorageProvider);
    final enabled = await storage.getBiometricLock().catchError((_) => true);
    if (_loading) {
      _loading = false;
      state = enabled;
    }
  }

  void resetAfterLogout() {
    _loading = false;
    state = false;
  }

  Future<void> setEnabled(bool enabled) async {
    final storage = ref.read(secureStorageProvider);
    await storage.saveBiometricLock(enabled);
    _loading = false;
    state = enabled;
  }
}
