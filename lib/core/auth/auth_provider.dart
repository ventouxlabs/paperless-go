import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../api/dio_client.dart';
import '../database/cache_owner.dart';
import '../database/cache_provider.dart';
// Cyclic with export_destination_providers.dart (it needs secureStorageProvider,
// logout() needs exportDestinationServiceProvider). Both sides are lazy
// top-level finals, so there is no init-order hazard; constructing the
// service inline here instead would make logout untestable with a fake SAF.
import '../services/export_destination_providers.dart';
import '../settings/biometric_grace.dart';
// Cyclic the same way: logout() resets the chat choice it keeps in memory.
import '../../features/ai_chat/native_chat_providers.dart';
import 'account_key.dart';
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
  int _signOuts = 0;
  Future<void> _storageTail = Future.value();

  /// Changes with every sign-out. Take it when a change starts and pass it to
  /// [write].
  int get signOuts => _signOuts;

  /// Runs session or profile writes one at a time, and drops them when the
  /// user has signed out since [since], so none lands after the wipe.
  Future<void> write(int since, Future<void> Function() action) {
    final run = _storageTail.then((_) async {
      if (since == _signOuts) await action();
    });
    _storageTail = run.then((_) {}, onError: (_) {});
    return run;
  }

  /// Gives local data from before it was kept per account to the session that
  /// was active then.
  Future<void> _claimUnscopedSettings(String serverUrl, String token) async {
    try {
      await ref
          .read(secureStorageProvider)
          .claimAiChatSettings(accountKey(serverUrl, token));
    } catch (e) {
      debugPrint('Could not move the AI chat settings: ${e.runtimeType}');
    }
  }

  Future<void> _claimUnscopedData(String serverUrl, String token) async {
    try {
      await ref
          .read(cacheRepositoryProvider)
          .claimUnscoped(serverUrl, accountKey(serverUrl, token));
    } catch (_) {
      // No database: there is nothing to claim.
    }
  }

  @override
  Future<AuthStatus> build() async {
    final authService = ref.watch(authServiceProvider);
    final credentials = await authService.getSavedCredentials();
    if (credentials != null) {
      await _claimUnscopedSettings(credentials.serverUrl, credentials.token);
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
    final since = _signOuts;
    final before = state.valueOrNull ?? const AuthStatus.unauthenticated();
    if (before is Authenticated) {
      await _claimUnscopedSettings(before.serverUrl, before.token);
      await _claimUnscopedData(before.serverUrl, before.token);
      if (since != _signOuts) return;
    }
    // Loading in between is what makes the upload queue drain for the new
    // server.
    state = const AsyncLoading();
    final switching = state;
    final authService = ref.read(authServiceProvider);
    try {
      await write(since, () => authService.saveSession(serverUrl, token));
    } catch (_) {
      // Signed out meanwhile: there is no session to put back.
      if (!identical(state, switching)) return;
      // Each on its own: one failing must not skip the other.
      if (before is Authenticated) {
        try {
          await write(
            since,
            () => authService.saveSession(before.serverUrl, before.token),
          );
        } catch (e) {
          debugPrint('Could not restore the session: ${e.runtimeType}');
        }
      }
      try {
        await undo();
      } catch (e) {
        debugPrint('Could not restore the profiles: ${e.runtimeType}');
      }
      if (!identical(state, switching)) return;
      state = AsyncData(before);
      rethrow;
    }
    // Signed out meanwhile.
    if (!identical(state, switching)) return;
    state = AsyncData(AuthStatus.authenticated(serverUrl: serverUrl, token: token));
    // Drop the other account's offline lists now, after the state change that
    // stops older fetches from writing them. Pending uploads stay.
    await ref
        .read(cacheOwnerProvider)
        .claim(accountKey(serverUrl, token));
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
    final since = ++_signOuts;
    // Release the OS write grant on the downloads folder before the stored
    // URI it is keyed by is wiped below; afterwards nothing could revoke it.
    // Best effort only: a broken plugin channel must never keep the user
    // signed in.
    try {
      await ref.read(exportDestinationServiceProvider).forget();
    } on Exception catch (e) {
      debugPrint('Could not release the downloads folder on logout: $e');
    }
    await write(since, authService.logout);
    // clearAll removed these settings. Keep the next session in sync even
    // when it starts in this same process.
    ref.read(biometricLockProvider.notifier).resetAfterLogout();
    ref.invalidate(biometricGraceProvider);
    ref.invalidate(chatBackendPreferenceProvider);
    state = const AsyncData(AuthStatus.unauthenticated());
    await _clearServerCache();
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
  // Only the session itself: a rebuild closes the client in use.
  final (serverUrl, token) = ref.watch(
    authStateProvider.select(
      (auth) => (auth.valueOrNull?.serverUrl, auth.valueOrNull?.token),
    ),
  );
  if (serverUrl == null || token == null) {
    throw const NotAuthenticatedException();
  }
  final dio = DioClient.create(serverUrl, token);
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

  /// See [accountKey].
  String? get accountId => switch (this) {
    Authenticated(:final serverUrl, :final token) => accountKey(serverUrl, token),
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
  String? _account;

  @override
  String? build() {
    _userChanged = false;
    // A new account starts empty, then reads its own.
    final account = _account = ref.watch(
      authStateProvider.select((auth) => auth.valueOrNull?.accountId),
    );
    if (account != null) _load(account);
    return null;
  }

  Future<void> _load(String account) async {
    final storage = ref.read(secureStorageProvider);
    final value = await storage.getAiChatUrl(account);
    if (!_userChanged &&
        account == _account &&
        value != null &&
        value.isNotEmpty) {
      state = value;
    }
  }

  Future<void> setUrl(String url) async {
    final account = _account;
    if (account == null) return;
    _userChanged = true;
    final storage = ref.read(secureStorageProvider);
    await storage.saveAiChatUrl(account, url);
    if (account == _account) state = url.isEmpty ? null : url;
  }
}

@Riverpod(keepAlive: true)
class AiChatUsername extends _$AiChatUsername {
  bool _userChanged = false;
  String? _account;

  @override
  String? build() {
    _userChanged = false;
    // A new account starts empty, then reads its own.
    final account = _account = ref.watch(
      authStateProvider.select((auth) => auth.valueOrNull?.accountId),
    );
    if (account != null) _load(account);
    return null;
  }

  Future<void> _load(String account) async {
    final storage = ref.read(secureStorageProvider);
    final value = await storage.getAiChatUsername(account);
    if (!_userChanged &&
        account == _account &&
        value != null &&
        value.isNotEmpty) {
      state = value;
    }
  }

  Future<void> set(String value) async {
    final account = _account;
    if (account == null) return;
    _userChanged = true;
    final storage = ref.read(secureStorageProvider);
    await storage.saveAiChatUsername(account, value);
    if (account == _account) state = value.isEmpty ? null : value;
  }
}

@Riverpod(keepAlive: true)
class AiChatPassword extends _$AiChatPassword {
  bool _userChanged = false;
  String? _account;

  @override
  String? build() {
    _userChanged = false;
    // A new account starts empty, then reads its own.
    final account = _account = ref.watch(
      authStateProvider.select((auth) => auth.valueOrNull?.accountId),
    );
    if (account != null) _load(account);
    return null;
  }

  Future<void> _load(String account) async {
    final storage = ref.read(secureStorageProvider);
    final value = await storage.getAiChatPassword(account);
    if (!_userChanged &&
        account == _account &&
        value != null &&
        value.isNotEmpty) {
      state = value;
    }
  }

  Future<void> set(String value) async {
    final account = _account;
    if (account == null) return;
    _userChanged = true;
    final storage = ref.read(secureStorageProvider);
    await storage.saveAiChatPassword(account, value);
    if (account == _account) state = value.isEmpty ? null : value;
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
